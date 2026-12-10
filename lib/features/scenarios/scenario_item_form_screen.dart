import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/error_sanitizer.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../core/widgets/reka_motion.dart';
import '../organization/models/event_model.dart';
import '../organization/models/organization_model.dart';
import 'models/scenario_model.dart';
import 'scenario_service.dart';

class ScenarioItemFormScreen extends StatefulWidget {
  final OrganizationModel organization;
  final EventModel event;
  final String scenarioId;
  final String scenarioName;
  final ScenarioItemModel? initialItem;

  const ScenarioItemFormScreen({
    super.key,
    required this.organization,
    required this.event,
    required this.scenarioId,
    required this.scenarioName,
    this.initialItem,
  });

  @override
  State<ScenarioItemFormScreen> createState() => _ScenarioItemFormScreenState();
}

class _ScenarioItemFormScreenState extends State<ScenarioItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _quantityController;
  late final TextEditingController _unitCostController;
  late final TextEditingController _notesController;

  late String _priority;
  late bool _isIncluded;
  bool _isLoading = false;

  final ScenarioService _service = ScenarioService();

  bool get _isEditing => widget.initialItem != null;

  @override
  void initState() {
    super.initState();
    final item = widget.initialItem;
    _nameController = TextEditingController(text: item?.name ?? '');
    _categoryController = TextEditingController(text: item?.category ?? '');
    _quantityController = TextEditingController(
      text: item != null
          ? (item.quantity.truncateToDouble() == item.quantity
              ? item.quantity.toInt().toString()
              : item.quantity.toString())
          : '1',
    );
    _unitCostController = TextEditingController(
      text: item != null ? item.estimatedUnitCost.toStringAsFixed(0) : '',
    );
    _notesController = TextEditingController(text: item?.notes ?? '');
    _priority = item?.priority ?? 'normal';
    _isIncluded = item?.isIncluded ?? true;

    _quantityController.addListener(() => setState(() {}));
    _unitCostController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _quantityController.dispose();
    _unitCostController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  double get _itemTotalPreview {
    final q = double.tryParse(_quantityController.text.trim()) ?? 0;
    final c = double.tryParse(_unitCostController.text.trim().replaceAll('.', '')) ?? 0;
    return q * c;
  }

  Future<void> _saveItem() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final quantity = double.parse(_quantityController.text.trim());
      final estimatedUnitCost = double.parse(
        _unitCostController.text.trim().replaceAll('.', ''),
      );

      if (_isEditing) {
        await _service.updateScenarioItem(
          scenarioId: widget.scenarioId,
          itemId: widget.initialItem!.id,
          name: _nameController.text.trim(),
          category: _categoryController.text.trim(),
          priority: _priority,
          quantity: quantity,
          estimatedUnitCost: estimatedUnitCost,
          isIncluded: _isIncluded,
          notes: _notesController.text.trim(),
        );
      } else {
        await _service.addScenarioItem(
          scenarioId: widget.scenarioId,
          name: _nameController.text.trim(),
          category: _categoryController.text.trim().isNotEmpty
              ? _categoryController.text.trim()
              : null,
          priority: _priority,
          quantity: quantity,
          estimatedUnitCost: estimatedUnitCost,
          isIncluded: _isIncluded,
          notes: _notesController.text.trim().isNotEmpty
              ? _notesController.text.trim()
              : null,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Item kebutuhan berhasil diperbarui.'
                : 'Item kebutuhan berhasil ditambahkan.',
          ),
          backgroundColor: AppColors.statusApprovedText,
        ),
      );

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorSanitizer.friendlyMessage(e)),
          backgroundColor: AppColors.statusRejectedText,
        ),
      );
    }
  }

  Future<void> _deleteItem() async {
    if (!_isEditing) return;
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Hapus Item Kebutuhan',
      message: 'Item "${widget.initialItem!.name}" akan dihapus dari skenario ini.',
      confirmLabel: 'Hapus Item',
      isDestructive: true,
    );
    if (confirmed != true) return;

    setState(() => _isLoading = true);
    try {
      await _service.deleteScenarioItem(
        scenarioId: widget.scenarioId,
        itemId: widget.initialItem!.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Item kebutuhan berhasil dihapus.'),
          backgroundColor: AppColors.statusApprovedText,
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorSanitizer.friendlyMessage(e)),
          backgroundColor: AppColors.statusRejectedText,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cloud,
      appBar: AppBar(
        title: Text(_isEditing ? 'Ubah Item Kebutuhan' : 'Tambah Item Kebutuhan'),
        actions: [
          if (_isEditing)
            IconButton(
              icon: const PhosphorIcon(
                PhosphorIconsDuotone.trash,
                color: AppColors.statusRejectedText,
                size: 21,
              ),
              tooltip: 'Hapus Item',
              onPressed: _isLoading ? null : _deleteItem,
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Banner skenario target
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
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
                          'Skenario: ${widget.scenarioName}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.forest,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Nama Kebutuhan *',
                            hintText: 'Contoh: Spanduk 3x1 m, Konsumsi Siang',
                          ),
                          validator: (v) {
                            if (v == null || v.trim().length < 2) {
                              return 'Nama kebutuhan minimal 2 karakter.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        LayoutBuilder(
                          builder: (context, constraints) {
                            final stackFields = constraints.maxWidth < 340 ||
                                MediaQuery.textScalerOf(context).scale(14) > 18;
                            final categoryField = TextFormField(
                              controller: _categoryController,
                              decoration: const InputDecoration(
                                labelText: 'Kategori (Opsional)',
                                hintText: 'Logistik, Konsumsi',
                              ),
                            );
                            final priorityField = DropdownButtonFormField<String>(
                              initialValue: _priority,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Prioritas',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'required',
                                  child: Text('Wajib (Kritis)'),
                                ),
                                DropdownMenuItem(
                                  value: 'normal',
                                  child: Text('Normal'),
                                ),
                                DropdownMenuItem(
                                  value: 'optional',
                                  child: Text('Opsional'),
                                ),
                              ],
                              onChanged: (val) {
                                if (val != null) setState(() => _priority = val);
                              },
                            );

                            if (stackFields) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  categoryField,
                                  const SizedBox(height: 16),
                                  priorityField,
                                ],
                              );
                            }

                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: categoryField),
                                const SizedBox(width: 12),
                                Expanded(child: priorityField),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        LayoutBuilder(
                          builder: (context, constraints) {
                            final stackNumeric = constraints.maxWidth < 340 ||
                                MediaQuery.textScalerOf(context).scale(14) > 18;
                            final quantityField = TextFormField(
                              controller: _quantityController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: const InputDecoration(
                                labelText: 'Kuantitas *',
                                hintText: '1',
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Wajib diisi';
                                }
                                final q = double.tryParse(v.trim());
                                if (q == null || q <= 0) {
                                  return 'Harus > 0';
                                }
                                return null;
                              },
                            );
                            final unitCostField = TextFormField(
                              controller: _unitCostController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Biaya Satuan (Rp) *',
                                prefixText: 'Rp ',
                                hintText: '50000',
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Wajib diisi';
                                }
                                final c = double.tryParse(v.trim().replaceAll('.', ''));
                                if (c == null || c < 0) {
                                  return 'Tidak valid';
                                }
                                return null;
                              },
                            );

                            if (stackNumeric) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  quantityField,
                                  const SizedBox(height: 16),
                                  unitCostField,
                                ],
                              );
                            }

                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(child: quantityField),
                                const SizedBox(width: 12),
                                Expanded(flex: 2, child: unitCostField),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceRaised,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Text(
                                  'Estimasi Total Item:',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              AnimatedCurrencyText(
                                value: _itemTotalPreview,
                                duration: const Duration(milliseconds: 220),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Sertakan dalam total skenario',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                          ),
                          subtitle: const Text(
                            'Nonaktifkan jika ingin menyimpan item sebagai cadangan simulasi.',
                            style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          value: _isIncluded,
                          activeThumbColor: AppColors.forest,
                          onChanged: (v) => setState(() => _isIncluded = v),
                        ),
                        const SizedBox(height: 8),

                        TextFormField(
                          controller: _notesController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Catatan Spesifikasi (Opsional)',
                            hintText: 'Merk, ukuran, link referensi toko...',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                AppButton(
                  label: _isEditing ? 'Simpan Perubahan Item' : 'Simpan Item Kebutuhan',
                  icon: PhosphorIconsBold.check,
                  isLoading: _isLoading,
                  onPressed: _saveItem,
                ),
                if (_isEditing) ...[
                  const SizedBox(height: 10),
                  AppButton.ghost(
                    label: 'Hapus Item dari Skenario',
                    icon: PhosphorIconsDuotone.trash,
                    foregroundColor: AppColors.statusRejectedText,
                    borderColor: AppColors.statusRejectedBorder,
                    onPressed: _isLoading ? null : _deleteItem,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
