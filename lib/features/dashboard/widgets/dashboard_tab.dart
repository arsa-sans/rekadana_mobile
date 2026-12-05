import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/budget_allocation_chart.dart';
import '../../../core/widgets/budget_hero_card.dart';
import '../../../core/widgets/reka_motion.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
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
  final void Function(ExpenseRequestModel expense)? onOpenExpenseDetail;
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
    this.onOpenExpenseDetail,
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
              icon: PhosphorIconsDuotone.calendarCheck,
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
    final hasActive = report?.hasActiveBudget ?? false;
    final availableFunds = double.tryParse(event.availableFunds) ?? 0;
    final approvedBudget = double.tryParse(report?.approvedBudgetTotal ?? '0') ?? 0;
    final actualNet = double.tryParse(report?.actualNet ?? '0') ?? 0;
    final openCommitments = double.tryParse(report?.openCommitments ?? '0') ?? 0;
    final remaining = double.tryParse(report?.remainingControlBudget ?? '0') ?? 0;

    return RefreshIndicator(
      onRefresh: onRefresh,
      color: AppColors.forest,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          StaggeredEntrance(
            index: 0,
            child: _buildOrgContextBar(context),
          ),
          const SizedBox(height: 14),

          if (isLoadingEventData && report == null)
            const DashboardSkeleton()
          else if (eventDataError != null && report == null)
            ErrorStateView(
              message: eventDataError!,
              onRetry: onRefresh,
            )
          else ...[
            ..._buildRoleTaskBanners(event),
            StaggeredEntrance(
              index: 1,
              child: BudgetHeroCard(
                hasActiveBudget: hasActive,
                activeBudgetVersionNumber: report?.activeBudgetVersionNumber,
                availableFunds: availableFunds,
                approvedBudget: approvedBudget,
                actualNet: actualNet,
                openCommitments: openCommitments,
                remainingControl: remaining,
                scenariosCount: scenarios.length,
              ),
            ),
            const SizedBox(height: 14),
            StaggeredEntrance(
              index: 2,
              child: _buildQuickActionDock(event),
            ),
            const SizedBox(height: 16),
            StaggeredEntrance(
              index: 3,
              child: _buildStatusPulseStrip(),
            ),
            const SizedBox(height: 16),
            StaggeredEntrance(
              index: 4,
              child: _buildPlannedItemsSection(event),
            ),
            if (expenses.isNotEmpty) ...[
              const SizedBox(height: 16),
              StaggeredEntrance(
                index: 5,
                child: _buildRecentExpensesSection(),
              ),
            ],
            const SizedBox(height: 16),
            StaggeredEntrance(
              index: 6,
              child: _buildPrimaryAction(event),
            ),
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
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PressScaleFeedback(
            child: InkWell(
              onTap: onPickOrganization,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.forest,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        organization.name.isNotEmpty
                            ? organization.name.trim()[0].toUpperCase()
                            : 'R',
                        style: const TextStyle(
                          fontSize: 14,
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
                    const PhosphorIcon(
                      PhosphorIconsRegular.caretUpDown,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (event != null) ...[
            const Divider(height: 16),
            PressScaleFeedback(
              child: InkWell(
                onTap: onPickEvent,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      const PhosphorIcon(
                        PhosphorIconsDuotone.calendarCheck,
                        size: 18,
                        color: AppColors.forest,
                        duotoneSecondaryColor: AppColors.growth,
                      ),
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mint,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              events.length > 1
                                  ? 'Ganti (${events.length})'
                                  : '${event.participantCount} peserta',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.forest,
                              ),
                            ),
                            if (events.length > 1) ...[
                              const SizedBox(width: 3),
                              const PhosphorIcon(
                                PhosphorIconsBold.caretDown,
                                size: 12,
                                color: AppColors.forest,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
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
            icon: PhosphorIconsDuotone.sealCheck,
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
            icon: PhosphorIconsDuotone.listChecks,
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
            icon: PhosphorIconsDuotone.moneyWavy,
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
              icon: PhosphorIconsDuotone.clock,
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
              icon: PhosphorIconsDuotone.warningCircle,
              title: 'Anggaran #${latestRejected.versionNumber} Ditolak Bendahara',
              subtitle: latestRejected.rejectionReason ??
                  'Perbaiki skenario di Scenario Lab lalu ajukan ulang.',
              bgColor: AppColors.statusRejectedBg,
              borderColor: AppColors.statusRejectedBorder,
              textColor: AppColors.statusRejectedText,
              onTap: onOpenScenarios,
            ),
          );
        } else if (scenarios.isNotEmpty) {
          final readyCount =
              scenarios.where((s) => !s.isDeficit && !s.isSubmitted).length;
          banners.add(
            _buildActionBanner(
              icon: PhosphorIconsDuotone.slidersHorizontal,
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
      if (!hasActiveBudget) {
        banners.add(
          _buildActionBanner(
            icon: PhosphorIconsDuotone.info,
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
        final mine =
            expenses.where((e) => e.requestedBy == currentUserId).toList();
        if (mine.isNotEmpty) {
          final latest = mine.first;
          if (latest.isRejected) {
            banners.add(
              _buildActionBanner(
                icon: PhosphorIconsDuotone.xCircle,
                title: 'Pengajuan "${latest.title}" Ditolak',
                subtitle: latest.rejectionReason ??
                    'Periksa rincian alasan penolakan.',
                bgColor: AppColors.statusRejectedBg,
                borderColor: AppColors.statusRejectedBorder,
                textColor: AppColors.statusRejectedText,
                onTap: () => onOpenExpensesWithFilter('rejected'),
              ),
            );
          } else if (latest.isApproved && latest.reviewerName != null) {
            banners.add(
              _buildActionBanner(
                icon: PhosphorIconsDuotone.checkCircle,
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
    required Object icon,
    required String title,
    required String subtitle,
    required Color bgColor,
    required Color borderColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: PressScaleFeedback(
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
                  PhosphorIcon(icon, size: 20, color: textColor),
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
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  PhosphorIcon(
                    PhosphorIconsRegular.caretRight,
                    size: 16,
                    color: textColor,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionDock(EventModel event) {
    final hasActive = report?.hasActiveBudget ?? false;
    final items = <Widget>[
      if (hasActive)
        _QuickActionTile(
          icon: PhosphorIconsDuotone.plusCircle,
          label: 'Ajukan Biaya',
          accent: true,
          onTap: onOpenExpenseCreate,
        ),
      if (organization.isBendahara)
        _QuickActionTile(
          icon: PhosphorIconsDuotone.listChecks,
          label: 'Review Kas',
          onTap: () => onOpenBendaharaReview(initialTabIndex: 0),
        ),
      _QuickActionTile(
        icon: PhosphorIconsDuotone.slidersHorizontal,
        label: 'Scenario Lab',
        onTap: onOpenScenarios,
      ),
      _QuickActionTile(
        icon: PhosphorIconsDuotone.sealCheck,
        label: 'Versi RAB',
        onTap: onOpenBudgetVersions,
      ),
    ];

    return Row(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: items[i]),
        ],
      ],
    );
  }

  Widget _buildStatusPulseStrip() {
    final submittedCount = expenses.where((e) => e.isPending).length;
    final approvedCount =
        expenses.where((e) => e.isApproved || e.isPartiallyPaid).length;
    final paidCount = expenses.where((e) => e.isPaid).length;

    return Row(
      children: [
        Expanded(
          child: _StatusPulseCard(
            label: 'Menunggu',
            count: submittedCount,
            icon: PhosphorIconsBold.clock,
            accentColor: AppColors.statusSubmittedText,
            onTap: () => onOpenExpensesWithFilter('submitted'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatusPulseCard(
            label: 'Disetujui',
            count: approvedCount,
            icon: PhosphorIconsBold.checkCircle,
            accentColor: AppColors.statusApprovedText,
            onTap: () => onOpenExpensesWithFilter('approved'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatusPulseCard(
            label: 'Lunas',
            count: paidCount,
            icon: PhosphorIconsFill.sealCheck,
            accentColor: AppColors.statusPaidText,
            onTap: () => onOpenExpensesWithFilter('paid'),
          ),
        ),
      ],
    );
  }

  Widget _buildPlannedItemsSection(EventModel event) {
    final hasActive = report?.hasActiveBudget ?? false;
    final breakdown = report?.itemsBreakdown ?? [];

    if (hasActive && breakdown.isNotEmpty) {
      return BudgetAllocationChart(
        items: breakdown,
        onOpenDetail: onOpenBudgetVersions,
      );
    }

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
                    child: Row(
                      children: [
                        const PhosphorIcon(
                          PhosphorIconsDuotone.slidersHorizontal,
                          size: 18,
                          color: AppColors.forest,
                          duotoneSecondaryColor: AppColors.growth,
                        ),
                        const SizedBox(width: 8),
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
                      ],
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
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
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
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  AnimatedCurrencyText(
                    value: preview.scenarioTotal,
                    style: AppTheme.moneyStyle.copyWith(
                      fontSize: 14,
                      color: preview.isDeficit
                          ? AppColors.statusRejectedText
                          : AppColors.forest,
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
            const Row(
              children: [
                PhosphorIcon(
                  PhosphorIconsDuotone.chartPieSlice,
                  size: 18,
                  color: AppColors.forest,
                  duotoneSecondaryColor: AppColors.growth,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pos Anggaran Terencana',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                ),
              ],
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
                icon: PhosphorIconsDuotone.slidersHorizontal,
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

  Widget _buildRecentExpensesSection() {
    final recent = expenses.take(3).toList();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const PhosphorIcon(
                  PhosphorIconsDuotone.receipt,
                  size: 18,
                  color: AppColors.forest,
                  duotoneSecondaryColor: AppColors.growth,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Pengajuan Terbaru',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => onOpenExpensesWithFilter('all'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: const Size(44, 38),
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  child: const Text(
                    'Lihat Semua',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...List.generate(recent.length, (i) {
              final item = recent[i];
              return Column(
                children: [
                  if (i > 0) const Divider(height: 12),
                  InkWell(
                    onTap: () {
                      if (onOpenExpenseDetail != null) {
                        onOpenExpenseDetail!(item);
                      } else {
                        onOpenExpensesWithFilter('all');
                      }
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.forest,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    StatusBadge(status: item.status),
                                    if (item.createdAt != null)
                                      Text(
                                        DateFormatter.formatDate(item.createdAt),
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
                          Text(
                            CurrencyFormatter.format(item.requestedAmount),
                            style: AppTheme.moneyStyle.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.forest,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryAction(EventModel event) {
    final hasActive = report?.hasActiveBudget ?? false;
    final pendingBudgets = budgetVersions.where((v) => v.isSubmitted).toList();
    final submittedCount = expenses.where((e) => e.isPending).length;
    final approvedCount =
        expenses.where((e) => e.isApproved || e.isPartiallyPaid).length;

    late final String ctaLabel;
    late final Object ctaIcon;
    late final VoidCallback ctaAction;
    bool useAccent = true;

    if (organization.isBendahara) {
      final actionableBudget = pendingBudgets
          .where((b) => b.submittedBy == null || b.submittedBy != currentUserId)
          .toList();
      if (submittedCount > 0) {
        ctaLabel = 'Tinjau Pengajuan ($submittedCount)';
        ctaIcon = PhosphorIconsDuotone.listChecks;
        ctaAction = () => onOpenBendaharaReview(initialTabIndex: 0);
        useAccent = false;
      } else if (actionableBudget.isNotEmpty) {
        ctaLabel = 'Review Anggaran #${actionableBudget.first.versionNumber}';
        ctaIcon = PhosphorIconsDuotone.sealCheck;
        ctaAction = () => onOpenBudgetVersionDetail(actionableBudget.first);
        useAccent = false;
      } else if (approvedCount > 0) {
        ctaLabel = 'Catat Pembayaran ($approvedCount)';
        ctaIcon = PhosphorIconsDuotone.moneyWavy;
        ctaAction = () => onOpenBendaharaReview(initialTabIndex: 1);
      } else {
        ctaLabel = 'Lihat Riwayat Pengeluaran';
        ctaIcon = PhosphorIconsDuotone.receipt;
        ctaAction = () => onOpenExpensesWithFilter('all');
      }
    } else if (organization.isKetua && !hasActive) {
      ctaLabel = 'Kelola Skenario Anggaran';
      ctaIcon = PhosphorIconsDuotone.slidersHorizontal;
      ctaAction = onOpenScenarios;
      useAccent = false;
    } else if (hasActive) {
      ctaLabel = 'Ajukan Pengeluaran';
      ctaIcon = PhosphorIconsDuotone.plusCircle;
      ctaAction = onOpenExpenseCreate;
    } else {
      ctaLabel = 'Lihat Versi Anggaran';
      ctaIcon = PhosphorIconsDuotone.sealCheck;
      ctaAction = onOpenBudgetVersions;
      useAccent = false;
    }

    return useAccent
        ? AppButton.accent(
            label: ctaLabel,
            icon: ctaIcon,
            onPressed: ctaAction,
          )
        : AppButton(
            label: ctaLabel,
            icon: ctaIcon,
            onPressed: ctaAction,
          );
  }
}

class _QuickActionTile extends StatelessWidget {
  final Object icon;
  final String label;
  final bool accent;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    this.accent = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressScaleFeedback(
      child: Material(
        color: accent ? AppColors.growth : AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 74),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: accent ? AppColors.growth : AppColors.border,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PhosphorIcon(
                  icon,
                  size: 22,
                  color: AppColors.forest,
                  duotoneSecondaryColor:
                      accent ? AppColors.forest : AppColors.growth,
                  duotoneSecondaryOpacity: 0.3,
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPulseCard extends StatelessWidget {
  final String label;
  final int count;
  final Object icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _StatusPulseCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PressScaleFeedback(
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AnimatedCountText(
                      count: count,
                      style: AppTheme.moneyStyle.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                      ),
                    ),
                    PhosphorIcon(icon, size: 16, color: accentColor),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
