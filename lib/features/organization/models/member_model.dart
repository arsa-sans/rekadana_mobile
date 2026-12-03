class OrganizationMemberModel {
  final String membershipId;
  final String userId;
  final String name;
  final String email;
  final String role;
  final bool isActive;
  final String? joinedAt;

  const OrganizationMemberModel({
    required this.membershipId,
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
    this.joinedAt,
  });

  factory OrganizationMemberModel.fromJson(Map<String, dynamic> json) {
    return OrganizationMemberModel(
      membershipId: json['membershipId'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      name: json['name'] as String? ?? 'Anggota',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'panitia_anggota',
      isActive: json['isActive'] as bool? ?? true,
      joinedAt: json['joinedAt']?.toString(),
    );
  }

  String get roleDisplayTitle {
    switch (role) {
      case 'ketua_kegiatan':
        return 'Ketua Kegiatan';
      case 'bendahara':
        return 'Bendahara';
      case 'panitia_anggota':
      default:
        return 'Panitia Pelaksana';
    }
  }
}

class OrganizationInviteModel {
  final String id;
  final String organizationId;
  final String code;
  final String role;
  final String? createdByName;
  final String? expiresAt;
  final String? createdAt;

  const OrganizationInviteModel({
    required this.id,
    required this.organizationId,
    required this.code,
    required this.role,
    this.createdByName,
    this.expiresAt,
    this.createdAt,
  });

  factory OrganizationInviteModel.fromJson(Map<String, dynamic> json) {
    return OrganizationInviteModel(
      id: json['id'] as String? ?? '',
      organizationId: json['organizationId'] as String? ?? '',
      code: json['code'] as String? ?? '',
      role: json['role'] as String? ?? 'panitia_anggota',
      createdByName: json['createdByName'] as String?,
      expiresAt: json['expiresAt']?.toString(),
      createdAt: json['createdAt']?.toString(),
    );
  }

  String get roleDisplayTitle {
    switch (role) {
      case 'ketua_kegiatan':
        return 'Ketua Kegiatan';
      case 'bendahara':
        return 'Bendahara';
      case 'panitia_anggota':
      default:
        return 'Panitia Pelaksana';
    }
  }
}
