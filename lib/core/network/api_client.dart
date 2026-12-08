import 'dart:io';
import 'package:dio/dio.dart';
import '../constants/api_endpoints.dart';
import '../storage/secure_storage_service.dart';
import '../utils/error_sanitizer.dart';

class ApiException implements Exception {
  final String message;
  final String? code;
  final int? statusCode;
  final Map<String, dynamic>? fieldErrors;

  ApiException({
    required this.message,
    this.code,
    this.statusCode,
    this.fieldErrors,
  });

  @override
  String toString() => message;
}

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  ApiClient.forTesting() : _dio = Dio();

  static void Function()? onSessionExpired;

  late Dio _dio;
  final SecureStorageService _storage = SecureStorageService();
  Future<void>? _legacyCleanupFuture;
  DateTime? _lastSessionExpiredAt;

  static final String _expectedApiHost = Uri.parse(ApiEndpoints.baseUrl).host;

  ApiClient._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          _legacyCleanupFuture ??= _storage.purgeLegacyServerOverride();
          await _legacyCleanupFuture;

          options.baseUrl = ApiEndpoints.baseUrl;
          final resolved = options.uri;
          if (resolved.scheme != 'https' || resolved.host != _expectedApiHost) {
            return handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.badResponse,
                error: ApiException(
                  message: 'Permintaan jaringan ditolak karena alamat tujuan tidak sah.',
                  code: 'UNTRUSTED_TARGET',
                ),
              ),
            );
          }

          final token = await _storage.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          } else {
            options.headers.remove('Authorization');
          }

          if (options.data is FormData) {
            options.headers.remove('Content-Type');
          }

          return handler.next(options);
        },
        onError: (DioException e, handler) async {
          final mappedError = await _mapDioError(e);
          return handler.reject(
            DioException(
              requestOptions: e.requestOptions,
              response: e.response,
              type: e.type,
              error: mappedError,
            ),
          );
        },
      ),
    );
  }

  Dio get client => _dio;

  bool _isPublicAuthEndpoint(String path) {
    return path.endsWith(ApiEndpoints.login) || path.endsWith(ApiEndpoints.register);
  }

  Future<void> _notifySessionExpiredOnce() async {
    final now = DateTime.now();
    if (_lastSessionExpiredAt != null &&
        now.difference(_lastSessionExpiredAt!).inSeconds < 3) {
      return;
    }
    _lastSessionExpiredAt = now;
    await _storage.clearSession();
    onSessionExpired?.call();
  }

  Future<ApiException> _mapDioError(DioException e) async {
    if (e.error is ApiException) {
      return e.error as ApiException;
    }

    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return ApiException(
        message:
            'Koneksi memakan waktu terlalu lama. Periksa jaringan internet Anda lalu coba lagi.',
        code: 'TIMEOUT',
      );
    }

    if (e.type == DioExceptionType.connectionError ||
        e.error is SocketException ||
        e.error is HandshakeException ||
        e.error is TlsException) {
      return ApiException(
        message:
            'Tidak dapat terhubung saat ini. Pastikan koneksi internet Anda aktif.',
        code: 'CONNECTION_FAILED',
      );
    }

    final response = e.response;
    final requestPath = e.requestOptions.path;
    final isAuthAttempt = _isPublicAuthEndpoint(requestPath);

    if (response?.statusCode == 401 && !isAuthAttempt) {
      await _notifySessionExpiredOnce();
    }

    if (response != null && response.data is Map<String, dynamic>) {
      final data = response.data as Map<String, dynamic>;
      final errorObj = data['error'];
      if (errorObj is Map<String, dynamic>) {
        final code = errorObj['code'] as String?;
        final rawMessage = errorObj['message'] as String?;
        final message = ErrorSanitizer.sanitizeText(
          rawMessage ?? '',
          fallback: 'Permintaan tidak dapat diproses saat ini.',
        );
        final errors = errorObj['errors'] as Map<String, dynamic>?;

        return ApiException(
          message: message,
          code: code,
          statusCode: response.statusCode,
          fieldErrors: errors,
        );
      }
    }

    switch (response?.statusCode) {
      case 400:
        return ApiException(
          message: 'Data yang dikirim tidak valid. Periksa kembali isian Anda.',
          statusCode: 400,
        );
      case 401:
        return ApiException(
          message: isAuthAttempt
              ? 'Email atau kata sandi tidak sesuai.'
              : 'Sesi Anda telah berakhir. Silakan masuk kembali.',
          code: 'UNAUTHORIZED',
          statusCode: 401,
        );
      case 403:
        return ApiException(
          message: 'Anda tidak memiliki izin untuk melakukan tindakan ini.',
          code: 'FORBIDDEN',
          statusCode: 403,
        );
      case 404:
        return ApiException(
          message: 'Data atau layanan yang dimaksud belum tersedia.',
          code: 'NOT_FOUND',
          statusCode: 404,
        );
      case 413:
        return ApiException(
          message: 'Ukuran berkas melebihi batas maksimal 5 MB.',
          code: 'FILE_TOO_LARGE',
          statusCode: 413,
        );
      case 415:
        return ApiException(
          message: 'Format berkas tidak didukung. Gunakan PDF, JPEG, atau PNG.',
          code: 'UNSUPPORTED_FILE_TYPE',
          statusCode: 415,
        );
      case 422:
        return ApiException(
          message: 'Data yang dimasukkan belum memenuhi ketentuan validasi.',
          code: 'VALIDATION_ERROR',
          statusCode: 422,
        );
      case 429:
        return ApiException(
          message: 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.',
          code: 'RATE_LIMITED',
          statusCode: 429,
        );
      case 500:
      case 502:
      case 503:
      case 504:
        return ApiException(
          message: 'Layanan sedang sibuk atau dalam pemeliharaan. Coba beberapa saat lagi.',
          code: 'SERVICE_UNAVAILABLE',
          statusCode: response?.statusCode,
        );
      default:
        return ApiException(
          message: 'Terjadi gangguan jaringan. Silakan coba lagi.',
          statusCode: response?.statusCode,
        );
    }
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.get(path, queryParameters: queryParameters);
      return response.data;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: 'Gagal memuat data. Silakan coba lagi.');
    }
  }

  Future<dynamic> post(String path, {dynamic data, Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.post(path, data: data, queryParameters: queryParameters);
      return response.data;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: 'Gagal memproses permintaan. Silakan coba lagi.');
    }
  }

  Future<dynamic> patch(String path, {dynamic data, Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.patch(path, data: data, queryParameters: queryParameters);
      return response.data;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: 'Gagal memperbarui data. Silakan coba lagi.');
    }
  }

  Future<dynamic> delete(String path, {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.delete(path, queryParameters: queryParameters);
      return response.data;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: 'Gagal menghapus data. Silakan coba lagi.');
    }
  }

  Future<dynamic> postMultipart(
    String path,
    FormData formData, {
    void Function(int, int)? onSendProgress,
  }) async {
    try {
      final response = await _dio.post(
        path,
        data: formData,
        onSendProgress: onSendProgress,
        options: Options(
          contentType: Headers.multipartFormDataContentType,
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
      return response.data;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: 'Gagal mengunggah berkas. Silakan coba lagi.');
    }
  }

  Future<List<int>> getBytes(String path) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        options: Options(responseType: ResponseType.bytes),
      );
      return response.data ?? [];
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: 'Gagal mengunduh berkas. Silakan coba lagi.');
    }
  }

  /// Validates an external download URL before downloading without Bearer credentials.
  static bool isAllowedExternalDownloadUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.scheme.toLowerCase() != 'https') {
      return false;
    }
    final host = uri.host.toLowerCase();
    if (host.isEmpty) return false;
    if (host == 'localhost' ||
        host.endsWith('.local') ||
        host.endsWith('.internal') ||
        host.endsWith('.localhost')) {
      return false;
    }
    if (_isPrivateOrLoopbackIp(host)) {
      return false;
    }
    return true;
  }

  static bool _isPrivateOrLoopbackIp(String host) {
    final normalized = host.replaceAll('[', '').replaceAll(']', '');
    final addr = InternetAddress.tryParse(normalized);
    if (addr == null) return false;
    if (addr.isLoopback || addr.isLinkLocal || addr.isMulticast) return true;
    if (addr.type == InternetAddressType.IPv4) {
      final bytes = addr.rawAddress;
      final a = bytes[0];
      final b = bytes[1];
      if (a == 0 || a == 10 || a == 127) return true;
      if (a == 169 && b == 254) return true;
      if (a == 172 && b >= 16 && b <= 31) return true;
      if (a == 192 && b == 168) return true;
      if (a == 100 && b >= 64 && b <= 127) return true;
    } else if (addr.type == InternetAddressType.IPv6) {
      final bytes = addr.rawAddress;
      if ((bytes[0] & 0xfe) == 0xfc) return true; // fc00::/7 unique local
      if (bytes[0] == 0xfe && (bytes[1] & 0xc0) == 0x80) return true; // fe80::/10
    }
    return false;
  }

  /// Downloads binary evidence from a validated HTTPS URL without sending auth headers.
  Future<List<int>> getExternalBytes(String fullUrl) async {
    if (!isAllowedExternalDownloadUrl(fullUrl)) {
      throw ApiException(
        message: 'Tautan unduhan berkas tidak valid atau tidak aman.',
        code: 'INVALID_DOWNLOAD_URL',
      );
    }

    final externalDio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 45),
        followRedirects: false,
        validateStatus: (status) => status != null && status >= 200 && status < 400,
      ),
    );
    try {
      var targetUrl = fullUrl;
      var response = await externalDio.get<List<int>>(
        targetUrl,
        options: Options(responseType: ResponseType.bytes),
      );

      if (response.statusCode != null &&
          response.statusCode! >= 300 &&
          response.statusCode! < 400) {
        final location = response.headers.value('location');
        if (location == null || !isAllowedExternalDownloadUrl(location)) {
          throw ApiException(
            message: 'Pengalihan unduhan berkas tidak aman.',
            code: 'INVALID_DOWNLOAD_REDIRECT',
          );
        }
        response = await externalDio.get<List<int>>(
          location,
          options: Options(responseType: ResponseType.bytes),
        );
      }

      if (response.statusCode != null && response.statusCode! >= 400) {
        throw ApiException(message: 'Gagal mengunduh berkas bukti. Silakan coba lagi.');
      }

      return response.data ?? [];
    } on ApiException {
      rethrow;
    } on DioException {
      throw ApiException(
        message: 'Gagal mengunduh berkas bukti. Periksa koneksi lalu coba lagi.',
      );
    } finally {
      externalDio.close();
    }
  }
}
