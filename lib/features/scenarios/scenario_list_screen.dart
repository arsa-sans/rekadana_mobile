import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/error_sanitizer.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/confirmation_dialog.dart';
import '../../core/widgets/reka_motion.dart';
import '../../core/widgets/scenario_comparison_chart.dart';
import '../../core/widgets/shimmer_skeleton.dart';
import '../../core/widgets/state_views.dart';
import '../../core/widgets/status_badge.dart';
import '../organization/budget_version_list_screen.dart';
import '../organization/models/event_model.dart';
import '../organization/models/organization_model.dart';
import 'models/scenario_model.dart';
import 'scenario_create_screen.dart';
import 'scenario_item_form_screen.dart';
import 'scenario_service.dart';

class ScenarioListScreen extends StatefulWidget {
  final OrganizationModel organization;
  final EventModel event;
  final List<ScenarioModel>? initialScenarios;

  const ScenarioListScreen({
    super.key,
    required this.organization,
    required this.event,
    this.initialScenarios,
  });

  @override
  State<ScenarioListScreen> createState() => _ScenarioListScreenState();
}

class _ScenarioListScreenState extends State<ScenarioListScreen> {
  final ScenarioService _service = ScenarioService();

  List<ScenarioModel>? _scenarios;
  bool _isLoading = true;
  String? _errorMessage;
  String? _mutatingItemId;
  String? _submittingScenarioId;

  @override
  void initState() {
    super.initState();
    if (widget.initialScenarios != null) {
      _scenarios = widget.initialScenarios;
      _isLoading = false;
    } else {
      _fetchScenarios();
    }
  }

  Future<void> _fetchScenarios() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final list = await _service.getScenarios(widget.event.id);
      if (!mounted) return;
      setState(() {
        _scenarios = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = ErrorSanitizer.friendlyMessage(e);
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmSubmit(ScenarioModel scenario) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Ajukan Skenario ke Bendahara?',
      message:
          'Skenario "${scenario.name}" senilai ${CurrencyFormatter.format(scenario.scenarioTotal)} akan dibekukan menjadi versi rancangan anggaran untuk direview Bendahara.',
      confirmLabel: 'Ya, Ajukan',
      confirmColor: AppColors.forest,
    );

    if (confirmed != true) return;

    setState(() => _submittingScenarioId = scenario.id);
    try {
      await _service.submitScenario(scenario.id);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Skenario berhasil diajukan ke Bendahara.'),
          backgroundColor: AppColors.statusApprovedText,
        ),
      );
      _fetchScenarios();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorSanitizer.friendlyMessage(e)),
          backgroundColor: AppColors.statusRejectedText,
        ),
      );
    } finally {
      if (mounted) setState(() => _submittingScenarioId = null);
    }
  }

  Future<void> _toggleItemIncluded(ScenarioModel sc, ScenarioItemModel item) async {
    if (sc.isSubmitted) return;
    setState(() => _mutatingItemId = item.id);
    try {
      await _service.updateScenarioItem(
        scenarioId: sc.id,
        itemId: item.id,
        isIncluded: !item.isIncluded,
      );
      if (!mounted) return;
      await _fetchScenarios();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ErrorSanitizer.friendlyMessage(e)),
          backgroundColor: AppColors.statusRejectedText,
        ),
      );
    } finally {
      if (mounted) setState(() => _mutatingItemId = null);
    }
  }

  Future<void> _openItemForm(ScenarioModel sc, {ScenarioItemModel? item}) async {
    await Navigator.of(context).push<bool>(
      SmoothPageRoute(
        builder: (_) => ScenarioItemFormScreen(
          organization: widget.organization,
          event: widget.event,
          scenarioId: sc.id,
          scenarioName: sc.name,
          initialItem: item,
        ),
      ),
    );
    if (mounted) _fetchScenarios();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cloud,
      appBar: AppBar(
        title: const Text('Scenario Lab'),
        leading: IconButton(
          icon: const PhosphorIcon(PhosphorIconsRegular.arrowLeft, size: 22),
          tooltip: 'Kembali',
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_scenarios != null && _scenarios!.length < 3)
            IconButton(
              icon: const PhosphorIcon(
                PhosphorIconsDuotone.plusCircle,
                color: AppColors.forest,
                size: 24,
                duotoneSecondaryColor: AppColors.growth,
              ),
              tooltip: 'Buat Skenario Baru',
              onPressed: () async {
                await Navigator.of(context).push<bool>(
                  SmoothPageRoute(
                    builder: (_) => ScenarioCreateScreen(
                      organization: widget.organization,
                      event: widget.event,
                    ),
                  ),
                );
                if (mounted) _fetchScenarios();
              },
            ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchScenarios,
          color: AppColors.forest,
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: const [ScenarioListSkeleton(itemCount: 2)],
      );
    }

    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        onRetry: _fetchScenarios,
      );
    }

    if (_scenarios == null || _scenarios!.isEmpty) {
      return EmptyStateView(
        icon: PhosphorIconsDuotone.slidersHorizontal,
        title: 'Belum Ada Skenario',
        description:
            'Buat hingga 3 skenario anggaran untuk membandingkan opsi biaya sebelum diajukan ke Bendahara.',
        actionLabel: 'Buat Skenario Pertama',
        onAction: () async {
          await Navigator.of(context).push<bool>(
            SmoothPageRoute(
              builder: (_) => ScenarioCreateScreen(
                organization: widget.organization,
                event: widget.event,
              ),
            ),
          );
          if (mounted) _fetchScenarios();
        },
      );
    }

    final availableFunds = double.tryParse(widget.event.availableFunds) ?? 0;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16.0),
      children: [
        // Peringatan Resmi
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.statusPartialBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.statusPartialBorder),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PhosphorIcon(
                PhosphorIconsDuotone.info,
                size: 20,
                color: AppColors.statusPartialText,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Skenario belum menjadi anggaran resmi sebelum diajukan dan disetujui Bendahara. Ketuk item untuk mengubah nominal atau mengecualikan item jika defisit.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.statusPartialText,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Info Pagu Dana Kegiatan
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.mint,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: _buildResponsiveKeyValueRow(
            label: 'Pagu Dana Tersedia:',
            value: CurrencyFormatter.format(widget.event.availableFunds),
            valueStyle: AppTheme.moneyStyle.copyWith(
              fontSize: 14,
              color: AppColors.forest,
            ),
          ),
        ),

        // Grafik & perbandingan cepat jika ada 2+ skenario
        if (_scenarios!.length >= 2) ...[
          const SizedBox(height: 16),
          StaggeredEntrance(
            index: 0,
            child: ScenarioComparisonChart(
              scenarios: _scenarios!,
              availableFunds: availableFunds,
            ),
          ),
          const SizedBox(height: 14),
          _buildComparisonSection(_scenarios!),
        ],

        const SizedBox(height: 16),
        ...List.generate(_scenarios!.length, (i) {
          return StaggeredEntrance(
            index: i + 1,
            child: _buildScenarioCard(_scenarios![i]),
          );
        }),
      ],
    );
  }

  Widget _buildComparisonSection(List<ScenarioModel> scenarios) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Perbandingan Cepat Skenario',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.forest,
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: scenarios.map((sc) {
              return Container(
                width: 210,
                margin: const EdgeInsets.only(right: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: sc.isDeficit ? AppColors.statusRejectedBorder : AppColors.border,
                    width: sc.isDeficit ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sc.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.forest,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      CurrencyFormatter.format(sc.scenarioTotal),
                      style: AppTheme.moneyStyle.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: sc.isDeficit ? AppColors.statusRejectedText : AppColors.forest,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sc.isDeficit
                          ? 'Defisit ${CurrencyFormatter.format(sc.fundGap.abs())}'
                          : 'Sisa +${CurrencyFormatter.format(sc.fundGap)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: sc.isDeficit
                            ? AppColors.statusRejectedText
                            : AppColors.statusApprovedText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sc.costPerParticipant != null
                          ? '${CurrencyFormatter.format(sc.costPerParticipant!)} / peserta'
                          : '${sc.participantCount} peserta',
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildScenarioCard(ScenarioModel sc) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Kartu
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sc.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forest,
                        ),
                      ),
                      if (sc.description != null && sc.description!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          sc.description!,
                          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (sc.isSubmitted)
                  const StatusBadge(status: 'submitted')
                else if (sc.isDeficit)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.statusRejectedBg,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.statusRejectedBorder),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PhosphorIcon(
                          PhosphorIconsBold.trendDown,
                          size: 14,
                          color: AppColors.statusRejectedText,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Defisit',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.statusRejectedText,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Metrik Skenario
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  _buildResponsiveKeyValueRow(
                    label: 'Total Estimasi:',
                    value: CurrencyFormatter.format(sc.scenarioTotal),
                    valueStyle: AppTheme.moneyStyle.copyWith(
                      fontSize: 14,
                      color: sc.isDeficit ? AppColors.statusRejectedText : AppColors.forest,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildResponsiveKeyValueRow(
                    label: 'Selisih Pagu:',
                    value: '${sc.fundGap >= 0 ? "+" : ""}${CurrencyFormatter.format(sc.fundGap)}',
                    valueStyle: AppTheme.moneyStyle.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: sc.fundGap < 0
                          ? AppColors.statusRejectedText
                          : AppColors.statusApprovedText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildResponsiveKeyValueRow(
                    label: 'Biaya / Peserta (${sc.participantCount} org):',
                    value: sc.costPerParticipant != null
                        ? CurrencyFormatter.format(sc.costPerParticipant!)
                        : '-',
                    valueStyle: AppTheme.moneyStyle.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.forest,
                    ),
                  ),
                  if (sc.unfundedItemsCount > 0) ...[
                    const SizedBox(height: 8),
                    _buildResponsiveKeyValueRow(
                      label: 'Kebutuhan Wajib Belum Terdanai:',
                      labelStyle: const TextStyle(fontSize: 12, color: AppColors.statusPartialText),
                      value: '${sc.unfundedItemsCount} item',
                      valueStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.statusPartialText,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Daftar item lengkap dengan toggle include & edit
            if (sc.items.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Daftar Kebutuhan (${sc.items.length} item)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                  if (!sc.isSubmitted)
                    const Text(
                      'Ketuk item untuk ubah',
                      style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ...sc.items.map((it) => _buildScenarioItemRow(sc, it)),
              const SizedBox(height: 12),
            ],

            // Tombol Aksi
            if (sc.isSubmitted)
              AppButton.ghost(
                label: 'Lihat Status di Versi Anggaran',
                icon: PhosphorIconsDuotone.clockCounterClockwise,
                size: AppButtonSize.compact,
                fullWidth: true,
                onPressed: () async {
                  await Navigator.of(context).push(
                    SmoothPageRoute(
                      builder: (_) => BudgetVersionListScreen(
                        organization: widget.organization,
                        event: widget.event,
                      ),
                    ),
                  );
                  if (mounted) _fetchScenarios();
                },
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final highScale = MediaQuery.textScalerOf(context).scale(14) > 18;
                  final stackButtons = constraints.maxWidth < 260 || highScale;
                  final addBtn = AppButton.ghost(
                    label: 'Tambah Item',
                    icon: PhosphorIconsBold.plus,
                    size: AppButtonSize.compact,
                    fullWidth: stackButtons,
                    onPressed: () => _openItemForm(sc),
                  );
                  final submitBtn = AppButton(
                    label: 'Ajukan ke Bendahara',
                    icon: PhosphorIconsDuotone.paperPlaneTilt,
                    size: AppButtonSize.compact,
                    backgroundColor: AppColors.forest,
                    fullWidth: stackButtons,
                    isLoading: _submittingScenarioId == sc.id,
                    onPressed: sc.isDeficit
                        ? () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Skenario masih defisit. Nonaktifkan atau kurangi nominal item terlebih dahulu.',
                                ),
                                backgroundColor: AppColors.statusRejectedText,
                              ),
                            );
                          }
                        : () => _confirmSubmit(sc),
                  );

                  if (stackButtons) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        addBtn,
                        const SizedBox(height: 8),
                        submitBtn,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      Expanded(child: addBtn),
                      const SizedBox(width: 8),
                      Expanded(child: submitBtn),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildScenarioItemRow(ScenarioModel sc, ScenarioItemModel it) {
    final qtyText = it.quantity.toStringAsFixed(
      it.quantity.truncateToDouble() == it.quantity ? 0 : 1,
    );
    final isBusy = _mutatingItemId == it.id;

    return InkWell(
      onTap: sc.isSubmitted ? null : () => _openItemForm(sc, item: it),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: it.isIncluded ? AppColors.surface : AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            if (!sc.isSubmitted)
              SizedBox(
                width: 36,
                height: 36,
                child: isBusy
                    ? const Padding(
                        padding: EdgeInsets.all(7.0),
                        child: ShimmerBox(
                          width: 22,
                          height: 22,
                          borderRadius: 4,
                        ),
                      )
                    : Checkbox(
                        value: it.isIncluded,
                        activeColor: AppColors.forest,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onChanged: (_) => _toggleItemIncluded(sc, it),
                      ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    it.name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: it.isIncluded ? AppColors.forest : AppColors.textMuted,
                      decoration: it.isIncluded ? null : TextDecoration.lineThrough,
                    ),
                  ),
                  Text(
                    '${it.category != null ? '${it.category} · ' : ''}$qtyText × ${CurrencyFormatter.format(it.estimatedUnitCost)}',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              CurrencyFormatter.format(it.itemTotal),
              style: AppTheme.moneyStyle.copyWith(
                fontSize: 13,
                color: it.isIncluded ? AppColors.forest : AppColors.textMuted,
              ),
            ),
            if (!sc.isSubmitted) ...[
              const SizedBox(width: 4),
              const PhosphorIcon(
                PhosphorIconsRegular.pencilSimple,
                size: 16,
                color: AppColors.textMuted,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResponsiveKeyValueRow({
    required String label,
    required String value,
    TextStyle? labelStyle,
    required TextStyle valueStyle,
  }) {
    final effectiveLabelStyle =
        labelStyle ?? const TextStyle(fontSize: 13, color: AppColors.textSecondary);
    return LayoutBuilder(
      builder: (context, constraints) {
        final highScale = MediaQuery.textScalerOf(context).scale(14) > 18;
        if (highScale || constraints.maxWidth < 250) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: effectiveLabelStyle),
              const SizedBox(height: 2),
              Text(value, style: valueStyle),
            ],
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: effectiveLabelStyle,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: valueStyle,
              ),
            ),
          ],
        );
      },
    );
  }
}
