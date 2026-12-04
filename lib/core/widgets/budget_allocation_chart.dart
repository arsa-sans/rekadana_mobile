import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../features/organization/models/report_model.dart';
import '../constants/app_colors.dart';
import '../constants/app_theme.dart';
import '../utils/currency_formatter.dart';

/// Donut chart interaktif untuk memantau distribusi dan serapan per pos anggaran.
class BudgetAllocationChart extends StatefulWidget {
  final List<BudgetItemBreakdownModel> items;
  final VoidCallback? onOpenDetail;

  const BudgetAllocationChart({
    super.key,
    required this.items,
    this.onOpenDetail,
  });

  @override
  State<BudgetAllocationChart> createState() => _BudgetAllocationChartState();
}

class _BudgetAllocationChartState extends State<BudgetAllocationChart> {
  int _touchedIndex = -1;

  // Palet segmen selaras brand RekaDana dengan kontras >= 3:1 di atas permukaan putih.
  static const List<Color> _segmentPalette = [
    AppColors.forest,
    AppColors.statusPaidText,
    AppColors.sage,
    AppColors.warning,
    AppColors.forestHover,
  ];

  @override
  Widget build(BuildContext context) {
    final totalBudget = widget.items.fold<double>(
      0.0,
      (sum, item) => sum + (double.tryParse(item.budgetTotal) ?? 0),
    );
    final totalUsed = widget.items.fold<double>(
      0.0,
      (sum, item) =>
          sum +
          (double.tryParse(item.actualNet) ?? 0) +
          (double.tryParse(item.openCommitments) ?? 0),
    );
    final overallPct =
        totalBudget > 0 ? ((totalUsed / totalBudget) * 100).round() : 0;

    final selectedItem =
        (_touchedIndex >= 0 && _touchedIndex < widget.items.length)
            ? widget.items[_touchedIndex]
            : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.mint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: PhosphorIcon(
                    PhosphorIconsDuotone.chartPieSlice,
                    size: 18,
                    color: AppColors.forest,
                    duotoneSecondaryColor: AppColors.growth,
                    duotoneSecondaryOpacity: 0.35,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Distribusi & Serapan Pos Anggaran',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forest,
                        ),
                      ),
                      Text(
                        'Ketuk segmen atau baris untuk melihat proporsi alokasi',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.onOpenDetail != null)
                  TextButton(
                    onPressed: widget.onOpenDetail,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: const Size(44, 40),
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    child: const Text(
                      'Detail',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            if (totalBudget > 0)
              LayoutBuilder(
                builder: (context, constraints) {
                  final stackLayout = constraints.maxWidth < 300 ||
                      MediaQuery.textScalerOf(context).scale(14) > 18;

                  final chartBox = SizedBox(
                    width: 152,
                    height: 152,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            sectionsSpace: 2,
                            centerSpaceRadius: 44,
                            startDegreeOffset: -90,
                            pieTouchData: PieTouchData(
                              touchCallback: (event, response) {
                                if (!event.isInterestedForInteractions ||
                                    response == null ||
                                    response.touchedSection == null) {
                                  return;
                                }
                                final idx = response
                                    .touchedSection!.touchedSectionIndex;
                                if (event is FlTapUpEvent && idx >= 0) {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _touchedIndex =
                                        (_touchedIndex == idx) ? -1 : idx;
                                  });
                                }
                              },
                            ),
                            sections: List.generate(widget.items.length, (i) {
                              final item = widget.items[i];
                              final val = double.tryParse(item.budgetTotal) ?? 0;
                              final isTouched = i == _touchedIndex;
                              final color =
                                  _segmentPalette[i % _segmentPalette.length];
                              return PieChartSectionData(
                                color: color,
                                value: val > 0 ? val : 0.01,
                                radius: isTouched ? 32 : 25,
                                showTitle: false,
                              );
                            }),
                          ),
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOutCubic,
                        ),
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              child: Column(
                                key: ValueKey(_touchedIndex),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    selectedItem != null
                                        ? _selectedPctLabel(
                                            selectedItem,
                                            totalBudget,
                                          )
                                        : '$overallPct%',
                                    style: AppTheme.moneyStyle.copyWith(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.forest,
                                    ),
                                  ),
                                  Text(
                                    selectedItem != null
                                        ? 'Porsi RAB'
                                        : 'Terserap',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );

                  final readoutPanel = Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.cloud,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: selectedItem != null
                        ? _buildSelectedReadout(selectedItem)
                        : _buildAggregateReadout(totalBudget, totalUsed),
                  );

                  if (stackLayout) {
                    return Column(
                      children: [
                        Center(child: chartBox),
                        const SizedBox(height: 12),
                        readoutPanel,
                      ],
                    );
                  }

                  return Row(
                    children: [
                      chartBox,
                      const SizedBox(width: 14),
                      Expanded(child: readoutPanel),
                    ],
                  );
                },
              ),

            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),

            ...List.generate(widget.items.length, (i) {
              final item = widget.items[i];
              final total = double.tryParse(item.budgetTotal) ?? 0;
              final actual = double.tryParse(item.actualNet) ?? 0;
              final open = double.tryParse(item.openCommitments) ?? 0;
              final used = actual + open;
              final pct = total > 0 ? (used / total).clamp(0.0, 1.0) : 0.0;
              final isSelected = _touchedIndex == i;
              final color = _segmentPalette[i % _segmentPalette.length];
              final barColor = used > total
                  ? AppColors.statusRejectedText
                  : pct >= 0.85
                      ? AppColors.warning
                      : color;

              return InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _touchedIndex = isSelected ? -1 : i;
                  });
                },
                borderRadius: BorderRadius.circular(8),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.mint : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected ? AppColors.forest : Colors.transparent,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${CurrencyFormatter.format(used)} / ${CurrencyFormatter.format(total)}',
                            style: AppTheme.moneyStyle.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: pct),
                        duration: Duration(
                          milliseconds:
                              MediaQuery.disableAnimationsOf(context) ? 0 : 500,
                        ),
                        curve: Curves.easeOutCubic,
                        builder: (context, val, _) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: val,
                              minHeight: 6,
                              backgroundColor: AppColors.mint,
                              valueColor: AlwaysStoppedAnimation<Color>(barColor),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  String _selectedPctLabel(BudgetItemBreakdownModel item, double totalBudget) {
    final val = double.tryParse(item.budgetTotal) ?? 0;
    if (totalBudget <= 0) return '0%';
    return '${((val / totalBudget) * 100).round()}%';
  }

  Widget _buildSelectedReadout(BudgetItemBreakdownModel item) {
    final total = double.tryParse(item.budgetTotal) ?? 0;
    final actual = double.tryParse(item.actualNet) ?? 0;
    final open = double.tryParse(item.openCommitments) ?? 0;
    final remaining = double.tryParse(item.remaining) ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.forest,
          ),
        ),
        const SizedBox(height: 8),
        _readoutLine('Pagu Pos', CurrencyFormatter.format(total)),
        const SizedBox(height: 4),
        _readoutLine('Terpakai', CurrencyFormatter.format(actual + open)),
        const SizedBox(height: 4),
        _readoutLine(
          'Sisa Pos',
          CurrencyFormatter.format(remaining),
          valueColor: remaining < 0
              ? AppColors.statusRejectedText
              : AppColors.statusApprovedText,
        ),
      ],
    );
  }

  Widget _buildAggregateReadout(double totalBudget, double totalUsed) {
    final remaining = totalBudget - totalUsed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${widget.items.length} Pos Aktif',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.forest,
          ),
        ),
        const SizedBox(height: 8),
        _readoutLine('Total Pos', CurrencyFormatter.format(totalBudget)),
        const SizedBox(height: 4),
        _readoutLine('Teralokasi', CurrencyFormatter.format(totalUsed)),
        const SizedBox(height: 4),
        _readoutLine(
          'Sisa Pos',
          CurrencyFormatter.format(remaining),
          valueColor: remaining < 0
              ? AppColors.statusRejectedText
              : AppColors.statusApprovedText,
        ),
      ],
    );
  }

  Widget _readoutLine(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          value,
          style: AppTheme.moneyStyle.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppColors.forest,
          ),
        ),
      ],
    );
  }
}
