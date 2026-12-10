import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/budget_allocation_chart.dart';
import '../../../core/widgets/budget_hero_card.dart';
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
  final bool isLoadingExpenses;
  final bool expensesHasMore;
  final int totalExpensesCount;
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
    this.isLoadingExpenses = false,
    this.expensesHasMore = false,
    this.totalExpensesCount = 0,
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
        child: isLoadingEventData
            ? const SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16, 10, 16, 28),
                child: DashboardSkeleton(),
              )
            : eventDataError != null
                ? ErrorStateView(
                    message: eventDataError!,
                    onRetry: onRefresh,
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildCompactContextHeader(context),
                      const SizedBox(height: 16),
                      EmptyStateView(
                        icon: PhosphorIconsDuotone.calendarCheck,
                        title: 'Belum Ada Kegiatan Aktif',
                        description: organization.isKetua
                            ? 'Buat kegiatan pertama organisasi agar dapat menyusun anggaran dan mengajukan pengeluaran.'
                            : 'Ketua Kegiatan belum membuat agenda kegiatan untuk organisasi ini.',
                        actionLabel:
                            organization.isKetua ? 'Buat Kegiatan Pertama' : null,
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
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          _buildCompactContextHeader(context, event: event),
          const SizedBox(height: 12),

          if (isLoadingEventData)
            const DashboardSkeleton()
          else if (eventDataError != null && report == null)
            ErrorStateView(
              message: eventDataError!,
              onRetry: onRefresh,
            )
          else ...[
            if (eventDataError != null)
              InlineErrorBanner(
                message: eventDataError!,
                onRetry: onRefresh,
              ),
            ..._buildRoleTaskBanners(),
            BudgetHeroCard(
              hasActiveBudget: hasActive,
              activeBudgetVersionNumber: report?.activeBudgetVersionNumber,
              availableFunds: availableFunds,
              approvedBudget: approvedBudget,
              actualNet: actualNet,
              openCommitments: openCommitments,
              remainingControl: remaining,
              scenariosCount: scenarios.length,
            ),
            const SizedBox(height: 12),
            _buildQuickActionsRow(hasActive),
            const SizedBox(height: 12),
            if (isLoadingExpenses)
              const _StatusSummaryShimmer()
            else
              _buildStatusSummaryStrip(),
            const SizedBox(height: 14),
            _buildPlannedItemsSection(),
            if (isLoadingExpenses) ...[
              const SizedBox(height: 14),
              const ListCardSkeleton(
                itemCount: 1,
                semanticLabel: 'Memuat pengajuan terbaru...',
              ),
            ] else if (expenses.isNotEmpty) ...[
              const SizedBox(height: 14),
              _buildRecentExpensesSection(),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildCompactContextHeader(
    BuildContext context, {
    EventModel? event,
  }) {
    final hasAppBar = Scaffold.maybeOf(context)?.hasAppBar ?? false;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: InkWell(
            onTap: event != null ? onPickEvent : onPickOrganization,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!hasAppBar)
                    Text(
                      organization.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  if (event != null)
                    Row(
                      children: [
                        const PhosphorIcon(
                          PhosphorIconsDuotone.calendarCheck,
                          size: 16,
                          color: AppColors.forest,
                          duotoneSecondaryColor: AppColors.growth,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            event.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
        if (event != null) ...[
          const SizedBox(width: 8),
          ActionChip(
            onPressed: onPickEvent,
            backgroundColor: AppColors.surface,
            side: const BorderSide(color: AppColors.border),
            avatar: const PhosphorIcon(
              PhosphorIconsRegular.caretDown,
              size: 14,
              color: AppColors.forest,
            ),
            label: Text(
              events.length > 1
                  ? '${events.length} Kegiatan'
                  : '${event.participantCount} peserta',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.forest,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ],
    );
  }

  List<Widget> _buildRoleTaskBanners() {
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
            subtitle: 'Ketuk untuk mencatat pembayaran kas.',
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
                  'Versi #${pendingBudgets.first.versionNumber} menunggu persetujuan Bendahara.',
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
                  ? '$readyCount skenario siap diajukan ke Bendahara di Scenario Lab.'
                  : 'Sesuaikan item skenario agar sesuai pagu lalu ajukan ke Bendahara.',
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
                'Ketua Kegiatan sedang menyusun rancangan anggaran untuk persetujuan Bendahara.',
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
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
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
    );
  }

  Widget _buildQuickActionsRow(bool hasActive) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (hasActive) ...[
            _ActionPill(
              icon: PhosphorIconsBold.plus,
              label: 'Ajukan Biaya',
              isPrimary: true,
              onTap: onOpenExpenseCreate,
            ),
            const SizedBox(width: 8),
          ],
          if (organization.isBendahara) ...[
            _ActionPill(
              icon: PhosphorIconsRegular.listChecks,
              label: 'Review Kas',
              onTap: () => onOpenBendaharaReview(initialTabIndex: 0),
            ),
            const SizedBox(width: 8),
          ],
          _ActionPill(
            icon: PhosphorIconsRegular.slidersHorizontal,
            label: 'Scenario Lab',
            onTap: onOpenScenarios,
          ),
          const SizedBox(width: 8),
          _ActionPill(
            icon: PhosphorIconsRegular.sealCheck,
            label: 'Versi RAB',
            onTap: onOpenBudgetVersions,
          ),
        ],
      ),
    );
  }

  Widget _buildStatusSummaryStrip() {
    final submittedCount = expenses.where((e) => e.isPending).length;
    final approvedCount =
        expenses.where((e) => e.isApproved || e.isPartiallyPaid).length;
    final paidCount = expenses.where((e) => e.isPaid).length;

    return Card(
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _SummarySegment(
                    label: 'Menunggu',
                    count: submittedCount,
                    accentColor: AppColors.statusSubmittedText,
                    onTap: () => onOpenExpensesWithFilter('submitted'),
                  ),
                ),
                const VerticalDivider(width: 1, indent: 12, endIndent: 12),
                Expanded(
                  child: _SummarySegment(
                    label: 'Disetujui',
                    count: approvedCount,
                    accentColor: AppColors.statusApprovedText,
                    onTap: () => onOpenExpensesWithFilter('approved'),
                  ),
                ),
                const VerticalDivider(width: 1, indent: 12, endIndent: 12),
                Expanded(
                  child: _SummarySegment(
                    label: 'Lunas',
                    count: paidCount,
                    accentColor: AppColors.statusPaidText,
                    onTap: () => onOpenExpensesWithFilter('paid'),
                  ),
                ),
              ],
            ),
          ),
          if (expensesHasMore && totalExpensesCount > expenses.length) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                'Ringkasan dari ${expenses.length} pengajuan terbaru (total $totalExpensesCount)',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPlannedItemsSection() {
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
                    child: Text(
                      'Simulasi: ${preview.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onOpenScenarios,
                    child: const Text('Buka Lab', style: TextStyle(fontSize: 13)),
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
                  Text(
                    CurrencyFormatter.format(preview.scenarioTotal),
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
            const Text(
              'Pos Anggaran Terencana',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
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
                icon: PhosphorIconsRegular.slidersHorizontal,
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
                const Expanded(
                  child: Text(
                    'Pengajuan Terbaru',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => onOpenExpensesWithFilter('all'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(44, 40),
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  child: const Text(
                    'Lihat Semua',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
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
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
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
                              fontSize: 14,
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
}

class _ActionPill extends StatelessWidget {
  final Object icon;
  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  const _ActionPill({
    required this.icon,
    required this.label,
    this.isPrimary = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isPrimary ? AppColors.growth : AppColors.surface;
    final fg = AppColors.forest;
    final border = isPrimary ? AppColors.growth : AppColors.border;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: border),
      ),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(22),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 42),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                PhosphorIcon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: fg,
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

class _SummarySegment extends StatelessWidget {
  final String label;
  final int count;
  final Color accentColor;
  final VoidCallback onTap;

  const _SummarySegment({
    required this.label,
    required this.count,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              count.toString(),
              style: AppTheme.moneyStyle.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: accentColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusSummaryShimmer extends StatelessWidget {
  const _StatusSummaryShimmer();

  @override
  Widget build(BuildContext context) {
    return const ShimmerSection(
      label: 'Memuat ringkasan status pengajuan...',
      child: Card(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    ShimmerBox(width: 28, height: 20),
                    SizedBox(height: 6),
                    ShimmerBox(width: 58, height: 11),
                  ],
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    ShimmerBox(width: 28, height: 20),
                    SizedBox(height: 6),
                    ShimmerBox(width: 58, height: 11),
                  ],
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    ShimmerBox(width: 28, height: 20),
                    SizedBox(height: 6),
                    ShimmerBox(width: 48, height: 11),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
