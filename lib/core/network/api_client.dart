import 'dart:io';
import 'package:dio/dio.dart';
import '../storage/secure_storage_service.dart';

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

  ApiClient._internal() {
    _dio = Dio(
      BaseOptions(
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
          // Sinkronisasi Base URL jika ada perubahan konfigurasi
          final currentBaseUrl = await _storage.getBaseUrl();
          options.baseUrl = currentBaseUrl;

          // Suntikkan token Bearer jika tersedia
          final token = await _storage.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          // Biarkan Dio menentukan Content-Type multipart/form-data beserta boundary-nya.
          if (options.data is FormData) {
            options.headers.remove('Content-Type');
          }

          return handler.next(options);
        },
        onError: (DioException e, handler) {
          final mappedError = _mapDioError(e);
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

  ApiException _mapDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return ApiException(
        message: 'Koneksi ke server terputus karena batas waktu habis (timeout). Server mungkin sedang tidak aktif atau dalam pemulihan cold start. Silakan coba beberapa saat lagi.',
        code: 'TIMEOUT',
      );
    }

    if (e.type == DioExceptionType.connectionError || e.error is SocketException) {
      return ApiException(
        message: 'Tidak dapat terhubung ke server. Pastikan jaringan internet aktif dan alamat server benar.',
        code: 'CONNECTION_FAILED',
      );
    }

    final response = e.response;
    if (response?.statusCode == 401) {
      _storage.clearSession();
      onSessionExpired?.call();
    }

    if (response != null && response.data is Map<String, dynamic>) {
      final data = response.data as Map<String, dynamic>;
      final errorObj = data['error'];
      if (errorObj is Map<String, dynamic>) {
        final code = errorObj['code'] as String?;
        final message = errorObj['message'] as String? ?? 'Terjadi kesalahan pada permintaan.';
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
        return ApiException(message: 'Format data permintaan tidak valid.', statusCode: 400);
      case 401:
        return ApiException(
          message: 'Sesi Anda telah kedaluwarsa. Silakan masuk kembali.',
          code: 'UNAUTHORIZED',
          statusCode: 401,
        );
      case 403:
        return ApiException(
          message: 'Akses ditolak. Anda tidak memiliki izin untuk tindakan ini.',
          code: 'FORBIDDEN',
          statusCode: 403,
        );
      case 404:
        return ApiException(message: 'Data atau endpoint yang dicari tidak ditemukan.', statusCode: 404);
      case 413:
        return ApiException(
          message: 'Ukuran file melebihi batas maksimal 5 MiB.',
          code: 'FILE_TOO_LARGE',
          statusCode: 413,
        );
      case 415:
        return ApiException(
          message: 'Format file tidak didukung. Gunakan file PDF, JPEG, atau PNG.',
          code: 'UNSUPPORTED_FILE_TYPE',
          statusCode: 415,
        );
      case 422:
        return ApiException(
          message: 'Data yang dimasukkan tidak lolos validasi server.',
          code: 'VALIDATION_ERROR',
          statusCode: 422,
        );
      case 500:
        return ApiException(
          message: 'Terjadi gangguan internal pada server. Silakan hubungi administrator.',
          code: 'SERVER_ERROR',
          statusCode: 500,
        );
      case 502:
      case 503:
      case 504:
        return ApiException(
          message: 'Server sedang tidak aktif atau database Neon dalam mode suspend. Silakan coba beberapa saat lagi.',
          code: 'SERVICE_UNAVAILABLE',
          statusCode: response?.statusCode,
        );
      default:
        return ApiException(
          message: 'Terjadi kesalahan tidak terduga pada jaringan (${e.message ?? 'Unknown'}).',
          statusCode: response?.statusCode,
        );
    }
  }

  // Helper metode GET
  Future<dynamic> get(String path, {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.get(path, queryParameters: queryParameters);
      return response.data;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: e.message ?? 'Gagal mengambil data.');
    }
  }

  // Helper metode POST
  Future<dynamic> post(String path, {dynamic data, Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.post(path, data: data, queryParameters: queryParameters);
      return response.data;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: e.message ?? 'Gagal memproses data.');
    }
  }

  // Helper metode PATCH
  Future<dynamic> patch(String path, {dynamic data, Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.patch(path, data: data, queryParameters: queryParameters);
      return response.data;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: e.message ?? 'Gagal memperbarui data.');
    }
  }

  // Helper metode DELETE
  Future<dynamic> delete(String path, {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.delete(path, queryParameters: queryParameters);
      return response.data;
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: e.message ?? 'Gagal menghapus data.');
    }
  }

  // Helper metode upload multipart
  Future<dynamic> postMultipart(String path, FormData formData, {void Function(int, int)? onSendProgress}) async {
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
      throw ApiException(message: e.message ?? 'Gagal mengunggah file.');
    }
  }

  // Helper metode unduh byte biner (untuk bukti privat)
  Future<List<int>> getBytes(String path) async {
    try {
      final response = await _dio.get<List<int>>(
        path,
        options: Options(responseType: ResponseType.bytes),
      );
      return response.data ?? [];
    } on DioException catch (e) {
      if (e.error is ApiException) throw e.error as ApiException;
      throw ApiException(message: e.message ?? 'Gagal mengunduh file.');
    }
  }

  // Mengunduh file biner dari presigned S3 URL tanpa header Authorization Bearer
  // agar tanda tangan SigV4 pada query string tidak ditolak object storage.
  Future<List<int>> getExternalBytes(String fullUrl) async {
    final externalDio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 45),
      ),
    );
    try {
      final response = await externalDio.get<List<int>>(
        fullUrl,
        options: Options(responseType: ResponseType.bytes),
      );
      return response.data ?? [];
    } on DioException catch (e) {
      throw ApiException(
        message: 'Gagal mengunduh berkas dari penyimpanan (${e.response?.statusCode ?? 'jaringan'}).',
        statusCode: e.response?.statusCode,
      );
    } finally {
      externalDio.close();
    }
  }
}
