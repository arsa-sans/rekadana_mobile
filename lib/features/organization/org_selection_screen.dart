import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_theme.dart';
import '../../core/storage/secure_storage_service.dart';
import '../../core/utils/error_sanitizer.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/architectural_pattern.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../core/widgets/reka_motion.dart';
import '../../core/widgets/shimmer_skeleton.dart';
import '../../core/widgets/state_views.dart';
import '../auth/auth_service.dart';
import '../auth/login_screen.dart';
import '../dashboard/main_shell_screen.dart';
import 'member_service.dart';
import 'models/organization_model.dart';
import 'org_service.dart';
import 'widgets/org_dialogs.dart';

class OrgSelectionScreen extends StatefulWidget {
  final List<OrganizationModel>? initialOrganizations;
  final String? initialUserName;

  const OrgSelectionScreen({
    super.key,
    this.initialOrganizations,
    this.initialUserName,
  });

  @override
  State<OrgSelectionScreen> createState() => _OrgSelectionScreenState();
}

class _OrgSelectionScreenState extends State<OrgSelectionScreen> {
  final OrgService _orgService = OrgService();
  final MemberService _memberService = MemberService();
  final AuthService _authService = AuthService();
  final SecureStorageService _storage = SecureStorageService();

  List<OrganizationModel>? _organizations;
  bool _isLoading = true;
  String? _errorMessage;
  String _userName = '';

  @override
  void initState() {
    super.initState();
    if (widget.initialOrganizations != null) {
      _organizations = widget.initialOrganizations;
      _userName = widget.initialUserName ?? 'Pengguna';
      _isLoading = false;
    } else {
      _loadInitialData();
    }
  }

  Future<void> _loadInitialData() async {
    final user = await _storage.getUser();
    if (mounted && user != null) {
      setState(() {
        _userName = user['name'] as String? ?? 'Pengguna';
      });
    }
    _fetchOrganizations();
  }

  Future<void> _fetchOrganizations() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _orgService.getOrganizations();
      if (!mounted) return;
      setState(() {
        _organizations = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = ErrorSanitizer.friendlyMessage(e);
        _isLoading = false;
      });
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Keluar dari Akun',
      message: 'Apakah Anda yakin ingin keluar dari aplikasi RekaDana?',
      confirmLabel: 'Keluar',
      isDestructive: true,
    );

    if (confirmed == true) {
      await _authService.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        SmoothPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  void _selectOrganization(OrganizationModel org) async {
    await _storage.saveContextIds(orgId: org.id);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      SmoothPageRoute(
        builder: (_) => MainShellScreen(initialOrgId: org.id),
      ),
      (route) => false,
    );
  }

  Future<void> _handleCreateOrganization() async {
    final created = await OrgDialogs.showCreateOrganizationDialog(
      context,
      _orgService,
    );
    if (created == null || !mounted) return;
    _selectOrganization(created);
  }

  Future<void> _handleJoinOrganization() async {
    final joined = await OrgDialogs.showJoinOrganizationDialog(
      context,
      _memberService,
    );
    if (joined == null || !mounted) return;
    _selectOrganization(joined.organization);
  }

  String _userInitial(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'P';
    return trimmed[0].toUpperCase();
  }

  String _orgInitials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'OR';
    if (parts.length == 1) {
      final word = parts.first.toUpperCase();
      return word.length >= 2 ? word.substring(0, 2) : word;
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cloud,
      appBar: AppBar(
        title: const Text('Pilih Organisasi'),
        actions: [
          IconButton(
            icon: const PhosphorIcon(
              PhosphorIconsRegular.signOut,
              color: AppColors.textSecondary,
              size: 22,
            ),
            tooltip: 'Keluar',
            onPressed: _handleLogout,
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchOrganizations,
          color: AppColors.forest,
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: const [OrgSelectionSkeleton()],
      );
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _fetchOrganizations,
      );
    }

    if (_organizations == null || _organizations!.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EmptyStateView(
                icon: PhosphorIconsDuotone.buildings,
                title: 'Belum Ada Organisasi',
                description:
                    'Buat organisasi baru untuk kepanitiaan Anda atau masukkan kode undangan yang dibagikan Ketua Kegiatan.',
                actionLabel: 'Gabung dengan Kode',
                onAction: _handleJoinOrganization,
              ),
              const SizedBox(height: 12),
              AppButton.ghost(
                label: 'Buat Organisasi Baru',
                icon: PhosphorIconsDuotone.plusCircle,
                onPressed: _handleCreateOrganization,
              ),
            ],
          ),
        ),
      );
    }

    final orgCount = _organizations!.length;
    final displayName = _userName.trim().isEmpty ? 'Pengguna' : _userName.trim();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
      children: [
        StaggeredEntrance(
          index: 0,
          child: ForestDiagonalBackground(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        height: 46,
                        width: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppColors.growth,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _userInitial(displayName),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.forest,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Selamat datang, $displayName',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              'Pilih ruang organisasi untuk mengelola kegiatan dan kas.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.mint,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Row(
                      children: [
                        PhosphorIcon(
                          PhosphorIconsDuotone.buildings,
                          size: 20,
                          color: AppColors.growth,
                          duotoneSecondaryColor: AppColors.mint,
                          duotoneSecondaryOpacity: 0.35,
                        ),
                        const SizedBox(width: 10),
                        AnimatedCountText(
                          count: orgCount,
                          style: AppTheme.moneyLargeStyle.copyWith(
                            fontSize: 20,
                            color: AppColors.onPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'organisasi aktif terdaftar',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.mint,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        StaggeredEntrance(
          index: 1,
          child: Row(
            children: [
              Expanded(
                child: AppButton.ghost(
                  label: 'Gabung Kode',
                  icon: PhosphorIconsDuotone.ticket,
                  size: AppButtonSize.compact,
                  onPressed: _handleJoinOrganization,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppButton(
                  label: 'Buat Organisasi',
                  icon: PhosphorIconsDuotone.plusCircle,
                  size: AppButtonSize.compact,
                  onPressed: _handleCreateOrganization,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 10.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'Daftar Organisasi Aktif',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$orgCount organisasi terdaftar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),

        ...List.generate(_organizations!.length, (idx) {
          return StaggeredEntrance(
            index: idx + 2,
            child: _buildOrgCard(_organizations![idx]),
          );
        }),
      ],
    );
  }

  Widget _buildOrgCard(OrganizationModel org) {
    final Color badgeBg;
    final Color badgeText;
    final Color badgeBorder;
    final IconData roleIcon;

    if (org.isBendahara) {
      badgeBg = AppColors.statusApprovedBg;
      badgeText = AppColors.statusApprovedText;
      badgeBorder = AppColors.statusApprovedBorder;
      roleIcon = PhosphorIconsBold.sealCheck;
    } else if (org.isKetua) {
      badgeBg = AppColors.mint;
      badgeText = AppColors.forest;
      badgeBorder = AppColors.border;
      roleIcon = PhosphorIconsBold.slidersHorizontal;
    } else {
      badgeBg = AppColors.surfaceRaised;
      badgeText = AppColors.textSecondary;
      badgeBorder = AppColors.border;
      roleIcon = PhosphorIconsBold.receipt;
    }

    return PressScaleFeedback(
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () => _selectOrganization(org),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  height: 48,
                  width: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.forest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _orgInitials(org.name),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onPrimary,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        org.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forest,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: badgeBorder, width: 1),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PhosphorIcon(roleIcon, size: 12, color: badgeText),
                            const SizedBox(width: 4),
                            Text(
                              org.roleDisplayTitle,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: badgeText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const PhosphorIcon(
                  PhosphorIconsRegular.caretRight,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
