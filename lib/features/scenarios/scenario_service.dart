import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import 'models/scenario_model.dart';

class ScenarioService {
  final ApiClient _api;

  ScenarioService({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  // Ambil daftar skenario beserta kalkulasi untuk suatu kegiatan
  Future<List<ScenarioModel>> getScenarios(String eventId) async {
    final response = await _api.get(ApiEndpoints.budgetScenarios(eventId));
    final list = response['data'] as List<dynamic>? ?? [];
    return list
        .map((item) => ScenarioModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  // Buat skenario baru
  Future<ScenarioModel> createScenario({
    required String eventId,
    required String name,
    String? description,
    int? participantCount,
  }) async {
    final body = <String, dynamic>{
      'name': name,
    };
    if (description != null && description.trim().isNotEmpty) {
      body['description'] = description.trim();
    }
    if (participantCount != null && participantCount > 0) {
      body['participantCount'] = participantCount;
    }

    final response = await _api.post(
      ApiEndpoints.budgetScenarios(eventId),
      data: body,
    );
    return ScenarioModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  // Tambahkan item kebutuhan baru ke dalam skenario
  Future<void> addScenarioItem({
    required String scenarioId,
    required String name,
    String? category,
    String priority = 'normal',
    required double quantity,
    required double estimatedUnitCost,
    bool isIncluded = true,
    String? notes,
  }) async {
    final body = <String, dynamic>{
      'name': name,
      'quantity': quantity.toStringAsFixed(2),
      'estimatedUnitCost': estimatedUnitCost.toStringAsFixed(2),
      'priority': priority,
      'isIncluded': isIncluded,
    };
    if (category != null && category.trim().isNotEmpty) {
      body['category'] = category.trim();
    }
    if (notes != null && notes.trim().isNotEmpty) {
      body['notes'] = notes.trim();
    }

    await _api.post(
      ApiEndpoints.scenarioItems(scenarioId),
      data: body,
    );
  }

  // Perbarui item skenario yang belum diajukan
  Future<void> updateScenarioItem({
    required String scenarioId,
    required String itemId,
    String? name,
    String? category,
    String? priority,
    double? quantity,
    double? estimatedUnitCost,
    bool? isIncluded,
    String? notes,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name.trim();
    if (category != null) body['category'] = category.trim().isEmpty ? null : category.trim();
    if (priority != null) body['priority'] = priority;
    if (quantity != null) body['quantity'] = quantity.toStringAsFixed(2);
    if (estimatedUnitCost != null) {
      body['estimatedUnitCost'] = estimatedUnitCost.toStringAsFixed(2);
    }
    if (isIncluded != null) body['isIncluded'] = isIncluded;
    if (notes != null) body['notes'] = notes.trim().isEmpty ? null : notes.trim();

    await _api.patch(
      ApiEndpoints.scenarioItem(scenarioId, itemId),
      data: body,
    );
  }

  // Hapus item dari skenario yang belum diajukan
  Future<void> deleteScenarioItem({
    required String scenarioId,
    required String itemId,
  }) async {
    await _api.delete(ApiEndpoints.scenarioItem(scenarioId, itemId));
  }

  // Arsipkan skenario agar slot maksimal 3 skenario aktif bisa dipakai ulang
  Future<void> archiveScenario(String scenarioId, {bool isArchived = true}) async {
    await _api.patch(
      ApiEndpoints.scenarioDetail(scenarioId),
      data: {'isArchived': isArchived},
    );
  }

  // Ajukan skenario menjadi versi anggaran resmi ke Bendahara
  Future<void> submitScenario(String scenarioId) async {
    await _api.post(
      ApiEndpoints.submitScenario(scenarioId),
      data: <String, dynamic>{},
    );
  }
}
