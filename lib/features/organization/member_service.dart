import '../../core/constants/api_endpoints.dart';
import '../../core/network/api_client.dart';
import 'models/member_model.dart';
import 'models/organization_model.dart';

class MemberService {
  final ApiClient _api;

  MemberService({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  Future<List<OrganizationMemberModel>> listMembers(String orgId) async {
    final response = await _api.get(ApiEndpoints.organizationMembers(orgId));
    final list = response['data'] as List<dynamic>? ?? [];
    return list
        .map((item) => OrganizationMemberModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<OrganizationMemberModel> addMemberByEmail(
    String orgId, {
    required String email,
    required String role,
  }) async {
    final response = await _api.post(
      ApiEndpoints.organizationMembers(orgId),
      data: {
        'email': email.trim(),
        'role': role,
      },
    );
    return OrganizationMemberModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<OrganizationMemberModel> updateMemberRole(
    String orgId,
    String memberId, {
    required String role,
  }) async {
    final response = await _api.patch(
      ApiEndpoints.organizationMember(orgId, memberId),
      data: {'role': role},
    );
    return OrganizationMemberModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<void> removeMember(String orgId, String memberId) async {
    await _api.delete(ApiEndpoints.organizationMember(orgId, memberId));
  }

  Future<List<OrganizationInviteModel>> listInvites(String orgId) async {
    final response = await _api.get(ApiEndpoints.organizationInvites(orgId));
    final list = response['data'] as List<dynamic>? ?? [];
    return list
        .map((item) => OrganizationInviteModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<OrganizationInviteModel> createInvite(
    String orgId, {
    required String role,
    int? expiresInDays,
  }) async {
    final response = await _api.post(
      ApiEndpoints.organizationInvites(orgId),
      data: {
        'role': role,
        ...?expiresInDays == null ? null : {'expiresInDays': expiresInDays},
      },
    );
    return OrganizationInviteModel.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<void> revokeInvite(String orgId, String inviteId) async {
    await _api.delete(ApiEndpoints.organizationInvite(orgId, inviteId));
  }

  Future<({OrganizationModel organization, bool alreadyMember})> joinByInviteCode(
    String code,
  ) async {
    final response = await _api.post(
      ApiEndpoints.joinOrganization,
      data: {'code': code.trim().toUpperCase()},
    );
    final data = response['data'] as Map<String, dynamic>;
    final orgJson = data['organization'] as Map<String, dynamic>;
    final alreadyMember = data['alreadyMember'] as bool? ?? false;
    return (
      organization: OrganizationModel.fromJson(orgJson),
      alreadyMember: alreadyMember,
    );
  }
}
