import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../../core/widgets/reka_motion.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../organization/member_service.dart';
import '../../organization/models/member_model.dart';
import '../../organization/models/organization_model.dart';

class TeamTab extends StatefulWidget {
  final OrganizationModel organization;
  final int organizationsCount;
  final String? currentUserId;
  final String currentUserName;
  final String currentUserEmail;
  final String currentBaseUrl;
  final List<OrganizationMemberModel> members;
  final List<OrganizationInviteModel> invites;
  final MemberService memberService;
  final bool isLoading;
  final String? errorMessage;
  final bool memberApiUnavailable;
  final Future<void> Function() onRefresh;
  final VoidCallback onPickOrganization;
  final VoidCallback onCreateOrganization;
  final VoidCallback onJoinOrganization;
  final VoidCallback onOpenServerConfig;
  final VoidCallback onLogout;

  const TeamTab({
    super.key,
    required this.organization,
    required this.organizationsCount,
    required this.currentUserId,
    required this.currentUserName,
    required this.currentUserEmail,
    required this.currentBaseUrl,
    required this.members,
    required this.invites,
    required this.memberService,
    required this.isLoading,
    required this.errorMessage,
    required this.memberApiUnavailable,
    required this.onRefresh,
    required this.onPickOrganization,
    required this.onCreateOrganization,
    required this.onJoinOrganization,
    required this.onOpenServerConfig,
    required this.onLogout,
  });

  @override
  State<TeamTab> createState() => _TeamTabState();
}

class _TeamTabState extends State<TeamTab> {
  String? _mutatingMemberId;
  String? _revokingInviteId;

  Future<void> _showAddMemberDialog() async {
    final added = await showDialog<OrganizationMemberModel>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddMemberDialog(
        organizationId: widget.organization.id,
        memberService: widget.memberService,
      ),
    );
    if (added != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${added.name} ditambahkan sebagai ${added.roleDisplayTitle}.'),
          backgroundColor: AppColors.forest,
        ),
      );
      await widget.onRefresh();
    }
  }

  Future<void> _showCreateInviteDialog() async {
    final created = await showDialog<OrganizationInviteModel>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CreateInviteDialog(
        organizationId: widget.organization.id,
        memberService: widget.memberService,
      ),
    );
    if (created != null && mounted) {
      await Clipboard.setData(ClipboardData(text: created.code));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kode undangan ${created.code} dibuat dan disalin ke papan klip.'),
          backgroundColor: AppColors.forest,
        ),
      );
      await widget.onRefresh();
    }
  }

  Future<void> _changeMemberRole(
    OrganizationMemberModel member,
    String newRole,
  ) async {
    if (member.role == newRole) return;
    setState(() => _mutatingMemberId = member.membershipId);
    try {
      final updated = await widget.memberService.updateMemberRole(
        widget.organization.id,
        member.membershipId,
        role: newRole,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Peran ${updated.name} diubah menjadi ${updated.roleDisplayTitle}.'),
          backgroundColor: AppColors.forest,
        ),
      );
      await widget.onRefresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.statusRejectedText,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _mutatingMemberId = null);
      }
    }
  }

  Future<void> _removeMember(OrganizationMemberModel member) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Keluarkan Anggota?',
      message:
          '${member.name} (${member.roleDisplayTitle}) akan dinonaktifkan dari ${widget.organization.name}.',
      confirmLabel: 'Keluarkan',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _mutatingMemberId = member.membershipId);
    try {
      await widget.memberService.removeMember(
        widget.organization.id,
        member.membershipId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${member.name} dikeluarkan dari organisasi.'),
          backgroundColor: AppColors.forest,
        ),
      );
      await widget.onRefresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.statusRejectedText,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _mutatingMemberId = null);
      }
    }
  }

  Future<void> _copyInviteCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Kode $code disalin ke papan klip.'),
        backgroundColor: AppColors.forest,
      ),
    );
  }

  Future<void> _revokeInvite(OrganizationInviteModel invite) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Nonaktifkan Kode Undangan?',
      message: 'Kode ${invite.code} tidak akan bisa dipakai lagi untuk bergabung.',
      confirmLabel: 'Nonaktifkan',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _revokingInviteId = invite.id);
    try {
      await widget.memberService.revokeInvite(
        widget.organization.id,
        invite.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kode ${invite.code} dinonaktifkan.'),
          backgroundColor: AppColors.forest,
        ),
      );
      await widget.onRefresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.statusRejectedText,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _revokingInviteId = null);
      }
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Keluar dari Akun?',
      message: 'Anda perlu masuk kembali untuk mengakses organisasi dan anggaran kegiatan.',
      confirmLabel: 'Keluar',
      isDestructive: true,
    );
    if (confirmed == true) {
      widget.onLogout();
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: widget.onRefresh,
      color: AppColors.forest,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          _buildIdentityAndOrgCard(),
          const SizedBox(height: 16),
          if (widget.memberApiUnavailable) ...[
            _buildServerUpgradeBanner(),
            const SizedBox(height: 16),
          ] else ...[
            _buildMembersSection(),
            const SizedBox(height: 16),
            _buildInvitesSection(),
            const SizedBox(height: 16),
          ],
          _buildWorkspaceActionsCard(),
        ],
      ),
    );
  }

  Widget _buildIdentityAndOrgCard() {
    final initial = widget.currentUserName.isNotEmpty
        ? widget.currentUserName.trim()[0].toUpperCase()
        : 'U';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.forest,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.currentUserName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forest,
                        ),
                      ),
                      if (widget.currentUserEmail.isNotEmpty)
                        Text(
                          widget.currentUserEmail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Organisasi Aktif',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.organization.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forest,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.mint,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Text(
                              widget.organization.roleDisplayTitle,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.forest,
                              ),
                            ),
                          ),
                          Text(
                            '@${widget.organization.slug}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppButton.ghost(
                  label: 'Ganti',
                  size: AppButtonSize.compact,
                  fullWidth: false,
                  onPressed: widget.onPickOrganization,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServerUpgradeBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.statusPartialBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.statusPartialBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              PhosphorIcon(
                PhosphorIconsDuotone.cloudSlash,
                size: 18,
                color: AppColors.statusPartialText,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Fitur Tim Belum Aktif di Server Ini',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.statusPartialText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Endpoint manajemen anggota dan kode undangan mengembalikan HTTP 404 pada server terhubung. Deploy pembaruan backend RekaDana atau arahkan Base URL ke server lokal untuk mengelola anggota.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textPrimary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 10),
          AppButton.ghost(
            label: 'Atur Alamat Server',
            size: AppButtonSize.compact,
            fullWidth: false,
            onPressed: widget.onOpenServerConfig,
          ),
        ],
      ),
    );
  }

  Widget _buildMembersSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Anggota Kepanitiaan (${widget.members.length})',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forest,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.organization.isKetua
                            ? 'Tambahkan rekan panitia via email atau atur pembagian peran.'
                            : 'Daftar pengurus aktif di organisasi ini.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.organization.isKetua) ...[
                  const SizedBox(width: 8),
                  AppButton.accent(
                    label: 'Tambah',
                    icon: PhosphorIconsDuotone.userPlus,
                    size: AppButtonSize.compact,
                    fullWidth: false,
                    onPressed: _showAddMemberDialog,
                  ),
                ],
              ],
            ),
            if (widget.members.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildRoleCompositionStrip(),
            ],
            const SizedBox(height: 12),
            if (widget.isLoading && widget.members.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: ListCardSkeleton(itemCount: 2),
              )
            else if (widget.errorMessage != null && widget.members.isEmpty)
              ErrorStateView(
                message: widget.errorMessage!,
                onRetry: widget.onRefresh,
              )
            else if (widget.members.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Belum ada anggota lain di organisasi ini.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              )
            else
              ...widget.members.asMap().entries.map(
                (entry) => StaggeredEntrance(
                  index: entry.key,
                  child: _buildMemberTile(entry.value),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleCompositionStrip() {
    final ketuaCount =
        widget.members.where((m) => m.role == 'ketua_kegiatan').length;
    final bendaharaCount =
        widget.members.where((m) => m.role == 'bendahara').length;
    final panitiaCount =
        widget.members.where((m) => m.role == 'panitia_anggota').length;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _buildRoleChip('Ketua', ketuaCount),
        _buildRoleChip('Bendahara', bendaharaCount),
        _buildRoleChip('Panitia', panitiaCount),
      ],
    );
  }

  Widget _buildRoleChip(String label, int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.mintSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedCountText(
            count: count,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberTile(OrganizationMemberModel member) {
    final isSelf =
        widget.currentUserId != null && member.userId == widget.currentUserId;
    final isMutating = _mutatingMemberId == member.membershipId;
    final avatarChar = member.name.isNotEmpty
        ? member.name.trim()[0].toUpperCase()
        : 'A';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cloud,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelf ? AppColors.forest : AppColors.mint,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              avatarChar,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isSelf ? AppColors.onPrimary : AppColors.forest,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      member.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.forest,
                      ),
                    ),
                    if (isSelf)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.forest,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Anda',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.onPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  member.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    member.roleDisplayTitle,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.forest,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (widget.organization.isKetua)
            if (isMutating)
              const Padding(
                padding: EdgeInsets.all(10),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.forest,
                  ),
                ),
              )
            else
              PopupMenuButton<String>(
                tooltip: 'Atur Anggota',
                icon: const PhosphorIcon(
                  PhosphorIconsRegular.dotsThreeVertical,
                  color: AppColors.textSecondary,
                ),
                onSelected: (action) {
                  if (action == 'remove') {
                    _removeMember(member);
                  } else {
                    _changeMemberRole(member, action);
                  }
                },
                itemBuilder: (_) => [
                  if (member.role != 'ketua_kegiatan')
                    const PopupMenuItem(
                      value: 'ketua_kegiatan',
                      child: Text('Jadikan Ketua Kegiatan'),
                    ),
                  if (member.role != 'bendahara')
                    const PopupMenuItem(
                      value: 'bendahara',
                      child: Text('Jadikan Bendahara'),
                    ),
                  if (member.role != 'panitia_anggota')
                    const PopupMenuItem(
                      value: 'panitia_anggota',
                      child: Text('Jadikan Panitia Pelaksana'),
                    ),
                  if (!isSelf) ...[
                    const PopupMenuDivider(),
                    const PopupMenuItem(
                      value: 'remove',
                      child: Text(
                        'Keluarkan dari Organisasi',
                        style: TextStyle(color: AppColors.statusRejectedText),
                      ),
                    ),
                  ],
                ],
              ),
        ],
      ),
    );
  }

  Widget _buildInvitesSection() {
    if (!widget.organization.isKetua) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: PhosphorIcon(
                  PhosphorIconsDuotone.key,
                  size: 18,
                  color: AppColors.forest,
                  duotoneSecondaryColor: AppColors.growth,
                  duotoneSecondaryOpacity: 0.25,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Kode undangan dikelola oleh Ketua Kegiatan. Anda tetap dapat bergabung ke organisasi lain menggunakan kode undangan pada menu di bawah.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kode Undangan Aktif',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forest,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Bagikan kode ini agar rekan dapat langsung bergabung lewat aplikasi.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppButton(
                  label: 'Buat Kode',
                  icon: PhosphorIconsDuotone.linkSimple,
                  size: AppButtonSize.compact,
                  fullWidth: false,
                  onPressed: _showCreateInviteDialog,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.invites.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Belum ada kode undangan aktif. Buat kode baru untuk mengundang Bendahara atau Panitia.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              )
            else
              ...widget.invites.map((invite) {
                final isRevoking = _revokingInviteId == invite.id;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.cloud,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SelectableText(
                              invite.code,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                                color: AppColors.forest,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                Text(
                                  'Peran: ${invite.roleDisplayTitle}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                if (invite.expiresAt != null)
                                  Text(
                                    'Berlaku s.d. ${DateFormatter.formatDate(invite.expiresAt)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        tooltip: 'Salin Kode',
                        onPressed: () => _copyInviteCode(invite.code),
                        icon: const PhosphorIcon(
                          PhosphorIconsDuotone.copy,
                          size: 20,
                        ),
                        color: AppColors.forest,
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                      ),
                      if (isRevoking)
                        const Padding(
                          padding: EdgeInsets.all(10),
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.forest,
                            ),
                          ),
                        )
                      else
                        IconButton(
                          tooltip: 'Nonaktifkan Kode',
                          onPressed: () => _revokeInvite(invite),
                          icon: const PhosphorIcon(
                            PhosphorIconsDuotone.trash,
                            size: 20,
                          ),
                          color: AppColors.statusRejectedText,
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                        ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkspaceActionsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Organisasi & Pengaturan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.forest,
              ),
            ),
            const SizedBox(height: 10),
            _buildActionRow(
              icon: PhosphorIconsDuotone.userPlus,
              title: 'Gabung Organisasi via Kode',
              subtitle: 'Masukkan kode undangan untuk bergabung ke tim kepanitiaan lain',
              onTap: widget.onJoinOrganization,
            ),
            const Divider(height: 1),
            _buildActionRow(
              icon: PhosphorIconsDuotone.buildings,
              title: 'Buat Organisasi Baru',
              subtitle: 'Mulai ruang kerja baru dan undang anggota tim Anda',
              onTap: widget.onCreateOrganization,
            ),
            const Divider(height: 1),
            _buildActionRow(
              icon: PhosphorIconsDuotone.arrowsLeftRight,
              title: 'Ganti Organisasi Aktif (${widget.organizationsCount})',
              subtitle: 'Beralih antar organisasi atau peran kepanitiaan',
              onTap: widget.onPickOrganization,
            ),
            const Divider(height: 1),
            _buildActionRow(
              icon: PhosphorIconsDuotone.hardDrives,
              title: 'Alamat Server API',
              subtitle: widget.currentBaseUrl,
              onTap: widget.onOpenServerConfig,
            ),
            const SizedBox(height: 14),
            AppButton.ghost(
              label: 'Keluar dari Akun',
              icon: PhosphorIconsDuotone.signOut,
              foregroundColor: AppColors.statusRejectedText,
              borderColor: AppColors.statusRejectedBorder,
              onPressed: _confirmLogout,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionRow({
    required Object icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return PressScaleFeedback(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.mintSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: PhosphorIcon(
                      icon,
                      size: 18,
                      color: AppColors.forest,
                      duotoneSecondaryColor: AppColors.growth,
                      duotoneSecondaryOpacity: 0.25,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.forest,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const PhosphorIcon(
                  PhosphorIconsRegular.caretRight,
                  size: 18,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AddMemberDialog extends StatefulWidget {
  final String organizationId;
  final MemberService memberService;

  const _AddMemberDialog({
    required this.organizationId,
    required this.memberService,
  });

  @override
  State<_AddMemberDialog> createState() => _AddMemberDialogState();
}

class _AddMemberDialogState extends State<_AddMemberDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  String _selectedRole = 'panitia_anggota';
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final member = await widget.memberService.addMemberByEmail(
        widget.organizationId,
        email: _emailCtrl.text.trim(),
        role: _selectedRole,
      );
      if (mounted) Navigator.of(context).pop(member);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: AppColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tambah Anggota via Email',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Pengguna harus sudah mendaftarkan akun di RekaDana terlebih dahulu.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                if (_errorMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.statusRejectedBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.statusRejectedBorder),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.statusRejectedText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                AppTextField(
                  controller: _emailCtrl,
                  label: 'Email Akun Terdaftar',
                  hint: 'nama@organisasi.id',
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null ||
                        !value.contains('@') ||
                        !value.contains('.')) {
                      return 'Masukkan alamat email yang valid.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                const Text(
                  'Peran Kepanitiaan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _selectedRole,
                  decoration: const InputDecoration(),
                  items: const [
                    DropdownMenuItem(
                      value: 'panitia_anggota',
                      child: Text('Panitia Pelaksana'),
                    ),
                    DropdownMenuItem(
                      value: 'bendahara',
                      child: Text('Bendahara'),
                    ),
                    DropdownMenuItem(
                      value: 'ketua_kegiatan',
                      child: Text('Ketua Kegiatan'),
                    ),
                  ],
                  onChanged: _isSubmitting
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _selectedRole = value);
                          }
                        },
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: AppButton.ghost(
                        label: 'Batal',
                        onPressed:
                            _isSubmitting ? null : () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(
                        label: 'Tambahkan',
                        isLoading: _isSubmitting,
                        onPressed: _submit,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CreateInviteDialog extends StatefulWidget {
  final String organizationId;
  final MemberService memberService;

  const _CreateInviteDialog({
    required this.organizationId,
    required this.memberService,
  });

  @override
  State<_CreateInviteDialog> createState() => _CreateInviteDialogState();
}

class _CreateInviteDialogState extends State<_CreateInviteDialog> {
  String _selectedRole = 'panitia_anggota';
  int? _expiresInDays = 7;
  bool _isSubmitting = false;
  String? _errorMessage;

  Future<void> _submit() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });
    try {
      final invite = await widget.memberService.createInvite(
        widget.organizationId,
        role: _selectedRole,
        expiresInDays: _expiresInDays,
      );
      if (mounted) Navigator.of(context).pop(invite);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: AppColors.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Buat Kode Undangan',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.forest,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Siapa pun yang memasukkan kode ini akan bergabung sesuai peran yang dipilih.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              if (_errorMessage != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.statusRejectedBg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.statusRejectedBorder),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.statusRejectedText,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              const Text(
                'Peran yang Diberikan',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
                decoration: const InputDecoration(),
                items: const [
                  DropdownMenuItem(
                    value: 'panitia_anggota',
                    child: Text('Panitia Pelaksana'),
                  ),
                  DropdownMenuItem(
                    value: 'bendahara',
                    child: Text('Bendahara'),
                  ),
                  DropdownMenuItem(
                    value: 'ketua_kegiatan',
                    child: Text('Ketua Kegiatan'),
                  ),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() => _selectedRole = value);
                        }
                      },
              ),
              const SizedBox(height: 14),
              const Text(
                'Masa Berlaku Kode',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<int?>(
                initialValue: _expiresInDays,
                decoration: const InputDecoration(),
                items: const [
                  DropdownMenuItem(value: 7, child: Text('7 hari')),
                  DropdownMenuItem(value: 30, child: Text('30 hari')),
                  DropdownMenuItem(value: null, child: Text('Tanpa batas waktu')),
                ],
                onChanged: _isSubmitting
                    ? null
                    : (value) => setState(() => _expiresInDays = value),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: AppButton.ghost(
                      label: 'Batal',
                      onPressed:
                          _isSubmitting ? null : () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: 'Buat Kode',
                      isLoading: _isSubmitting,
                      onPressed: _submit,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
