import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/reka_motion.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../expenses/models/expense_request_model.dart';
import '../../organization/models/event_model.dart';
import '../../organization/models/organization_model.dart';

class ExpensesTab extends StatelessWidget {
  final OrganizationModel organization;
  final List<EventModel> events;
  final EventModel? activeEvent;
  final List<ExpenseRequestModel> expenses;
  final bool hasActiveBudget;
  final String selectedFilter;
  final bool isLoading;
  final String? errorMessage;
  final ValueChanged<String> onFilterChanged;
  final Future<void> Function() onRefresh;
  final VoidCallback onPickEvent;
  final VoidCallback onCreateEvent;
  final VoidCallback onOpenExpenseCreate;
  final void Function(ExpenseRequestModel expense) onOpenExpenseDetail;
  final void Function({int initialTabIndex}) onOpenBendaharaReview;
  final VoidCallback onOpenBudgetPlanning;

  const ExpensesTab({
    super.key,
    required this.organization,
    required this.events,
    required this.activeEvent,
    required this.expenses,
    required this.hasActiveBudget,
    required this.selectedFilter,
    required this.isLoading,
    required this.errorMessage,
    required this.onFilterChanged,
    required this.onRefresh,
    required this.onPickEvent,
    required this.onCreateEvent,
    required this.onOpenExpenseCreate,
    required this.onOpenExpenseDetail,
    required this.onOpenBendaharaReview,
    required this.onOpenBudgetPlanning,
  });

  List<ExpenseRequestModel> get _filteredExpenses {
    if (selectedFilter == 'all') return expenses;
    if (selectedFilter == 'paid') {
      return expenses.where((e) => e.isPaid || e.isPartiallyPaid).toList();
    }
    return expenses.where((e) => e.status == selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        color: AppColors.forest,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            EmptyStateView(
              icon: PhosphorIconsDuotone.receipt,
              title: 'Belum Ada Kegiatan Aktif',
              description: organization.isKetua
                  ? 'Buat kegiatan terlebih dahulu sebelum mencatat pengajuan pengeluaran dan nota.'
                  : 'Menunggu Ketua Kegiatan membuat kegiatan pertama di organisasi ini.',
              actionLabel: organization.isKetua ? 'Buat Kegiatan Pertama' : null,
              onAction: organization.isKetua ? onCreateEvent : null,
            ),
          ],
        ),
      );
    }

    final event = activeEvent ?? events.first;
    final submittedCount = expenses.where((e) => e.isPending).length;
    final approvedCount = expenses.where((e) => e.isApproved).length;
    final paidCount =
        expenses.where((e) => e.isPaid || e.isPartiallyPaid).length;
    final rejectedCount = expenses.where((e) => e.isRejected).length;
    final bendaharaQueueCount = submittedCount + approvedCount;
    final displayList = _filteredExpenses;

    return Column(
      children: [
        _buildHeaderSection(
          context: context,
          event: event,
          submittedCount: submittedCount,
          approvedCount: approvedCount,
          paidCount: paidCount,
          rejectedCount: rejectedCount,
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: onRefresh,
            color: AppColors.forest,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                if (organization.isBendahara && bendaharaQueueCount > 0) ...[
                  StaggeredEntrance(
                    index: 0,
                    child: _buildBendaharaShortcutCard(
                      submittedCount,
                      approvedCount,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (!hasActiveBudget) ...[
                  _buildNoBudgetBanner(),
                  const SizedBox(height: 12),
                ] else ...[
                  AppButton.accent(
                    label: 'Ajukan Pengeluaran Baru',
                    icon: PhosphorIconsDuotone.plusCircle,
                    fullWidth: true,
                    onPressed: onOpenExpenseCreate,
                  ),
                  const SizedBox(height: 14),
                ],
                if (isLoading && expenses.isEmpty)
                  const ListCardSkeleton(itemCount: 3)
                else if (errorMessage != null && expenses.isEmpty)
                  ErrorStateView(
                    message: errorMessage!,
                    onRetry: onRefresh,
                  )
                else if (displayList.isEmpty)
                  _buildEmptyExpenseState()
                else
                  ...List.generate(displayList.length, (i) {
                    return StaggeredEntrance(
                      index: i,
                      child: _buildExpenseCard(displayList[i]),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeaderSection({
    required BuildContext context,
    required EventModel event,
    required int submittedCount,
    required int approvedCount,
    required int paidCount,
    required int rejectedCount,
  }) {
    final totalCount = submittedCount + approvedCount + paidCount + rejectedCount;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                const PhosphorIcon(
                  PhosphorIconsDuotone.calendarCheck,
                  size: 17,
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
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                ),
                if (events.length > 1)
                  InkWell(
                    onTap: onPickEvent,
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 36),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.mint,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Ganti Kegiatan',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.forest,
                            ),
                          ),
                          SizedBox(width: 3),
                          PhosphorIcon(
                            PhosphorIconsBold.caretDown,
                            size: 13,
                            color: AppColors.forest,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          if (totalCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 5,
                  child: Row(
                    children: [
                      if (submittedCount > 0)
                        Expanded(
                          flex: submittedCount,
                          child: Container(color: AppColors.statusSubmittedText),
                        ),
                      if (approvedCount > 0)
                        Expanded(
                          flex: approvedCount,
                          child: Container(color: AppColors.statusApprovedText),
                        ),
                      if (paidCount > 0)
                        Expanded(
                          flex: paidCount,
                          child: Container(color: AppColors.statusPaidText),
                        ),
                      if (rejectedCount > 0)
                        Expanded(
                          flex: rejectedCount,
                          child: Container(color: AppColors.statusRejectedText),
                        ),
                    ],
                  ),
                ),
              ),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: _buildSummaryTile(
                    label: 'Diajukan',
                    count: submittedCount,
                    color: AppColors.statusSubmittedText,
                    filterKey: 'submitted',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildSummaryTile(
                    label: 'Disetujui',
                    count: approvedCount,
                    color: AppColors.statusApprovedText,
                    filterKey: 'approved',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildSummaryTile(
                    label: 'Dibayar',
                    count: paidCount,
                    color: AppColors.statusPaidText,
                    filterKey: 'paid',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildSummaryTile(
                    label: 'Ditolak',
                    count: rejectedCount,
                    color: AppColors.statusRejectedText,
                    filterKey: 'rejected',
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                _buildFilterChip('Semua', 'all'),
                const SizedBox(width: 8),
                _buildFilterChip('Diajukan', 'submitted'),
                const SizedBox(width: 8),
                _buildFilterChip('Disetujui', 'approved'),
                const SizedBox(width: 8),
                _buildFilterChip('Dibayar', 'paid'),
                const SizedBox(width: 8),
                _buildFilterChip('Ditolak', 'rejected'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryTile({
    required String label,
    required int count,
    required Color color,
    required String filterKey,
  }) {
    final isSelected = selectedFilter == filterKey;
    return PressScaleFeedback(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onFilterChanged(isSelected ? 'all' : filterKey);
          },
          borderRadius: BorderRadius.circular(8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.mint : AppColors.cloud,
                border: Border(
                  top: BorderSide(color: color, width: isSelected ? 3 : 2),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedCountText(
                    count: count,
                    style: AppTheme.moneyStyle.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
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
      ),
    );
  }

  Widget _buildFilterChip(String label, String filterKey) {
    final isSelected = selectedFilter == filterKey;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        HapticFeedback.selectionClick();
        onFilterChanged(filterKey);
      },
      selectedColor: AppColors.mint,
      backgroundColor: AppColors.surfaceRaised,
      checkmarkColor: AppColors.forest,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
        color: isSelected ? AppColors.forest : AppColors.textSecondary,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.forest : AppColors.border,
        width: isSelected ? 1.5 : 1,
      ),
    );
  }

  Widget _buildBendaharaShortcutCard(int submittedCount, int approvedCount) {
    final subtitleParts = <String>[
      if (submittedCount > 0) '$submittedCount menunggu persetujuan',
      if (approvedCount > 0) '$approvedCount siap dicatat bayar',
    ];
    final initialTab = submittedCount > 0 ? 0 : 1;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const PhosphorIcon(
              PhosphorIconsDuotone.listChecks,
              size: 20,
              color: AppColors.growth,
              duotoneSecondaryColor: AppColors.mint,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Antrean Review Bendahara',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleParts.join(' dan '),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.mint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: () => onOpenBendaharaReview(initialTabIndex: initialTab),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.growth,
              foregroundColor: AppColors.forest,
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            child: const Text(
              'Buka Review',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoBudgetBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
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
                PhosphorIconsDuotone.info,
                size: 18,
                color: AppColors.statusPartialText,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Anggaran Resmi Belum Disetujui',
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
            'Pengajuan pengeluaran baru dapat dibuat setelah simulasi skenario dikirim dan disetujui Bendahara di tab Rencana.',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textPrimary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton.ghost(
              label: 'Buka Rencana Anggaran',
              size: AppButtonSize.compact,
              fullWidth: false,
              onPressed: onOpenBudgetPlanning,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyExpenseState() {
    if (selectedFilter != 'all') {
      return EmptyStateView(
        icon: PhosphorIconsDuotone.funnelX,
        title: 'Tidak Ada Data di Filter Ini',
        description:
            'Tidak ditemukan pengajuan pengeluaran dengan status yang dipilih.',
        actionLabel: 'Tampilkan Semua',
        onAction: () => onFilterChanged('all'),
      );
    }

    return EmptyStateView(
      icon: PhosphorIconsDuotone.receipt,
      title: 'Belum Ada Pengeluaran',
      description: hasActiveBudget
          ? 'Ajukan kebutuhan lapangan pertama dan lampirkan foto nota agar Bendahara dapat meninjau.'
          : 'Selesaikan persetujuan versi anggaran terlebih dahulu untuk membuka pengajuan pengeluaran.',
      actionLabel: hasActiveBudget
          ? 'Ajukan Pengeluaran Pertama'
          : 'Lihat Rencana Anggaran',
      onAction: hasActiveBudget ? onOpenExpenseCreate : onOpenBudgetPlanning,
    );
  }

  Widget _buildExpenseCard(ExpenseRequestModel item) {
    final metaParts = <String>[
      if (item.requesterName != null && item.requesterName!.isNotEmpty)
        'Pengaju: ${item.requesterName}',
      if (item.reviewerName != null && item.reviewerName!.isNotEmpty)
        'Pemeriksa: ${item.reviewerName}',
    ];

    return PressScaleFeedback(
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () => onOpenExpenseDetail(item),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    StatusBadge(status: item.status),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        DateFormatter.formatDate(item.createdAt),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  item.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
                if (metaParts.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    metaParts.join('  |  '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
                if (item.description != null && item.description!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    item.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cloud,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Nominal Pengajuan',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        CurrencyFormatter.format(item.requestedAmount),
                        style: AppTheme.moneyStyle.copyWith(
                          color: AppColors.forest,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const PhosphorIcon(
                        PhosphorIconsRegular.caretRight,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                    ],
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
