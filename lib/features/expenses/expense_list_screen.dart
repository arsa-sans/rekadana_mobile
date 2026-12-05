import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/reka_motion.dart';
import '../../core/widgets/shimmer_skeleton.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../organization/models/event_model.dart';
import '../organization/models/organization_model.dart';
import 'expense_create_screen.dart';
import 'expense_detail_screen.dart';
import 'expense_service.dart';
import 'models/expense_request_model.dart';

class ExpenseListScreen extends StatefulWidget {
  final OrganizationModel organization;
  final EventModel event;
  final List<ExpenseRequestModel>? initialExpenses;
  final String initialFilter;

  const ExpenseListScreen({
    super.key,
    required this.organization,
    required this.event,
    this.initialExpenses,
    this.initialFilter = 'all',
  });

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {
  final ExpenseService _expenseService = ExpenseService();

  List<ExpenseRequestModel> _allExpenses = [];
  bool _isLoading = true;
  String? _errorMessage;
  late String _selectedFilter; // 'all', 'submitted', 'approved', 'rejected', 'paid'

  @override
  void initState() {
    super.initState();
    _selectedFilter = widget.initialFilter;
    if (widget.initialExpenses != null) {
      _allExpenses = widget.initialExpenses!;
      _isLoading = false;
    } else {
      _fetchExpenses();
    }
  }

  Future<void> _fetchExpenses() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _expenseService.listExpenseRequests(widget.event.id);
      if (!mounted) return;
      setState(() {
        _allExpenses = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  List<ExpenseRequestModel> get _filteredExpenses {
    if (_selectedFilter == 'all') return _allExpenses;
    return _allExpenses.where((e) => e.status.toLowerCase() == _selectedFilter).toList();
  }

  // Hitungan per status dari seluruh data (bukan filter aktif)
  Map<String, int> get _statusCounts {
    final counts = <String, int>{};
    for (final e in _allExpenses) {
      counts[e.status] = (counts[e.status] ?? 0) + 1;
    }
    return counts;
  }

  void _navigateToCreate() async {
    final result = await Navigator.of(context).push(
      SmoothPageRoute(
        builder: (_) => ExpenseCreateScreen(
          organization: widget.organization,
          event: widget.event,
        ),
      ),
    );
    if (result == true) {
      _fetchExpenses();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cloud,
      appBar: AppBar(
        title: const Text('Daftar Pengeluaran'),
        leading: IconButton(
          icon: const PhosphorIcon(PhosphorIconsRegular.arrowLeft, size: 22),
          tooltip: 'Kembali',
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const PhosphorIcon(
              PhosphorIconsDuotone.plusCircle,
              color: AppColors.forest,
              size: 24,
              duotoneSecondaryColor: AppColors.growth,
            ),
            tooltip: 'Ajukan Pengeluaran',
            onPressed: _navigateToCreate,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Filter Baris Horizontal
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip('all', 'Semua'),
                    const SizedBox(width: 8),
                    _buildFilterChip('submitted', 'Diajukan'),
                    const SizedBox(width: 8),
                    _buildFilterChip('approved', 'Disetujui'),
                    const SizedBox(width: 8),
                    _buildFilterChip('rejected', 'Ditolak'),
                    const SizedBox(width: 8),
                    _buildFilterChip('paid', 'Lunas'),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),

            // Ringkasan status (hanya tampil saat data sudah dimuat)
            if (!_isLoading && _errorMessage == null && _allExpenses.isNotEmpty)
              _buildStatusSummary(),

            Expanded(
              child: RefreshIndicator(
                onRefresh: _fetchExpenses,
                color: AppColors.forest,
                child: _buildBody(),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.forest,
        foregroundColor: AppColors.onPrimary,
        icon: const PhosphorIcon(
          PhosphorIconsBold.plus,
          size: 18,
          color: AppColors.onPrimary,
        ),
        label: const Text(
          'Ajukan Kebutuhan',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        onPressed: _navigateToCreate,
      ),
    );
  }

  Widget _buildFilterChip(String filterKey, String label) {
    final isSelected = _selectedFilter == filterKey;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (val) {
        if (val) {
          setState(() {
            _selectedFilter = filterKey;
          });
        }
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
        color: isSelected ? AppColors.growth : AppColors.border,
        width: isSelected ? 1.5 : 1,
      ),
    );
  }

  Widget _buildStatusSummary() {
    final counts = _statusCounts;
    final submittedCount = counts['submitted'] ?? 0;
    final approvedCount = counts['approved'] ?? 0;
    final partiallyPaidCount = counts['partially_paid'] ?? 0;
    final paidCount = counts['paid'] ?? 0;
    final rejectedCount = counts['rejected'] ?? 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(child: _buildSummaryItem('Diajukan', submittedCount, AppColors.statusSubmittedText)),
          const SizedBox(width: 8),
          Expanded(child: _buildSummaryItem('Disetujui', approvedCount, AppColors.statusApprovedText)),
          const SizedBox(width: 8),
          Expanded(child: _buildSummaryItem('Dibayar', paidCount + partiallyPaidCount, AppColors.statusPaidText)),
          const SizedBox(width: 8),
          Expanded(child: _buildSummaryItem('Ditolak', rejectedCount, AppColors.statusRejectedText)),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, int count, Color color) {
    // ClipRRect membulatkan sudut tanpa memicu asersi border non-seragam pada BoxDecoration.
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.cloud,
          border: Border(top: BorderSide(color: color, width: 2)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              count.toString(),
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
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: const [ListCardSkeleton(itemCount: 3)],
      );
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _fetchExpenses,
      );
    }

    final displayList = _filteredExpenses;

    if (displayList.isEmpty) {
      return EmptyStateView(
        icon: PhosphorIconsDuotone.receipt,
        title: 'Belum Ada Pengeluaran',
        description: _selectedFilter == 'all'
            ? 'Belum ada pengajuan kebutuhan lapangan yang dibuat untuk kegiatan ini.'
            : 'Tidak ada pengeluaran dengan status terpilih.',
        actionLabel: 'Ajukan Kebutuhan Pertama',
        onAction: _navigateToCreate,
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 80.0),
      itemCount: displayList.length,
      itemBuilder: (ctx, index) {
        final item = displayList[index];
        return StaggeredEntrance(
          index: index,
          child: _buildExpenseCard(item),
        );
      },
    );
  }

  Widget _buildExpenseCard(ExpenseRequestModel item) {
    return PressScaleFeedback(
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () async {
            final changed = await Navigator.of(context).push<bool>(
              SmoothPageRoute(
                builder: (_) => ExpenseDetailScreen(
                  expense: item,
                  organization: widget.organization,
                ),
              ),
            );
            if (changed == true) {
              _fetchExpenses();
            }
          },
          borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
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
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                item.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
              if (item.requesterName != null || item.reviewerName != null) ...[
                const SizedBox(height: 4),
                Text(
                  [
                    if (item.requesterName != null) 'Pengaju: ${item.requesterName}',
                    if (item.reviewerName != null) 'Pemeriksa: ${item.reviewerName}',
                  ].join(' · '),
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
              if (item.description != null && item.description!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  item.description!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Nominal Pengajuan:',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    CurrencyFormatter.format(item.requestedAmount),
                    style: AppTheme.moneyStyle.copyWith(color: AppColors.forest),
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
