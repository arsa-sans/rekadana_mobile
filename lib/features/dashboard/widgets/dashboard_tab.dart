import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../expenses/models/expense_request_model.dart';
import '../../organization/models/budget_version_model.dart';
import '../../organization/models/event_model.dart';
import '../../organization/models/organization_model.dart';
import '../../organization/models/report_model.dart';
import '../../scenarios/models/scenario_model.dart';

class DashboardTab extends StatelessWidget {
  final OrganizationModel organization;
  final List<EventModel> events;
  final EventModel? activeEvent;
  final BudgetVsActualReportModel? report;
  final List<BudgetVersionModel> budgetVersions;
  final List<ScenarioModel> scenarios;
  final List<ExpenseRequestModel> expenses;
  final String? currentUserId;
  final bool isLoadingEventData;
  final String? eventDataError;
  final Future<void> Function() onRefresh;
  final VoidCallback onPickOrganization;
  final VoidCallback onPickEvent;
  final VoidCallback onCreateEvent;
  final VoidCallback onOpenExpenseCreate;
  final void Function(String filter) onOpenExpensesWithFilter;
  final void Function({int initialTabIndex}) onOpenBendaharaReview;
  final VoidCallback onOpenScenarios;
  final void Function(BudgetVersionModel version) onOpenBudgetVersionDetail;
  final VoidCallback onOpenBudgetVersions;

  const DashboardTab({
    super.key,
    required this.organization,
    required this.events,
    required this.activeEvent,
    required this.report,
    required this.budgetVersions,
    required this.scenarios,
    required this.expenses,
    required this.currentUserId,
    required this.isLoadingEventData,
    required this.eventDataError,
    required this.onRefresh,
    required this.onPickOrganization,
    required this.onPickEvent,
    required this.onCreateEvent,
    required this.onOpenExpenseCreate,
    required this.onOpenExpensesWithFilter,
    required this.onOpenBendaharaReview,
    required this.onOpenScenarios,
    required this.onOpenBudgetVersionDetail,
    required this.onOpenBudgetVersions,
  });

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        color: AppColors.forest,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildOrgContextBar(context),
            const SizedBox(height: 16),
            EmptyStateView(
              icon: Icons.event_note_outlined,
              title: 'Belum Ada Kegiatan Aktif',
              description: organization.isKetua
                  ? 'Buat kegiatan pertama organisasi agar Anda dapat menyusun anggaran dan membuka pengajuan pengeluaran.'
                  : 'Ketua Kegiatan belum membuat agenda kegiatan untuk organisasi ini.',
              actionLabel: organization.isKetua ? 'Buat Kegiatan Pertama' : null,
              onAction: organization.isKetua ? onCreateEvent : null,
            ),
          ],
        ),
      );
    }

    final event = activeEvent ?? events.first;

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.forest,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          _buildOrgContextBar(context),
          const SizedBox(height: 14),

          if (isLoadingEventData && report == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: LoadingView(message: 'Memuat ringkasan anggaran kegiatan...'),
            )
          else if (eventDataError != null && report == null)
            ErrorStateView(
              message: eventDataError!,
              onRetry: onRefresh,
            )
          else ...[
            ..._buildRoleTaskBanners(event),
            _buildBudgetHeroCard(event),
            const SizedBox(height: 16),
            _buildPlannedItemsSection(event),
            const SizedBox(height: 16),
            _buildStatusStripAndPrimaryAction(event),
          ],
        ],
      ),
    );
  }

  Widget _buildOrgContextBar(BuildContext context) {
    final event = activeEvent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onPickOrganization,
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.forest,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            organization.name.isNotEmpty
                                ? organization.name.trim()[0].toUpperCase()
                                : 'R',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                organization.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.forest,
                                ),
                              ),
                              Text(
                                organization.roleDisplayTitle,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.unfold_more, size: 18, color: AppColors.textSecondary),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (event != null) ...[
            const Divider(height: 16),
            InkWell(
              onTap: onPickEvent,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    const Icon(Icons.event_note_outlined, size: 17, color: AppColors.forest),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        event.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.forest,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.mint,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            events.length > 1 ? 'Ganti (${events.length})' : '${event.participantCount} peserta',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.forest,
                            ),
                          ),
                          if (events.length > 1) ...[
                            const SizedBox(width: 2),
                            const Icon(Icons.keyboard_arrow_down, size: 14, color: AppColors.forest),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildRoleTaskBanners(EventModel event) {
    final banners = <Widget>[];
    final hasActiveBudget = report?.hasActiveBudget ?? false;

    final pendingBudgets = budgetVersions.where((v) => v.isSubmitted).toList();
    final rejectedBudgets = budgetVersions.where((v) => v.isRejected).toList();
    final pendingExpenses = expenses.where((e) => e.isPending).toList();
    final payableExpenses =
        expenses.where((e) => e.isApproved || e.isPartiallyPaid).toList();

    if (organization.isBendahara) {
      for (final bv in pendingBudgets) {
        final isSelf = bv.submittedBy != null && bv.submittedBy == currentUserId;
        if (isSelf) continue;
        banners.add(
          _buildActionBanner(
            icon: Icons.fact_check_outlined,
            title: 'Rancangan Anggaran #${bv.versionNumber} Menunggu Persetujuan',
            subtitle:
                'Diajukan oleh ${bv.submittedByName ?? 'Ketua Kegiatan'} · ${CurrencyFormatter.format(bv.snapshotTotal)}',
            bgColor: AppColors.statusSubmittedBg,
            borderColor: AppColors.statusSubmittedBorder,
            textColor: AppColors.statusSubmittedText,
            onTap: () => onOpenBudgetVersionDetail(bv),
          ),
        );
      }

      if (pendingExpenses.isNotEmpty) {
        final first = pendingExpenses.first;
        banners.add(
          _buildActionBanner(
            icon: Icons.pending_actions_outlined,
            title: '${pendingExpenses.length} Pengajuan Pengeluaran Menunggu Review',
            subtitle:
                'Terbaru: ${first.title}${first.requesterName != null ? ' oleh ${first.requesterName}' : ''} · ${CurrencyFormatter.format(first.requestedAmount)}',
            bgColor: AppColors.statusPartialBg,
            borderColor: AppColors.statusPartialBorder,
            textColor: AppColors.statusPartialText,
            onTap: () => onOpenBendaharaReview(initialTabIndex: 0),
          ),
        );
      } else if (payableExpenses.isNotEmpty) {
        banners.add(
          _buildActionBanner(
            icon: Icons.payments_outlined,
            title: '${payableExpenses.length} Pengeluaran Disetujui Siap Dicairkan',
            subtitle: 'Ketuk untuk mencatat pembayaran atau transfer kas.',
            bgColor: AppColors.mint,
            borderColor: AppColors.border,
            textColor: AppColors.forest,
            onTap: () => onOpenBendaharaReview(initialTabIndex: 1),
          ),
        );
      }
    } else if (organization.isKetua) {
      if (!hasActiveBudget) {
        if (pendingBudgets.isNotEmpty) {
          banners.add(
            _buildActionBanner(
              icon: Icons.schedule_outlined,
              title: 'Rancangan Anggaran Sedang Menunggu Bendahara',
              subtitle:
                  'Versi #${pendingBudgets.first.versionNumber} sudah diajukan dan menunggu persetujuan Bendahara.',
              bgColor: AppColors.statusSubmittedBg,
              borderColor: AppColors.statusSubmittedBorder,
              textColor: AppColors.statusSubmittedText,
              onTap: onOpenBudgetVersions,
            ),
          );
        } else if (rejectedBudgets.isNotEmpty) {
          final latestRejected = rejectedBudgets.last;
          banners.add(
            _buildActionBanner(
              icon: Icons.error_outline,
              title: 'Anggaran #${latestRejected.versionNumber} Ditolak Bendahara',
              subtitle: latestRejected.rejectionReason ?? 'Perbaiki skenario di Scenario Lab lalu ajukan ulang.',
              bgColor: AppColors.statusRejectedBg,
              borderColor: AppColors.statusRejectedBorder,
              textColor: AppColors.statusRejectedText,
              onTap: onOpenScenarios,
            ),
          );
        } else if (scenarios.isNotEmpty) {
          final readyCount = scenarios.where((s) => !s.isDeficit && !s.isSubmitted).length;
          banners.add(
            _buildActionBanner(
              icon: Icons.science_outlined,
              title: 'Anggaran Resmi Belum Aktif',
              subtitle: readyCount > 0
                  ? '$readyCount skenario siap diajukan ke Bendahara melalui Scenario Lab.'
                  : 'Sesuaikan item skenario di Scenario Lab agar sesuai pagu lalu ajukan ke Bendahara.',
              bgColor: AppColors.statusPartialBg,
              borderColor: AppColors.statusPartialBorder,
              textColor: AppColors.statusPartialText,
              onTap: onOpenScenarios,
            ),
          );
        }
      }
    } else {
      // Panitia Anggota
      if (!hasActiveBudget) {
        banners.add(
          _buildActionBanner(
            icon: Icons.info_outline,
            title: 'Menunggu Anggaran Resmi Disetujui',
            subtitle:
                'Ketua Kegiatan sedang menyiapkan rancangan anggaran dan menunggu persetujuan Bendahara.',
            bgColor: AppColors.statusPartialBg,
            borderColor: AppColors.statusPartialBorder,
            textColor: AppColors.statusPartialText,
            onTap: onOpenBudgetVersions,
          ),
        );
      } else if (expenses.isNotEmpty) {
        final mine = expenses.where((e) => e.requestedBy == currentUserId).toList();
        if (mine.isNotEmpty) {
          final latest = mine.first;
          if (latest.isRejected) {
            banners.add(
              _buildActionBanner(
                icon: Icons.cancel_outlined,
                title: 'Pengajuan "${latest.title}" Ditolak',
                subtitle: latest.rejectionReason ?? 'Periksa rincian alasan penolakan.',
                bgColor: AppColors.statusRejectedBg,
                borderColor: AppColors.statusRejectedBorder,
                textColor: AppColors.statusRejectedText,
                onTap: () => onOpenExpensesWithFilter('rejected'),
              ),
            );
          } else if (latest.isApproved && latest.reviewerName != null) {
            banners.add(
              _buildActionBanner(
                icon: Icons.check_circle_outline,
                title: 'Pengajuan "${latest.title}" Disetujui',
                subtitle:
                    'Disetujui oleh ${latest.reviewerName} · Menunggu pencairan kas.',
                bgColor: AppColors.statusApprovedBg,
                borderColor: AppColors.statusApprovedBorder,
                textColor: AppColors.statusApprovedText,
                onTap: () => onOpenExpensesWithFilter('approved'),
              ),
            );
          }
        }
      }
    }

    return banners;
  }

  Widget _buildActionBanner({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color bgColor,
    required Color borderColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 20, color: textColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: textColor,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right, size: 18, color: textColor),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Kartu hero anggaran dengan identitas visual selaras mockup HP di website.
  Widget _buildBudgetHeroCard(EventModel event) {
    final hasActive = report?.hasActiveBudget ?? false;
    final availableFunds = double.tryParse(event.availableFunds) ?? 0;
    final approvedBudget = double.tryParse(report?.approvedBudgetTotal ?? '0') ?? 0;
    final actualNet = double.tryParse(report?.actualNet ?? '0') ?? 0;
    final openCommitments = double.tryParse(report?.openCommitments ?? '0') ?? 0;
    final remaining = double.tryParse(report?.remainingControlBudget ?? '0') ?? 0;

    final allocated = actualNet + openCommitments;
    final denominator = hasActive ? approvedBudget : availableFunds;
    final progress = denominator > 0 ? (allocated / denominator).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  hasActive ? 'Total Anggaran Resmi' : 'Pagu Dana Kegiatan',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mint,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: hasActive ? AppColors.growth : AppColors.statusPartialBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  hasActive
                      ? 'Aktif v${report?.activeBudgetVersionNumber ?? 1}'
                      : 'Tahap Rencana',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: hasActive ? AppColors.forest : AppColors.statusPartialText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              CurrencyFormatter.format(hasActive ? approvedBudget : availableFunds),
              style: AppTheme.moneyLargeStyle.copyWith(
                fontSize: 28,
                color: AppColors.onPrimary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (hasActive)
            Wrap(
              spacing: 10,
              runSpacing: 4,
              children: [
                Text(
                  '${CurrencyFormatter.format(allocated)} teralokasi',
                  style: AppTheme.moneyStyle.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.growth,
                  ),
                ),
                Text(
                  'Sisa ${CurrencyFormatter.format(remaining)}',
                  style: AppTheme.moneyStyle.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mint,
                  ),
                ),
              ],
            )
          else
            Text(
              '${scenarios.length} skenario tersimpan · belum ada anggaran disetujui',
              style: const TextStyle(fontSize: 12, color: AppColors.mint),
            ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.16),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.growth),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              Text(
                'Pagu Kas: ${CurrencyFormatter.format(availableFunds)}',
                style: const TextStyle(fontSize: 11, color: AppColors.mint),
              ),
              if (hasActive) ...[
                Text(
                  'Realisasi: ${CurrencyFormatter.format(actualNet)}',
                  style: const TextStyle(fontSize: 11, color: AppColors.mint),
                ),
                Text(
                  'Komitmen: ${CurrencyFormatter.format(openCommitments)}',
                  style: const TextStyle(fontSize: 11, color: AppColors.mint),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlannedItemsSection(EventModel event) {
    final hasActive = report?.hasActiveBudget ?? false;
    final breakdown = report?.itemsBreakdown ?? [];

    if (hasActive && breakdown.isNotEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Pos Anggaran Terencana',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onOpenBudgetVersions,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: const Size(44, 36),
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    child: const Text(
                      'Detail',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...breakdown.map((item) {
                final total = double.tryParse(item.budgetTotal) ?? 0;
                final actual = double.tryParse(item.actualNet) ?? 0;
                final open = double.tryParse(item.openCommitments) ?? 0;
                final used = actual + open;
                final pct = total > 0 ? (used / total).clamp(0.0, 1.0) : 0.0;
                final barColor = used > total
                    ? AppColors.statusRejectedText
                    : pct >= 0.85
                        ? AppColors.warning
                        : AppColors.growth;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${CurrencyFormatter.format(used)} / ${CurrencyFormatter.format(total)}',
                            style: AppTheme.moneyStyle.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 6,
                          backgroundColor: AppColors.mint,
                          valueColor: AlwaysStoppedAnimation<Color>(barColor),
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

    // Jika belum ada anggaran resmi, tampilkan pratinjau skenario utama (bila ada)
    if (scenarios.isNotEmpty) {
      final preview = scenarios.first;
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Simulasi: ${preview.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onOpenScenarios,
                    child: const Text('Buka Lab', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ...preview.items.take(4).map(
                    (it) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              it.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            CurrencyFormatter.format(it.itemTotal),
                            style: AppTheme.moneyStyle.copyWith(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
              const Divider(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Simulasi (Belum Resmi)',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMuted),
                  ),
                  Text(
                    CurrencyFormatter.format(preview.scenarioTotal),
                    style: AppTheme.moneyStyle.copyWith(
                      fontSize: 14,
                      color: preview.isDeficit ? AppColors.statusRejectedText : AppColors.forest,
                    ),
                  ),
                ],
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
            const Text(
              'Pos Anggaran Terencana',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.forest,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Belum ada skenario atau anggaran resmi untuk kegiatan ini.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            if (organization.isKetua) ...[
              const SizedBox(height: 12),
              AppButton.ghost(
                label: 'Susun Skenario di Scenario Lab',
                icon: Icons.science_outlined,
                size: AppButtonSize.compact,
                fullWidth: true,
                onPressed: onOpenScenarios,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusStripAndPrimaryAction(EventModel event) {
    final hasActive = report?.hasActiveBudget ?? false;
    final pendingBudgets = budgetVersions.where((v) => v.isSubmitted).toList();

    final submittedCount = expenses.where((e) => e.isPending).length;
    final approvedCount = expenses.where((e) => e.isApproved || e.isPartiallyPaid).length;
    final paidCount = expenses.where((e) => e.isPaid).length;

    late final String ctaLabel;
    late final IconData ctaIcon;
    late final VoidCallback ctaAction;
    bool useAccent = true;

    if (organization.isBendahara) {
      final actionableBudget = pendingBudgets
          .where((b) => b.submittedBy == null || b.submittedBy != currentUserId)
          .toList();
      if (submittedCount > 0) {
        ctaLabel = 'Tinjau Pengajuan ($submittedCount)';
        ctaIcon = Icons.rate_review_outlined;
        ctaAction = () => onOpenBendaharaReview(initialTabIndex: 0);
        useAccent = false;
      } else if (actionableBudget.isNotEmpty) {
        ctaLabel = 'Review Anggaran #${actionableBudget.first.versionNumber}';
        ctaIcon = Icons.fact_check_outlined;
        ctaAction = () => onOpenBudgetVersionDetail(actionableBudget.first);
        useAccent = false;
      } else if (approvedCount > 0) {
        ctaLabel = 'Catat Pembayaran ($approvedCount)';
        ctaIcon = Icons.payments_outlined;
        ctaAction = () => onOpenBendaharaReview(initialTabIndex: 1);
      } else {
        ctaLabel = 'Lihat Riwayat Pengeluaran';
        ctaIcon = Icons.receipt_long_outlined;
        ctaAction = () => onOpenExpensesWithFilter('all');
      }
    } else if (organization.isKetua && !hasActive) {
      ctaLabel = 'Kelola Skenario Anggaran';
      ctaIcon = Icons.science_outlined;
      ctaAction = onOpenScenarios;
      useAccent = false;
    } else if (hasActive) {
      ctaLabel = 'Ajukan Pengeluaran';
      ctaIcon = Icons.add_circle_outline;
      ctaAction = onOpenExpenseCreate;
    } else {
      ctaLabel = 'Lihat Versi Anggaran';
      ctaIcon = Icons.history_edu_outlined;
      ctaAction = onOpenBudgetVersions;
      useAccent = false;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (useAccent)
          AppButton.accent(
            label: ctaLabel,
            icon: ctaIcon,
            onPressed: ctaAction,
          )
        else
          AppButton(
            label: ctaLabel,
            icon: ctaIcon,
            onPressed: ctaAction,
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildStatusPill(
              label: 'Disetujui ($approvedCount)',
              icon: Icons.check_circle_outline,
              bgColor: AppColors.statusApprovedBg,
              borderColor: AppColors.statusApprovedBorder,
              textColor: AppColors.statusApprovedText,
              onTap: () => onOpenExpensesWithFilter('approved'),
            ),
            _buildStatusPill(
              label: 'Menunggu ($submittedCount)',
              icon: Icons.access_time,
              bgColor: AppColors.statusPartialBg,
              borderColor: AppColors.statusPartialBorder,
              textColor: AppColors.statusPartialText,
              onTap: () => onOpenExpensesWithFilter('submitted'),
            ),
            _buildStatusPill(
              label: 'Lunas ($paidCount)',
              icon: Icons.task_alt,
              bgColor: AppColors.statusPaidBg,
              borderColor: AppColors.statusPaidBorder,
              textColor: AppColors.statusPaidText,
              onTap: () => onOpenExpensesWithFilter('paid'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatusPill({
    required String label,
    required IconData icon,
    required Color bgColor,
    required Color borderColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: textColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
