import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_theme.dart';
import '../../core/storage/secure_storage_service.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/error_sanitizer.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../core/widgets/reka_motion.dart';
import '../../core/widgets/rejection_reason_dialog.dart';
import '../../core/widgets/shimmer_skeleton.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../expenses/expense_detail_screen.dart';
import '../expenses/expense_service.dart';
import '../expenses/models/expense_request_model.dart';
import '../organization/models/event_model.dart';
import '../organization/models/organization_model.dart';

class BendaharaReviewScreen extends StatefulWidget {
  final OrganizationModel organization;
  final EventModel event;
  final List<ExpenseRequestModel>? initialRequests;
  final int initialTabIndex;
  final ExpenseService? service;

  const BendaharaReviewScreen({
    super.key,
    required this.organization,
    required this.event,
    this.initialRequests,
    this.initialTabIndex = 0,
    this.service,
  });

  @override
  State<BendaharaReviewScreen> createState() => _BendaharaReviewScreenState();
}

class _BendaharaReviewScreenState extends State<BendaharaReviewScreen>
    with SingleTickerProviderStateMixin {
  static const int _pageSize = 10;

  late final ExpenseService _expenseService;
  final SecureStorageService _storage = SecureStorageService();
  late final TabController _tabController;

  final List<List<ExpenseRequestModel>> _tabItems = [[], [], []];
  final List<bool> _tabLoaded = [false, false, false];
  final List<bool> _tabLoading = [false, false, false];
  final List<bool> _tabLoadingMore = [false, false, false];
  final List<String?> _tabErrors = [null, null, null];
  final List<int> _tabPages = [0, 0, 0];
  final List<bool> _tabHasNext = [false, false, false];
  final List<int> _tabTotals = [0, 0, 0];

  int _approvedPage = 0;
  bool _approvedHasNext = false;
  int _partialPage = 0;
  bool _partialHasNext = false;

  String? _currentUserId;
  bool _hasMutated = false;
  String? _mutatingRequestId;
  late int _lastActiveTabIndex;

  @override
  void initState() {
    super.initState();
    _expenseService = widget.service ?? ExpenseService();
    final initialTab = widget.initialTabIndex.clamp(0, 2);
    _lastActiveTabIndex = initialTab;
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: initialTab,
    );
    _tabController.addListener(_onTabChanged);

    if (widget.initialRequests != null) {
      final all = widget.initialRequests!;
      _tabItems[0] = all.where((r) => r.isPending).toList();
      _tabItems[1] =
          all.where((r) => r.isApproved || r.isPartiallyPaid).toList();
      _tabItems[2] = all;
      for (int i = 0; i < 3; i++) {
        _tabLoaded[i] = true;
        _tabTotals[i] = _tabItems[i].length;
      }
    } else {
      _loadUserAndInitialTab(initialTab);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    final idx = _tabController.index;
    if (_lastActiveTabIndex == idx) return;
    _lastActiveTabIndex = idx;
    if (!_tabLoading[idx]) {
      _fetchTab(idx);
    }
  }

  Future<void> _loadUserAndInitialTab(int initialTab) async {
    final user = await _storage.getUser();
    if (user != null) {
      _currentUserId = user['id'] as String?;
    }
    if (mounted) {
      await _fetchTab(initialTab);
    }
  }

  Future<void> _fetchTab(int tabIndex) async {
    if (widget.initialRequests != null) return;
    setState(() {
      _tabLoading[tabIndex] = true;
      _tabLoadingMore[tabIndex] = false;
      _tabErrors[tabIndex] = null;
    });

    try {
      if (tabIndex == 0) {
        final pageResult = await _expenseService.listExpenseRequestsPage(
          widget.event.id,
          page: 1,
          limit: _pageSize,
          status: 'submitted',
        );
        if (!mounted) return;
        setState(() {
          _tabItems[0] = pageResult.items;
          _tabPages[0] = pageResult.page;
          _tabHasNext[0] = pageResult.hasNext;
          _tabTotals[0] = pageResult.total;
          _tabLoaded[0] = true;
          _tabLoading[0] = false;
        });
      } else if (tabIndex == 1) {
        final results = await Future.wait([
          _expenseService.listExpenseRequestsPage(
            widget.event.id,
            page: 1,
            limit: _pageSize,
            status: 'approved',
          ),
          _expenseService.listExpenseRequestsPage(
            widget.event.id,
            page: 1,
            limit: _pageSize,
            status: 'partially_paid',
          ),
        ]);
        if (!mounted) return;
        final approvedRes = results[0];
        final partialRes = results[1];
        final combined = _mergeUnique([], [
          ...partialRes.items,
          ...approvedRes.items,
        ]);
        setState(() {
          _tabItems[1] = combined;
          _approvedPage = approvedRes.page;
          _approvedHasNext = approvedRes.hasNext;
          _partialPage = partialRes.page;
          _partialHasNext = partialRes.hasNext;
          _tabHasNext[1] = _approvedHasNext || _partialHasNext;
          _tabTotals[1] = approvedRes.total + partialRes.total;
          _tabLoaded[1] = true;
          _tabLoading[1] = false;
        });
      } else {
        final pageResult = await _expenseService.listExpenseRequestsPage(
          widget.event.id,
          page: 1,
          limit: _pageSize,
        );
        if (!mounted) return;
        setState(() {
          _tabItems[2] = pageResult.items;
          _tabPages[2] = pageResult.page;
          _tabHasNext[2] = pageResult.hasNext;
          _tabTotals[2] = pageResult.total;
          _tabLoaded[2] = true;
          _tabLoading[2] = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _tabErrors[tabIndex] = ErrorSanitizer.friendlyMessage(e);
        _tabLoading[tabIndex] = false;
      });
    }
  }

  Future<void> _loadMoreTab(int tabIndex) async {
    if (widget.initialRequests != null) return;
    if (_tabLoading[tabIndex] ||
        _tabLoadingMore[tabIndex] ||
        !_tabHasNext[tabIndex]) {
      return;
    }

    setState(() => _tabLoadingMore[tabIndex] = true);
    try {
      if (tabIndex == 0) {
        final pageResult = await _expenseService.listExpenseRequestsPage(
          widget.event.id,
          page: _tabPages[0] + 1,
          limit: _pageSize,
          status: 'submitted',
        );
        if (!mounted) return;
        setState(() {
          _tabItems[0] = _mergeUnique(_tabItems[0], pageResult.items);
          _tabPages[0] = pageResult.page;
          _tabHasNext[0] = pageResult.hasNext;
          _tabTotals[0] = pageResult.total;
          _tabLoadingMore[0] = false;
        });
      } else if (tabIndex == 1) {
        final futures = <Future<PaginatedExpenseRequests>>[];
        if (_approvedHasNext) {
          futures.add(
            _expenseService.listExpenseRequestsPage(
              widget.event.id,
              page: _approvedPage + 1,
              limit: _pageSize,
              status: 'approved',
            ),
          );
        }
        if (_partialHasNext) {
          futures.add(
            _expenseService.listExpenseRequestsPage(
              widget.event.id,
              page: _partialPage + 1,
              limit: _pageSize,
              status: 'partially_paid',
            ),
          );
        }
        final results = await Future.wait(futures);
        if (!mounted) return;

        var merged = List<ExpenseRequestModel>.from(_tabItems[1]);
        int cursor = 0;
        if (_approvedHasNext) {
          final res = results[cursor++];
          _approvedPage = res.page;
          _approvedHasNext = res.hasNext;
          merged = _mergeUnique(merged, res.items);
        }
        if (_partialHasNext) {
          final res = results[cursor];
          _partialPage = res.page;
          _partialHasNext = res.hasNext;
          merged = _mergeUnique(merged, res.items);
        }

        setState(() {
          _tabItems[1] = merged;
          _tabHasNext[1] = _approvedHasNext || _partialHasNext;
          _tabLoadingMore[1] = false;
        });
      } else {
        final pageResult = await _expenseService.listExpenseRequestsPage(
          widget.event.id,
          page: _tabPages[2] + 1,
          limit: _pageSize,
        );
        if (!mounted) return;
        setState(() {
          _tabItems[2] = _mergeUnique(_tabItems[2], pageResult.items);
          _tabPages[2] = pageResult.page;
          _tabHasNext[2] = pageResult.hasNext;
          _tabTotals[2] = pageResult.total;
          _tabLoadingMore[2] = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _tabLoadingMore[tabIndex] = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorSanitizer.friendlyMessage(e)),
          backgroundColor: AppColors.statusRejectedText,
        ),
      );
    }
  }

  List<ExpenseRequestModel> _mergeUnique(
    List<ExpenseRequestModel> base,
    List<ExpenseRequestModel> incoming,
  ) {
    final seen = base.map((e) => e.id).toSet();
    return [
      ...base,
      ...incoming.where((item) => seen.add(item.id)),
    ];
  }

  void _invalidateOtherTabs(int activeTab) {
    for (int i = 0; i < 3; i++) {
      if (i != activeTab) {
        _tabLoaded[i] = false;
      }
    }
  }

  Future<void> _openDetail(ExpenseRequestModel request, int tabIndex) async {
    final changed = await Navigator.of(context).push<bool>(
      SmoothPageRoute(
        builder: (_) => ExpenseDetailScreen(
          expense: request,
          organization: widget.organization,
        ),
      ),
    );
    if (changed == true) {
      _hasMutated = true;
      _invalidateOtherTabs(tabIndex);
    }
    if (mounted) {
      _fetchTab(tabIndex);
    }
  }

  Future<void> _handleApprove(ExpenseRequestModel request) async {
    if (request.requestedBy != null && request.requestedBy == _currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Prinsip pemisahan tugas: Anda tidak diizinkan menyetujui pengajuan Anda sendiri.',
          ),
          backgroundColor: AppColors.statusRejectedText,
        ),
      );
      return;
    }

    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Persetujuan Pengeluaran',
      message:
          'Setujui pengeluaran "${request.title}" sebesar ${CurrencyFormatter.format(request.requestedAmount)}? Dana akan dialokasikan sebagai komitmen resmi.',
      confirmLabel: 'Setujui Pengeluaran',
      confirmColor: AppColors.statusApprovedText,
    );

    if (confirmed == true) {
      setState(() => _mutatingRequestId = request.id);
      try {
        await _expenseService.approveExpense(request.id);
        _hasMutated = true;
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Pengeluaran "${request.title}" disetujui. Anda bisa langsung mencatat pembayarannya di tab Siap Bayar.',
            ),
            backgroundColor: AppColors.statusApprovedText,
          ),
        );
        _invalidateOtherTabs(0);
        await _fetchTab(0);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorSanitizer.friendlyMessage(e)),
            backgroundColor: AppColors.statusRejectedText,
          ),
        );
      } finally {
        if (mounted) setState(() => _mutatingRequestId = null);
      }
    }
  }

  Future<void> _handleReject(ExpenseRequestModel request) async {
    final reason = await RejectionReasonDialog.show(
      context,
      title: 'Tolak Permintaan Pengeluaran',
      message:
          'Masukkan alasan penolakan untuk "${request.title}" sebagai catatan audit resmi.',
    );

    if (reason != null && reason.trim().isNotEmpty) {
      setState(() => _mutatingRequestId = request.id);
      try {
        await _expenseService.rejectExpense(request.id, reason: reason);
        _hasMutated = true;
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Permintaan "${request.title}" telah ditolak dengan alasan tercatat.',
            ),
            backgroundColor: AppColors.statusRejectedText,
          ),
        );
        _invalidateOtherTabs(0);
        await _fetchTab(0);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ErrorSanitizer.friendlyMessage(e)),
            backgroundColor: AppColors.statusRejectedText,
          ),
        );
      } finally {
        if (mounted) setState(() => _mutatingRequestId = null);
      }
    }
  }

  String _tabLabel(String title, int tabIndex) {
    if (!_tabLoaded[tabIndex]) return title;
    return '$title (${_tabTotals[tabIndex]})';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_hasMutated);
      },
      child: Scaffold(
        backgroundColor: AppColors.cloud,
        appBar: AppBar(
          title: const Text('Review & Pencairan Kas'),
          leading: IconButton(
            icon: const PhosphorIcon(PhosphorIconsRegular.arrowLeft),
            tooltip: 'Kembali',
            onPressed: () => Navigator.of(context).pop(_hasMutated),
          ),
          bottom: TabBar(
            controller: _tabController,
            labelColor: AppColors.forest,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.growth,
            tabs: [
              Tab(text: _tabLabel('Menunggu', 0)),
              Tab(text: _tabLabel('Siap Bayar', 1)),
              Tab(text: _tabLabel('Riwayat', 2)),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildTabContent(0),
              _buildTabContent(1),
              _buildTabContent(2),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent(int tabIndex) {
    final isLoading = _tabLoading[tabIndex];
    final isLoadingMore = _tabLoadingMore[tabIndex];
    final errorMessage = _tabErrors[tabIndex];
    final items = _tabItems[tabIndex];
    final hasNext = _tabHasNext[tabIndex];

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (hasNext &&
            !isLoadingMore &&
            notification.metrics.pixels >=
                notification.metrics.maxScrollExtent - 180) {
          _loadMoreTab(tabIndex);
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: () => _fetchTab(tabIndex),
        color: AppColors.forest,
        child: _buildTabBody(
          tabIndex: tabIndex,
          isLoading: isLoading,
          isLoadingMore: isLoadingMore,
          errorMessage: errorMessage,
          items: items,
          hasNext: hasNext,
        ),
      ),
    );
  }

  Widget _buildTabBody({
    required int tabIndex,
    required bool isLoading,
    required bool isLoadingMore,
    required String? errorMessage,
    required List<ExpenseRequestModel> items,
    required bool hasNext,
  }) {
    if (isLoading || !_tabLoaded[tabIndex]) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: const [BendaharaReviewSkeleton(itemCount: 3)],
      );
    }

    if (errorMessage != null) {
      return ErrorStateView(
        message: errorMessage,
        onRetry: () => _fetchTab(tabIndex),
      );
    }

    if (items.isEmpty) {
      return switch (tabIndex) {
        0 => const EmptyStateView(
            icon: PhosphorIconsDuotone.sealCheck,
            title: 'Semua Pengajuan Telah Direview',
            description:
                'Tidak ada pengajuan kebutuhan lapangan yang sedang menunggu persetujuan.',
          ),
        1 => const EmptyStateView(
            icon: PhosphorIconsDuotone.moneyWavy,
            title: 'Tidak Ada Tagihan Menunggu Pencairan',
            description:
                'Pengeluaran yang sudah disetujui dan belum lunas akan muncul di sini.',
          ),
        _ => const EmptyStateView(
            icon: PhosphorIconsDuotone.receipt,
            title: 'Belum Ada Riwayat',
            description:
                'Belum ada transaksi pengeluaran yang tercatat untuk kegiatan ini.',
          ),
      };
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      itemCount: items.length + (hasNext || isLoadingMore ? 1 : 0),
      itemBuilder: (ctx, index) {
        if (index >= items.length) {
          if (isLoadingMore) {
            return const ListCardSkeleton(
              itemCount: 2,
              semanticLabel: 'Memuat data tambahan...',
            );
          }
          return Column(
            children: [
              Text(
                'Menampilkan ${items.length} dari ${_tabTotals[tabIndex]} data',
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 8),
              AppButton.ghost(
                label: 'Muat Data Lainnya',
                icon: PhosphorIconsRegular.arrowDown,
                size: AppButtonSize.compact,
                onPressed: () => _loadMoreTab(tabIndex),
              ),
            ],
          );
        }

        final request = items[index];
        return StaggeredEntrance(
          index: index,
          child: switch (tabIndex) {
            0 => _buildReviewCard(request),
            1 => _buildPayableCard(request),
            _ => _buildHistoryCard(request),
          },
        );
      },
    );
  }

  Widget _buildReviewCard(ExpenseRequestModel request) {
    final isSelfSubmission = request.requestedBy == _currentUserId;
    final isMutating = _mutatingRequestId == request.id;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _openDetail(request, 0),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const StatusBadge(status: 'submitted'),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      DateFormatter.formatDateTime(request.createdAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Text(
                request.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
              if (request.requesterName != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Diajukan oleh ${request.requesterName}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              if (request.description != null && request.description!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  request.description!,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.mint,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border, width: 1),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Nominal Diajukan:',
                        style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      CurrencyFormatter.format(request.requestedAmount),
                      style: AppTheme.moneyLargeStyle.copyWith(color: AppColors.forest),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),
              Row(
                children: [
                  PhosphorIcon(
                    PhosphorIconsDuotone.receipt,
                    size: 16,
                    color: AppColors.forest,
                    duotoneSecondaryColor: AppColors.growth,
                    duotoneSecondaryOpacity: 0.25,
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Ketuk kartu untuk memeriksa lampiran nota dan rincian',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                  const PhosphorIcon(
                    PhosphorIconsRegular.caretRight,
                    size: 18,
                    color: AppColors.forest,
                  ),
                ],
              ),

              if (isSelfSubmission) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.statusRejectedBg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.statusRejectedBorder, width: 1),
                  ),
                  child: const Row(
                    children: [
                      PhosphorIcon(
                        PhosphorIconsDuotone.lock,
                        size: 16,
                        color: AppColors.statusRejectedText,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Anda adalah pemohon pengeluaran ini. Self-approval tidak diizinkan.',
                          style: TextStyle(fontSize: 12, color: AppColors.statusRejectedText),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: AppButton.ghost(
                      label: 'Tolak',
                      foregroundColor: AppColors.statusRejectedText,
                      borderColor: AppColors.statusRejectedText,
                      isLoading: isMutating,
                      onPressed: (isSelfSubmission || isMutating)
                          ? null
                          : () => _handleReject(request),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: 'Setujui',
                      backgroundColor: AppColors.statusApprovedText,
                      foregroundColor: AppColors.onPrimary,
                      isLoading: isMutating,
                      onPressed: (isSelfSubmission || isMutating)
                          ? null
                          : () => _handleApprove(request),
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

  Widget _buildPayableCard(ExpenseRequestModel request) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _openDetail(request, 1),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  StatusBadge(status: request.status),
                  Text(
                    CurrencyFormatter.format(
                      request.approvedAmount ?? request.requestedAmount,
                    ),
                    style: AppTheme.moneyLargeStyle.copyWith(
                      fontSize: 16,
                      color: AppColors.forest,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                request.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
              if (request.requesterName != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Pengaju: ${request.requesterName}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: 14),
              AppButton.accent(
                label: 'Catat Pembayaran',
                icon: PhosphorIconsDuotone.moneyWavy,
                size: AppButtonSize.compact,
                fullWidth: true,
                onPressed: () => _openDetail(request, 1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHistoryCard(ExpenseRequestModel request) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _openDetail(request, 2),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  StatusBadge(status: request.status),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      DateFormatter.formatDateTime(request.createdAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                request.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.forest,
                ),
              ),
              if (request.requesterName != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Pengaju: ${request.requesterName}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Nominal:',
                      style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    CurrencyFormatter.format(request.requestedAmount),
                    style: AppTheme.moneyStyle.copyWith(color: AppColors.forest),
                  ),
                ],
              ),
              if (request.rejectionReason != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.statusRejectedBg,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.statusRejectedBorder),
                  ),
                  child: Text(
                    'Alasan penolakan: ${request.rejectionReason}',
                    style: const TextStyle(fontSize: 12, color: AppColors.statusRejectedText),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
