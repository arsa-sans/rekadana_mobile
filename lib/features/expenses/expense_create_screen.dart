import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/error_sanitizer.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/currency_input_field.dart';
import '../../core/widgets/reka_motion.dart';
import '../../core/widgets/shimmer_skeleton.dart';
import '../organization/models/event_model.dart';
import '../organization/models/organization_model.dart';
import 'expense_service.dart';
import 'models/budget_item_model.dart';

class ExpenseCreateScreen extends StatefulWidget {
  final OrganizationModel organization;
  final EventModel event;
  final List<BudgetItemModel>? initialBudgetItems;
  final ExpenseService? service;

  const ExpenseCreateScreen({
    super.key,
    required this.organization,
    required this.event,
    this.initialBudgetItems,
    this.service,
  });

  @override
  State<ExpenseCreateScreen> createState() => _ExpenseCreateScreenState();
}

class _ExpenseCreateScreenState extends State<ExpenseCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  late final ExpenseService _expenseService;
  final _picker = ImagePicker();

  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  String _requestedAmountNumeric = '';

  List<BudgetItemModel> _budgetItems = [];
  String? _selectedBudgetItemId;
  bool _isLoadingItems = true;

  XFile? _selectedImage;
  String? _createdExpenseId;
  bool _isSubmitting = false;
  double _uploadProgress = 0.0;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _expenseService = widget.service ?? ExpenseService();
    if (widget.initialBudgetItems != null) {
      _budgetItems = widget.initialBudgetItems!;
      _isLoadingItems = false;
    } else {
      _loadBudgetItems();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _loadBudgetItems() async {
    try {
      final items = await _expenseService.getActiveBudgetItems(widget.event.id);
      if (mounted) {
        setState(() {
          _budgetItems = items;
          _isLoadingItems = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingItems = false;
        });
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (picked != null && mounted) {
        final fileLength = await picked.length();
        if (fileLength > kMaxEvidenceBytes) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Ukuran file foto melebihi batas 5 MiB. Pilih foto yang lebih kecil.'),
                backgroundColor: AppColors.statusRejectedText,
              ),
            );
          }
          return;
        }
        setState(() {
          _selectedImage = picked;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat mengakses kamera atau galeri saat ini.'),
            backgroundColor: AppColors.statusRejectedText,
          ),
        );
      }
    }
  }

  void _showImagePickerOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Text(
                  'Lampirkan Bukti Transaksi',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              ListTile(
                leading: PhosphorIcon(
                  PhosphorIconsDuotone.camera,
                  color: AppColors.forest,
                  duotoneSecondaryColor: AppColors.growth,
                  duotoneSecondaryOpacity: 0.25,
                ),
                title: const Text('Ambil Foto Kamera'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: PhosphorIcon(
                  PhosphorIconsDuotone.images,
                  color: AppColors.forest,
                  duotoneSecondaryColor: AppColors.growth,
                  duotoneSecondaryOpacity: 0.25,
                ),
                title: const Text('Pilih dari Galeri'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_requestedAmountNumeric.isEmpty ||
        (double.tryParse(_requestedAmountNumeric) ?? 0) <= 0) {
      setState(() {
        _errorMessage = 'Nominal pengeluaran harus lebih besar dari Rp0.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _uploadProgress = 0.0;
    });

    try {
      // 1. Buat permohonan pengeluaran ke server (hindari duplikasi jika hanya upload bukti yang gagal)
      if (_createdExpenseId == null) {
        final createdRequest = await _expenseService.createExpenseRequest(
          widget.event.id,
          title: _titleController.text.trim(),
          requestedAmount: _requestedAmountNumeric,
          budgetItemId: _selectedBudgetItemId,
          description: _descController.text.trim().isEmpty ? null : _descController.text.trim(),
        );
        _createdExpenseId = createdRequest.id;
      }

      // 2. Unggah file bukti jika dipilih
      if (_selectedImage != null) {
        try {
          await _expenseService.uploadEvidence(
            organizationId: widget.organization.id,
            expenseRequestId: _createdExpenseId!,
            filePath: _selectedImage!.path,
            onProgress: (sent, total) {
              if (total > 0 && mounted) {
                setState(() {
                  _uploadProgress = sent / total;
                });
              }
            },
          );
        } catch (uploadError) {
          if (!mounted) return;
          final safeUploadError = ErrorSanitizer.friendlyMessage(
            uploadError,
            fallback: 'Berkas bukti gagal diunggah.',
          );
          setState(() {
            _errorMessage =
                'Pengajuan pengeluaran sudah tersimpan, tetapi unggah bukti gagal: $safeUploadError '
                'Anda dapat mencoba unggah ulang bukti di bawah tanpa membuat pengajuan ganda.';
            _isSubmitting = false;
          });
          return;
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Permintaan pengeluaran berhasil diajukan ke Bendahara.'),
          backgroundColor: AppColors.statusApprovedText,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = ErrorSanitizer.friendlyMessage(e);
        _isSubmitting = false;
      });
    }
  }

  bool get _isFormDirty =>
      _titleController.text.isNotEmpty ||
      _descController.text.isNotEmpty ||
      _requestedAmountNumeric.isNotEmpty ||
      _selectedImage != null;

  Future<bool> _confirmDiscard() async {
    if (!_isFormDirty) return true;
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundColor: AppColors.surface,
        title: const Text(
          'Batalkan pengisian?',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.forest),
        ),
        content: const Text(
          'Data yang sudah diisi belum disimpan dan akan hilang jika keluar.',
          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Lanjutkan Isi', style: TextStyle(color: AppColors.forest)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.statusRejectedText),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    return shouldLeave ?? false;
  }

  Widget _buildSelectedBudgetItemPreview() {
    BudgetItemModel? item;
    for (final candidate in _budgetItems) {
      if (candidate.id == _selectedBudgetItemId) {
        item = candidate;
        break;
      }
    }
    if (item == null) return const SizedBox.shrink();

    final remainingDouble = double.tryParse(item.remaining ?? '');
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.mintSoft,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            PhosphorIcon(
              PhosphorIconsDuotone.wallet,
              size: 18,
              color: AppColors.forest,
              duotoneSecondaryColor: AppColors.growth,
              duotoneSecondaryOpacity: 0.25,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.category != null && item.category!.isNotEmpty
                        ? '${item.category} · Estimasi ${CurrencyFormatter.format(item.totalEstimatedCost)}'
                        : 'Estimasi pos: ${CurrencyFormatter.format(item.totalEstimatedCost)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.forest,
                    ),
                  ),
                  if (remainingDouble != null)
                    Text(
                      'Sisa pagu pos: ${CurrencyFormatter.format(remainingDouble)}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldLeave = await _confirmDiscard();
        if (shouldLeave && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.cloud,
        appBar: AppBar(
          title: const Text('Pengajuan Kebutuhan Lapangan'),
        ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Konteks Kegiatan
                  StaggeredEntrance(
                    index: 0,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border, width: 1),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.mint,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: PhosphorIcon(
                              PhosphorIconsDuotone.calendarCheck,
                              color: AppColors.forest,
                              duotoneSecondaryColor: AppColors.growth,
                              duotoneSecondaryOpacity: 0.28,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Kegiatan Terpilih',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  widget.event.name,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.forest,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.statusRejectedBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.statusRejectedBorder, width: 1),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.statusRejectedText,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Pilihan Pos Anggaran Resmi
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pos Anggaran (Opsional)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (_isLoadingItems)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 4.0),
                            child: DropdownFieldSkeleton(
                              label: 'Memuat rincian pos anggaran...',
                            ),
                          )
                        else if (_budgetItems.isEmpty)
                          const Text(
                            'Belum ada pos anggaran disetujui untuk kegiatan ini.',
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          )
                        else
                          DropdownButtonFormField<String>(
                            initialValue: _selectedBudgetItemId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              hintText: 'Pilih pos alokasi anggaran',
                            ),
                            items: [
                              const DropdownMenuItem<String>(
                                value: null,
                                child: Text('Tidak merujuk pos tertentu (Non-pos)'),
                              ),
                              ..._budgetItems.map(
                                (item) => DropdownMenuItem<String>(
                                  value: item.id,
                                  child: Text(
                                    '${item.name} (${CurrencyFormatter.format(item.totalEstimatedCost)})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                            onChanged: (val) {
                              setState(() {
                                _selectedBudgetItemId = val;
                              });
                            },
                          ),
                        if (_selectedBudgetItemId != null)
                          _buildSelectedBudgetItemPreview(),
                        const SizedBox(height: 16),

                        AppTextField(
                          controller: _titleController,
                          label: 'Keperluan Pengeluaran',
                          hint: 'Contoh: Pembelian konsumsi panitia gladi resik',
                          validator: (val) {
                            if (val == null || val.trim().length < 3) {
                              return 'Keperluan pengeluaran minimal 3 karakter.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        CurrencyInputField(
                          label: 'Nominal Diajukan (Rupiah)',
                          helperText: 'Masukkan angka nominal sesuai kwitansi atau estimasi.',
                          onChanged: (val) {
                            _requestedAmountNumeric = val;
                          },
                        ),
                        const SizedBox(height: 16),

                        AppTextField(
                          controller: _descController,
                          label: 'Catatan Tambahan (Opsional)',
                          hint: 'Keterangan vendor, rincian barang, atau urgensi lapangan',
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Bagian Lampiran Foto Bukti
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border, width: 1),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Lampiran Foto Bukti / Kwitansi',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.forest,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Dapat berupa nota pembelian, kwitansi toko, atau foto barang di lapangan.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),

                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 240),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: _selectedImage == null
                              ? SizedBox(
                                  key: const ValueKey('empty_receipt_btn'),
                                  width: double.infinity,
                                  child: AppButton.ghost(
                                    label: 'Ambil atau Pilih Foto Bukti',
                                    icon: PhosphorIconsDuotone.cameraPlus,
                                    onPressed: _showImagePickerOptions,
                                  ),
                                )
                              : Column(
                                  key: ValueKey(_selectedImage!.path),
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(6),
                                          child: Image.file(
                                            File(_selectedImage!.path),
                                            height: 180,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: IconButton(
                                            onPressed: () {
                                              setState(() {
                                                _selectedImage = null;
                                              });
                                            },
                                            tooltip: 'Hapus foto',
                                            style: IconButton.styleFrom(
                                              backgroundColor: AppColors.forest,
                                              foregroundColor: AppColors.onPrimary,
                                              minimumSize: const Size(44, 44),
                                            ),
                                            icon: const PhosphorIcon(
                                              PhosphorIconsBold.x,
                                              size: 18,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    TextButton.icon(
                                      onPressed: _showImagePickerOptions,
                                      icon: const PhosphorIcon(
                                        PhosphorIconsRegular.arrowsClockwise,
                                        size: 18,
                                      ),
                                      label: const Text('Ganti Foto'),
                                    ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  if (_isSubmitting && _selectedImage != null) ...[
                    if (_uploadProgress > 0)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: _uploadProgress,
                          minHeight: 4,
                          backgroundColor: AppColors.mint,
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.growth),
                        ),
                      )
                    else
                      const ShimmerBox(height: 4, borderRadius: 2),
                    const SizedBox(height: 8),
                    Text(
                      _uploadProgress > 0
                          ? 'Mengunggah berkas bukti: ${(_uploadProgress * 100).toInt()}%'
                          : 'Mempersiapkan unggahan bukti...',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                  ],

                  AppButton(
                    label: 'Kirim Pengajuan Pengeluaran',
                    isLoading: _isSubmitting,
                    onPressed: _handleSubmit,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }
}
