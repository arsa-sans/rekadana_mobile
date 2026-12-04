import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_theme.dart';
import '../../core/storage/secure_storage_service.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../core/widgets/rejection_reason_dialog.dart';
import '../../core/widgets/reka_motion.dart';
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

  const BendaharaReviewScreen({
    super.key,
    required this.organization,
    required this.event,
    this.initialRequests,
    this.initialTabIndex = 0,
  });

  @override
  State<BendaharaReviewScreen> createState() => _BendaharaReviewScreenState();
}

class _BendaharaReviewScreenState extends State<BendaharaReviewScreen> {
  final ExpenseService _expenseService = ExpenseService();
  final SecureStorageService _storage = SecureStorageService();

  List<ExpenseRequestModel> _allRequests = [];
  bool _isLoading = true;
  String? _errorMessage;
  String? _currentUserId;
  bool _hasMutated = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialRequests != null) {
      _allRequests = widget.initialRequests!;
      _isLoading = false;
    } else {
      _loadUserAndData();
    }
  }

  Future<void> _loadUserAndData() async {
    final user = await _storage.getUser();
    if (user != null) {
      _currentUserId = user['id'] as String?;
    }
    _fetchRequests();
  }

  Future<void> _fetchRequests() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _expenseService.listExpenseRequests(widget.event.id);
      if (!mounted) return;
      setState(() {
        _allRequests = list;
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

  Future<void> _openDetail(ExpenseRequestModel request) async {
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
      _fetchRequests();
    }
  }

  Future<void> _handleApprove(ExpenseRequestModel request) async {
    if (request.requestedBy != null && request.requestedBy == _currentUserId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Prinsip pemisahan tugas: Anda tidak diizinkan menyetujui pengajuan Anda sendiri.'),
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
      try {
        await _expenseService.approveExpense(request.id);
        _hasMutated = true;
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Pengeluaran "${request.title}" disetujui. Anda bisa langsung mencatat pembayarannya di tab Siap Bayar.'),
            backgroundColor: AppColors.statusApprovedText,
          ),
        );
        _fetchRequests();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.statusRejectedText,
          ),
        );
      }
    }
  }

  Future<void> _handleReject(ExpenseRequestModel request) async {
    final reason = await RejectionReasonDialog.show(
      context,
      title: 'Tolak Permintaan Pengeluaran',
      message: 'Masukkan alasan penolakan untuk "${request.title}" sebagai catatan audit resmi.',
    );

    if (reason != null && reason.trim().isNotEmpty) {
      try {
        await _expenseService.rejectExpense(request.id, reason: reason);
        _hasMutated = true;
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Permintaan "${request.title}" telah ditolak dengan alasan tercatat.'),
            backgroundColor: AppColors.statusRejectedText,
          ),
        );
        _fetchRequests();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.statusRejectedText,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingList = _allRequests.where((r) => r.isPending).toList();
    final readyToPayList = _allRequests
        .where((r) => r.isApproved || r.isPartiallyPaid)
        .toList();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_hasMutated);
      },
      child: DefaultTabController(
        length: 3,
        initialIndex: widget.initialTabIndex.clamp(0, 2),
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
              labelColor: AppColors.forest,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.growth,
              tabs: [
                Tab(
                  text: _isLoading
                      ? 'Menunggu'
                      : 'Menunggu (${pendingList.length})',
                ),
                Tab(
                  text: _isLoading
                      ? 'Siap Bayar'
                      : 'Siap Bayar (${readyToPayList.length})',
                ),
                Tab(
                  text: _isLoading
                      ? 'Riwayat'
                      : 'Riwayat (${_allRequests.length})',
                ),
              ],
            ),
          ),
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: _fetchRequests,
              color: AppColors.forest,
              child: _buildBody(pendingList, readyToPayList),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    List<ExpenseRequestModel> pendingList,
    List<ExpenseRequestModel> readyToPayList,
  ) {
    if (_isLoading) {
      return const SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: ListCardSkeleton(itemCount: 3),
      );
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _fetchRequests,
      );
    }

    return TabBarView(
      children: [
        _buildPendingTab(pendingList),
        _buildPayableTab(readyToPayList),
        _buildAllTab(_allRequests),
      ],
    );
  }

  Widget _buildPendingTab(List<ExpenseRequestModel> pendingList) {
    if (pendingList.isEmpty) {
      return const EmptyStateView(
        icon: PhosphorIconsDuotone.sealCheck,
        title: 'Semua Pengajuan Telah Direview',
        description: 'Tidak ada pengajuan kebutuhan lapangan yang sedang menunggu persetujuan.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: pendingList.length,
      itemBuilder: (ctx, index) => StaggeredEntrance(
        index: index,
        child: _buildReviewCard(pendingList[index]),
      ),
    );
  }

  Widget _buildPayableTab(List<ExpenseRequestModel> payableList) {
    if (payableList.isEmpty) {
      return const EmptyStateView(
        icon: PhosphorIconsDuotone.moneyWavy,
        title: 'Tidak Ada Tagihan Menunggu Pencairan',
        description: 'Pengeluaran yang sudah disetujui dan belum lunas akan muncul di sini.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: payableList.length,
      itemBuilder: (ctx, index) => StaggeredEntrance(
        index: index,
        child: _buildPayableCard(payableList[index]),
      ),
    );
  }

  Widget _buildAllTab(List<ExpenseRequestModel> allList) {
    if (allList.isEmpty) {
      return const EmptyStateView(
        icon: PhosphorIconsDuotone.receipt,
        title: 'Belum Ada Riwayat',
        description: 'Belum ada transaksi pengeluaran yang tercatat untuk kegiatan ini.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: allList.length,
      itemBuilder: (ctx, index) => StaggeredEntrance(
        index: index,
        child: _buildHistoryCard(allList[index]),
      ),
    );
  }

  Widget _buildReviewCard(ExpenseRequestModel request) {
    final isSelfSubmission = request.requestedBy == _currentUserId;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: InkWell(
        onTap: () => _openDetail(request),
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
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.forest),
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
                      onPressed: isSelfSubmission ? null : () => _handleReject(request),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppButton(
                      label: 'Setujui',
                      backgroundColor: AppColors.statusApprovedText,
                      foregroundColor: AppColors.onPrimary,
                      onPressed: isSelfSubmission ? null : () => _handleApprove(request),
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
        onTap: () => _openDetail(request),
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
                    CurrencyFormatter.format(request.approvedAmount ?? request.requestedAmount),
                    style: AppTheme.moneyLargeStyle.copyWith(fontSize: 16, color: AppColors.forest),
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
                onPressed: () => _openDetail(request),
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
        onTap: () => _openDetail(request),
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
