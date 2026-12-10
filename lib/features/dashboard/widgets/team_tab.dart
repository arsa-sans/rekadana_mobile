import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/error_sanitizer.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/confirmation_dialog.dart';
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
  final VoidCallback onLogout;

  const TeamTab({
    super.key,
    required this.organization,
    required this.organizationsCount,
    required this.currentUserId,
    required this.currentUserName,
    required this.currentUserEmail,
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
    required this.onLogout,
  });

  @override
  State<TeamTab> createState() => _TeamTabState();
}

class _TeamTabState extends State<TeamTab> {
  String? _mutatingMemberId;
  String? _revokingInviteId;

  Future<void> _showAddMemberSheet() async {
    final added = await showModalBottomSheet<OrganizationMemberModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _AddMemberSheet(
        organizationId: widget.organization.id,
        memberService: widget.memberService,
      ),
    );
    if (added != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${added.name} ditambahkan sebagai ${added.roleDisplayTitle}.',
          ),
          backgroundColor: AppColors.forest,
        ),
      );
      await widget.onRefresh();
    }
  }

  Future<void> _showCreateInviteSheet() async {
    final created = await showModalBottomSheet<OrganizationInviteModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _CreateInviteSheet(
        organizationId: widget.organization.id,
        memberService: widget.memberService,
      ),
    );
    if (created != null && mounted) {
      await Clipboard.setData(ClipboardData(text: created.code));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kode undangan ${created.code} dibuat dan disalin.'),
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
          content: Text(
            'Peran ${updated.name} diubah menjadi ${updated.roleDisplayTitle}.',
          ),
          backgroundColor: AppColors.forest,
        ),
      );
      await widget.onRefresh();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorSanitizer.friendlyMessage(e)),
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
          content: Text(ErrorSanitizer.friendlyMessage(e)),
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
      message:
          'Kode ${invite.code} tidak dapat digunakan lagi untuk bergabung ke organisasi.',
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
          content: Text(ErrorSanitizer.friendlyMessage(e)),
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
      message:
          'Anda perlu masuk kembali untuk mengakses organisasi dan anggaran kegiatan.',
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
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          _buildIdentityAndOrgCard(),
          const SizedBox(height: 14),
          if (!widget.isLoading && widget.memberApiUnavailable) ...[
            _buildTeamUnavailableBanner(),
            const SizedBox(height: 14),
          ] else ...[
            _buildMembersSection(),
            const SizedBox(height: 14),
            _buildInvitesSection(),
            const SizedBox(height: 14),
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
                          color: AppColors.textPrimary,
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
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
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

  Widget _buildTeamUnavailableBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.statusPartialBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.statusPartialBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PhosphorIcon(
            PhosphorIconsDuotone.info,
            size: 20,
            color: AppColors.statusPartialText,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Manajemen Tim Belum Tersedia',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.statusPartialText,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Daftar anggota dan kode undangan belum dapat dimuat saat ini. Tarik ke bawah untuk mencoba lagi.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: widget.onRefresh,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: const PhosphorIcon(
                    PhosphorIconsRegular.arrowsClockwise,
                    size: 16,
                  ),
                  label: const Text('Muat Ulang'),
                ),
              ],
            ),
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
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.organization.isKetua
                            ? 'Tambahkan rekan panitia atau atur pembagian peran.'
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
                    icon: PhosphorIconsBold.userPlus,
                    size: AppButtonSize.compact,
                    fullWidth: false,
                    onPressed: _showAddMemberSheet,
                  ),
                ],
              ],
            ),
            if (!widget.isLoading && widget.members.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildRoleCompositionStrip(),
            ],
            const SizedBox(height: 12),
            if (widget.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: TeamMembersSkeleton(itemCount: 3),
              )
            else if (widget.errorMessage != null && widget.members.isEmpty)
              ErrorStateView(
                message: widget.errorMessage!,
                onRetry: widget.onRefresh,
              )
            else ...[
              if (widget.errorMessage != null)
                InlineErrorBanner(
                  message: widget.errorMessage!,
                  onRetry: widget.onRefresh,
                ),
              if (widget.members.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Belum ada anggota lain di organisasi ini.',
                    style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                )
              else
                ...widget.members.asMap().entries.map(
                      (entry) => Column(
                        children: [
                          if (entry.key > 0) const Divider(height: 1),
                          _buildMemberTile(entry.value),
                        ],
                      ),
                    ),
            ],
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.mintSoft,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            count.toString(),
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

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: AppColors.mint,
            child: Text(
              avatarChar,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.forest,
              ),
            ),
          ),
          const SizedBox(width: 12),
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
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (isSelf)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mint,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Anda',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.forest,
                          ),
                        ),
                      ),
                  ],
                ),
                if (member.email.isNotEmpty) ...[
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
                ],
                const SizedBox(height: 4),
                Text(
                  member.roleDisplayTitle,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.forest,
                  ),
                ),
              ],
            ),
          ),
          if (widget.organization.isKetua)
            if (isMutating)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: ShimmerBox(
                  width: 24,
                  height: 24,
                  borderRadius: 6,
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
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const PhosphorIcon(
                PhosphorIconsDuotone.key,
                size: 20,
                color: AppColors.forest,
                duotoneSecondaryColor: AppColors.growth,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Kode undangan dikelola oleh Ketua Kegiatan. Anda dapat bergabung ke organisasi lain menggunakan menu di bawah.',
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
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Bagikan kode ini agar panitia bisa langsung bergabung.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppButton.ghost(
                  label: 'Buat Kode',
                  icon: PhosphorIconsBold.ticket,
                  size: AppButtonSize.compact,
                  fullWidth: false,
                  onPressed: _showCreateInviteSheet,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.isLoading)
              const TeamInvitesSkeleton(itemCount: 2)
            else if (widget.invites.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Belum ada kode undangan aktif. Tekan Buat Kode untuk membagikan akses tim.',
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
                    borderRadius: BorderRadius.circular(10),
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
                          PhosphorIconsRegular.copy,
                          size: 20,
                        ),
                        color: AppColors.forest,
                      ),
                      if (isRevoking)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: ShimmerBox(
                            width: 24,
                            height: 24,
                            borderRadius: 6,
                          ),
                        )
                      else
                        IconButton(
                          tooltip: 'Nonaktifkan Kode',
                          onPressed: () => _revokeInvite(invite),
                          icon: const PhosphorIcon(
                            PhosphorIconsRegular.trash,
                            size: 20,
                          ),
                          color: AppColors.statusRejectedText,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
            child: Text(
              'Organisasi & Akun',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          ListTile(
            leading: const PhosphorIcon(
              PhosphorIconsRegular.ticket,
              color: AppColors.forest,
            ),
            title: const Text('Gabung Organisasi via Kode'),
            subtitle: const Text('Masukkan kode undangan tim kepanitiaan lain'),
            trailing: const PhosphorIcon(
              PhosphorIconsRegular.caretRight,
              size: 16,
            ),
            onTap: widget.onJoinOrganization,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const PhosphorIcon(
              PhosphorIconsRegular.buildings,
              color: AppColors.forest,
            ),
            title: const Text('Buat Organisasi Baru'),
            subtitle: const Text('Mulai ruang kerja baru dan undang anggota'),
            trailing: const PhosphorIcon(
              PhosphorIconsRegular.caretRight,
              size: 16,
            ),
            onTap: widget.onCreateOrganization,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const PhosphorIcon(
              PhosphorIconsRegular.arrowsLeftRight,
              color: AppColors.forest,
            ),
            title: Text('Ganti Organisasi (${widget.organizationsCount})'),
            subtitle: const Text('Beralih antar organisasi aktif'),
            trailing: const PhosphorIcon(
              PhosphorIconsRegular.caretRight,
              size: 16,
            ),
            onTap: widget.onPickOrganization,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: AppButton.ghost(
              label: 'Keluar dari Akun',
              icon: PhosphorIconsRegular.signOut,
              foregroundColor: AppColors.statusRejectedText,
              borderColor: AppColors.statusRejectedBorder,
              onPressed: _confirmLogout,
            ),
          ),
        ],
      ),
    );
  }
}

class _AddMemberSheet extends StatefulWidget {
  final String organizationId;
  final MemberService memberService;

  const _AddMemberSheet({
    required this.organizationId,
    required this.memberService,
  });

  @override
  State<_AddMemberSheet> createState() => _AddMemberSheetState();
}

class _AddMemberSheetState extends State<_AddMemberSheet> {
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
          _errorMessage = ErrorSanitizer.friendlyMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tambah Anggota',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Pengguna harus sudah memiliki akun RekaDana terlebih dahulu.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.statusRejectedBg,
                    borderRadius: BorderRadius.circular(10),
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
                textInputAction: TextInputAction.done,
                maxLength: 254,
                validator: (value) {
                  if (value == null || !value.contains('@') || !value.contains('.')) {
                    return 'Masukkan email yang valid.';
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
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedRole,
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
    );
  }
}

class _CreateInviteSheet extends StatefulWidget {
  final String organizationId;
  final MemberService memberService;

  const _CreateInviteSheet({
    required this.organizationId,
    required this.memberService,
  });

  @override
  State<_CreateInviteSheet> createState() => _CreateInviteSheetState();
}

class _CreateInviteSheetState extends State<_CreateInviteSheet> {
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
          _errorMessage = ErrorSanitizer.friendlyMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Buat Kode Undangan',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Siapa pun yang memasukkan kode ini akan bergabung sesuai peran yang dipilih.',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.statusRejectedBg,
                  borderRadius: BorderRadius.circular(10),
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
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: _selectedRole,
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
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<int?>(
              initialValue: _expiresInDays,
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
    );
  }
}
