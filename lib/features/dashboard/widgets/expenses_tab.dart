import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/widgets/app_button.dart';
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
  final bool isLoadingMore;
  final bool hasMore;
  final int totalCount;
  final String? errorMessage;
  final ValueChanged<String> onFilterChanged;
  final Future<void> Function() onRefresh;
  final VoidCallback? onLoadMore;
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
    this.isLoadingMore = false,
    this.hasMore = false,
    this.totalCount = 0,
    required this.errorMessage,
    required this.onFilterChanged,
    required this.onRefresh,
    this.onLoadMore,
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
        child: isLoading
            ? const SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                child: ExpensesTabSkeleton(),
              )
            : errorMessage != null
                ? ErrorStateView(
                    message: errorMessage!,
                    onRetry: onRefresh,
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      EmptyStateView(
                        icon: PhosphorIconsDuotone.receipt,
                        title: 'Belum Ada Kegiatan Aktif',
                        description: organization.isKetua
                            ? 'Buat kegiatan terlebih dahulu sebelum mencatat pengajuan pengeluaran dan nota.'
                            : 'Menunggu Ketua Kegiatan membuat kegiatan pertama di organisasi ini.',
                        actionLabel: organization.isKetua
                            ? 'Buat Kegiatan Pertama'
                            : null,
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
    final effectiveTotal = totalCount > expenses.length ? totalCount : expenses.length;

    return Column(
      children: [
        if (isLoading)
          _buildFilterBarShimmer(event)
        else
          _buildFilterBar(
            event: event,
            totalCount: effectiveTotal,
            loadedCount: expenses.length,
            submittedCount: submittedCount,
            approvedCount: approvedCount,
            paidCount: paidCount,
            rejectedCount: rejectedCount,
          ),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (hasMore &&
                  !isLoadingMore &&
                  onLoadMore != null &&
                  notification.metrics.pixels >=
                      notification.metrics.maxScrollExtent - 180) {
                onLoadMore!();
              }
              return false;
            },
            child: RefreshIndicator(
              onRefresh: onRefresh,
              color: AppColors.forest,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  hasActiveBudget ? 88 : 28,
                ),
                children: [
                  if (!isLoading &&
                      organization.isBendahara &&
                      bendaharaQueueCount > 0) ...[
                    _buildBendaharaShortcutCard(submittedCount, approvedCount),
                    const SizedBox(height: 12),
                  ],
                  if (!isLoading && !hasActiveBudget) ...[
                    _buildNoBudgetBanner(),
                    const SizedBox(height: 12),
                  ],
                  if (isLoading)
                    const ListCardSkeleton(
                      itemCount: 3,
                      semanticLabel: 'Memuat daftar pengajuan pengeluaran...',
                    )
                  else if (errorMessage != null && expenses.isEmpty)
                    ErrorStateView(
                      message: errorMessage!,
                      onRetry: onRefresh,
                    )
                  else ...[
                    if (errorMessage != null)
                      InlineErrorBanner(
                        message: errorMessage!,
                        onRetry: onRefresh,
                      ),
                    if (displayList.isEmpty && !hasMore)
                      _buildEmptyExpenseState()
                    else ...[
                      if (displayList.isEmpty && hasMore)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Belum ada pengajuan berstatus ini pada ${expenses.length} data pertama. Muat data berikutnya untuk memeriksa lebih lanjut.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        )
                      else
                        ...displayList.map(_buildExpenseCard),
                      if (isLoadingMore) ...[
                        const SizedBox(height: 4),
                        const ListCardSkeleton(
                          itemCount: 2,
                          semanticLabel: 'Memuat pengajuan pengeluaran lainnya...',
                        ),
                      ] else if (hasMore && onLoadMore != null) ...[
                        const SizedBox(height: 8),
                        Center(
                          child: Text(
                            'Menampilkan ${expenses.length} dari $effectiveTotal pengajuan',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        AppButton.ghost(
                          label: 'Muat Pengajuan Lainnya',
                          icon: PhosphorIconsRegular.arrowDown,
                          size: AppButtonSize.compact,
                          onPressed: onLoadMore,
                        ),
                      ],
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterBarShimmer(EventModel event) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const PhosphorIcon(
                PhosphorIconsDuotone.calendarCheck,
                size: 16,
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
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const ShimmerSection(
            label: 'Memuat filter status pengeluaran...',
            child: Row(
              children: [
                Expanded(child: ShimmerBox(height: 32, borderRadius: 16)),
                SizedBox(width: 8),
                Expanded(child: ShimmerBox(height: 32, borderRadius: 16)),
                SizedBox(width: 8),
                Expanded(child: ShimmerBox(height: 32, borderRadius: 16)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar({
    required EventModel event,
    required int totalCount,
    required int loadedCount,
    required int submittedCount,
    required int approvedCount,
    required int paidCount,
    required int rejectedCount,
  }) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Row(
              children: [
                const PhosphorIcon(
                  PhosphorIconsDuotone.calendarCheck,
                  size: 16,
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
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (events.length > 1)
                  TextButton(
                    onPressed: onPickEvent,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('Ganti'),
                  ),
              ],
            ),
          ),
          if (loadedCount > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 4,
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
            child: Row(
              children: [
                _buildFilterChip('Semua ($totalCount)', 'all'),
                const SizedBox(width: 8),
                _buildFilterChip('Diajukan ($submittedCount)', 'submitted'),
                const SizedBox(width: 8),
                _buildFilterChip('Disetujui ($approvedCount)', 'approved'),
                const SizedBox(width: 8),
                _buildFilterChip('Dibayar ($paidCount)', 'paid'),
                const SizedBox(width: 8),
                _buildFilterChip('Ditolak ($rejectedCount)', 'rejected'),
              ],
            ),
          ),
        ],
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
      materialTapTargetSize: MaterialTapTargetSize.padded,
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
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const PhosphorIcon(
            PhosphorIconsDuotone.listChecks,
            size: 22,
            color: AppColors.growth,
            duotoneSecondaryColor: AppColors.mint,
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
                  subtitleParts.join(' · '),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.mint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: () => onOpenBendaharaReview(initialTabIndex: initialTab),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.growth,
              foregroundColor: AppColors.forest,
              minimumSize: const Size(44, 40),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Review',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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
        borderRadius: BorderRadius.circular(12),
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
            'Pengajuan pengeluaran dapat dibuat setelah simulasi skenario disetujui Bendahara di tab Rencana.',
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
          ? 'Ajukan kebutuhan kegiatan pertama dan lampirkan foto nota agar Bendahara dapat meninjau.'
          : 'Selesaikan persetujuan versi anggaran terlebih dahulu untuk membuka pengajuan kas.',
      actionLabel:
          hasActiveBudget ? 'Ajukan Pengeluaran Pertama' : 'Lihat Rencana Anggaran',
      onAction: hasActiveBudget ? onOpenExpenseCreate : onOpenBudgetPlanning,
    );
  }

  Widget _buildExpenseCard(ExpenseRequestModel item) {
    final metaParts = <String>[
      if (item.requesterName != null && item.requesterName!.isNotEmpty)
        item.requesterName!,
      if (item.createdAt != null) DateFormatter.formatDate(item.createdAt),
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => onOpenExpenseDetail(item),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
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
              if (item.description != null && item.description!.isNotEmpty) ...[
                const SizedBox(height: 4),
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
              const SizedBox(height: 10),
              Row(
                children: [
                  StatusBadge(status: item.status),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      metaParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  const PhosphorIcon(
                    PhosphorIconsRegular.caretRight,
                    size: 16,
                    color: AppColors.textMuted,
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
