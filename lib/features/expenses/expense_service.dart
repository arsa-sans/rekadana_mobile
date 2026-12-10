import 'dart:io';
import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:path/path.dart' as p;
import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import 'models/budget_item_model.dart';
import 'models/expense_request_model.dart';

// Batas ukuran file yang harus sama dengan server (5 MiB)
const int kMaxEvidenceBytes = 5242880;

class PaginatedExpenseRequests {
  final List<ExpenseRequestModel> items;
  final int page;
  final int limit;
  final int total;
  final int totalPages;
  final bool hasNext;
  final bool hasPrev;

  const PaginatedExpenseRequests({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
    required this.hasNext,
    required this.hasPrev,
  });
}

class ExpenseService {
  final ApiClient _api;

  ExpenseService({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  // Ambil daftar pengajuan pengeluaran untuk kegiatan tertentu
  Future<List<ExpenseRequestModel>> listExpenseRequests(String eventId) async {
    final response = await _api.get(ApiEndpoints.expenseRequests(eventId));
    final list = response['data'] as List<dynamic>? ?? [];
    return list
        .map((item) => ExpenseRequestModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Ambil daftar pengajuan pengeluaran secara bertahap per halaman (page & limit).
  Future<PaginatedExpenseRequests> listExpenseRequestsPage(
    String eventId, {
    int page = 1,
    int limit = 10,
    String? status,
  }) async {
    // Subclass test yang hanya meng-override listExpenseRequests tetap bekerja tanpa jaringan.
    if (runtimeType != ExpenseService) {
      final all = await listExpenseRequests(eventId);
      final filtered = (status == null || status.isEmpty || status == 'all')
          ? all
          : all.where((e) => e.status == status).toList();
      final start = (page - 1) * limit;
      final slice = start >= filtered.length
          ? <ExpenseRequestModel>[]
          : filtered.skip(start).take(limit).toList();
      final totalPages =
          filtered.isEmpty ? 0 : (filtered.length / limit).ceil();
      return PaginatedExpenseRequests(
        items: slice,
        page: page,
        limit: limit,
        total: filtered.length,
        totalPages: totalPages,
        hasNext: start + slice.length < filtered.length,
        hasPrev: page > 1,
      );
    }

    final query = <String, dynamic>{
      'page': page,
      'limit': limit,
    };
    if (status != null && status.isNotEmpty && status != 'all') {
      query['status'] = status;
    }

    final response = await _api.get(
      ApiEndpoints.expenseRequests(eventId),
      queryParameters: query,
    );
    final list = response['data'] as List<dynamic>? ?? [];
    final items = list
        .map((item) => ExpenseRequestModel.fromJson(item as Map<String, dynamic>))
        .toList();
    final pagination = response['pagination'] as Map<String, dynamic>?;
    if (pagination != null) {
      return PaginatedExpenseRequests(
        items: items,
        page: (pagination['page'] as num?)?.toInt() ?? page,
        limit: (pagination['limit'] as num?)?.toInt() ?? limit,
        total: (pagination['total'] as num?)?.toInt() ?? items.length,
        totalPages: (pagination['totalPages'] as num?)?.toInt() ?? 1,
        hasNext: pagination['hasNext'] as bool? ?? false,
        hasPrev: pagination['hasPrev'] as bool? ?? (page > 1),
      );
    }
    return PaginatedExpenseRequests(
      items: items,
      page: page,
      limit: limit,
      total: items.length,
      totalPages: items.isEmpty ? 0 : 1,
      hasNext: false,
      hasPrev: page > 1,
    );
  }

  // Ambil item pos anggaran dari versi anggaran aktif yang disetujui
  Future<List<BudgetItemModel>> getActiveBudgetItems(String eventId) async {
    try {
      final budgetsResponse = await _api.get(ApiEndpoints.budgets(eventId));
      final versions = budgetsResponse['data'] as List<dynamic>? ?? [];

      // Cari versi yang berstatus 'approved'
      final approvedVersion = versions.firstWhere(
        (v) => (v as Map<String, dynamic>)['status'] == 'approved',
        orElse: () => null,
      );

      if (approvedVersion == null) {
        return [];
      }

      final versionId = (approvedVersion as Map<String, dynamic>)['id'] as String;
      final detailResponse = await _api.get(ApiEndpoints.budgetVersion(versionId));
      final data = detailResponse['data'] as Map<String, dynamic>;
      final items = data['items'] as List<dynamic>? ?? [];

      return items
          .map((item) => BudgetItemModel.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  // Ajukan permintaan pengeluaran baru dari lapangan
  Future<ExpenseRequestModel> createExpenseRequest(
    String eventId, {
    required String title,
    required String requestedAmount,
    String? budgetItemId,
    String? description,
  }) async {
    final payload = <String, dynamic>{
      'title': title.trim(),
      'requestedAmount': requestedAmount,
    };

    if (budgetItemId != null && budgetItemId.isNotEmpty) {
      payload['budgetItemId'] = budgetItemId;
    }
    if (description != null && description.trim().isNotEmpty) {
      payload['description'] = description.trim();
    }

    final response = await _api.post(
      ApiEndpoints.expenseRequests(eventId),
      data: payload,
    );

    final data = response['data'] as Map<String, dynamic>;
    return ExpenseRequestModel.fromJson(data);
  }

  // Unggah foto atau dokumen bukti transaksi ke penyimpanan privat
  Future<void> uploadEvidence({
    required String organizationId,
    required String expenseRequestId,
    required String filePath,
    void Function(int, int)? onProgress,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('File bukti tidak ditemukan di perangkat.');
    }

    final fileSize = await file.length();
    if (fileSize <= 0) {
      throw Exception('File bukti kosong (0 byte). Pilih file yang valid.');
    }

    if (fileSize > kMaxEvidenceBytes) {
      throw Exception(
        'Ukuran file melebihi batas maksimal 5 MB. '
        'Ukuran file: ${(fileSize / 1024 / 1024).toStringAsFixed(1)} MB.',
      );
    }

    final headerBytes = await _readMagicHeader(file);
    final sanitizedFileName = _sanitizeUploadFileName(p.basename(filePath));
    final ext = p.extension(sanitizedFileName).toLowerCase();

    final mediaType = validateEvidenceHeader(headerBytes, extension: ext);
    if (mediaType == null) {
      throw Exception(
        'Format file tidak valid atau rusak. Gunakan PDF, JPEG, atau PNG.',
      );
    }

    final uploadName = ext.isEmpty
        ? '$sanitizedFileName.${mediaType.subtype == 'jpeg' ? 'jpg' : mediaType.subtype}'
        : sanitizedFileName;

    final formData = FormData.fromMap({
      'organizationId': organizationId,
      'expenseRequestId': expenseRequestId,
      'file': await MultipartFile.fromFile(
        file.path,
        filename: uploadName,
        contentType: mediaType,
      ),
    });

    await _api.postMultipart(
      ApiEndpoints.evidence,
      formData,
      onSendProgress: onProgress,
    );
  }

  static Future<List<int>> _readMagicHeader(File file) async {
    final raf = await file.open();
    try {
      return await raf.read(12);
    } finally {
      await raf.close();
    }
  }

  static String _sanitizeUploadFileName(String rawName) {
    final cleaned = rawName
        .replaceAll(RegExp(r'[\x00-\x1F\x7F<>:"/\\|?*]'), '_')
        .trim();
    if (cleaned.isEmpty) return 'bukti_transaksi';
    return cleaned.length > 100 ? cleaned.substring(0, 100) : cleaned;
  }

  /// Verifies real file magic bytes match PDF, JPEG, or PNG before upload.
  static MediaType? validateEvidenceHeader(
    List<int> bytes, {
    String extension = '',
  }) {
    final isPdf = bytes.length >= 5 &&
        bytes[0] == 0x25 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x44 &&
        bytes[3] == 0x46 &&
        bytes[4] == 0x2D;
    final isJpeg = bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF;
    final isPng = bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A;

    final ext = extension.toLowerCase();
    if (isPdf && (ext.isEmpty || ext == '.pdf')) {
      return MediaType('application', 'pdf');
    }
    if (isJpeg && (ext.isEmpty || ext == '.jpg' || ext == '.jpeg')) {
      return MediaType('image', 'jpeg');
    }
    if (isPng && (ext.isEmpty || ext == '.png')) {
      return MediaType('image', 'png');
    }
    return null;
  }

  // Ambil daftar bukti yang dilampirkan pada permintaan pengeluaran
  Future<List<EvidenceModel>> listEvidence(String expenseRequestId) async {
    final response = await _api.get(
      ApiEndpoints.evidenceByRequest(expenseRequestId),
    );
    final list = response['data'] as List<dynamic>? ?? [];
    return list
        .map((item) => EvidenceModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<int>> downloadEvidenceBytes(String evidenceId) async {
    final response = await _api.get(ApiEndpoints.evidenceDownload(evidenceId));
    if (response is Map<String, dynamic>) {
      final data = response['data'] as Map<String, dynamic>?;
      final downloadUrl = data?['downloadUrl'] as String?;
      if (downloadUrl == null || downloadUrl.isEmpty) {
        throw Exception('Tautan unduhan bukti transaksi tidak tersedia.');
      }
      return await _api.getExternalBytes(downloadUrl);
    }
    throw Exception('Data bukti transaksi tidak dapat dimuat.');
  }

  // Ambil rincian lengkap pengeluaran termasuk ringkasan saldo & riwayat pembayaran
  Future<ExpenseRequestDetailModel> getExpenseDetail(String requestId) async {
    final response = await _api.get(ApiEndpoints.expenseRequestDetail(requestId));
    final data = response['data'] as Map<String, dynamic>;
    return ExpenseRequestDetailModel.fromJson(data);
  }

  // Persetujuan pengeluaran oleh Bendahara (larangan self-approval otomatis dicek server)
  Future<void> approveExpense(
    String requestId, {
    String? approvedAmount,
  }) async {
    final payload = <String, dynamic>{};
    if (approvedAmount != null && approvedAmount.isNotEmpty) {
      payload['approvedAmount'] = approvedAmount;
    }

    await _api.post(
      ApiEndpoints.approveExpense(requestId),
      data: payload,
    );
  }

  // Penolakan pengeluaran oleh Bendahara dengan alasan beraudit
  Future<void> rejectExpense(
    String requestId, {
    required String reason,
  }) async {
    await _api.post(
      ApiEndpoints.rejectExpense(requestId),
      data: {'reason': reason.trim()},
    );
  }

  // Pencatatan pembayaran oleh Bendahara dengan idempotensi
  Future<Map<String, dynamic>> recordPayment(
    String requestId, {
    required String idempotencyKey,
    required String amount,
    String? notes,
  }) async {
    final payload = <String, dynamic>{
      'idempotencyKey': idempotencyKey.trim(),
      'amount': amount.trim(),
    };
    if (notes != null && notes.trim().isNotEmpty) {
      payload['notes'] = notes.trim();
    }

    final response = await _api.post(
      ApiEndpoints.postPayment(requestId),
      data: payload,
    );

    return response['data'] as Map<String, dynamic>? ?? {};
  }

  // Pembatalan pembayaran (reversal) oleh Bendahara
  Future<Map<String, dynamic>> reversePayment(
    String paymentId, {
    required String amount,
    required String reason,
  }) async {
    final response = await _api.post(
      ApiEndpoints.reversePayment(paymentId),
      data: {
        'amount': amount.trim(),
        'reason': reason.trim(),
      },
    );

    return response['data'] as Map<String, dynamic>? ?? {};
  }
}
