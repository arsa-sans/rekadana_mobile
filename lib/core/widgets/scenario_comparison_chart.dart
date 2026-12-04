import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../features/scenarios/models/scenario_model.dart';
import '../constants/app_colors.dart';
import '../constants/app_theme.dart';
import '../utils/currency_formatter.dart';

/// Grafik perbandingan total biaya antar skenario terhadap batas Pagu Dana.
class ScenarioComparisonChart extends StatelessWidget {
  final List<ScenarioModel> scenarios;
  final double availableFunds;

  const ScenarioComparisonChart({
    super.key,
    required this.scenarios,
    required this.availableFunds,
  });

  @override
  Widget build(BuildContext context) {
    final visible = scenarios.take(4).toList();
    if (visible.isEmpty) return const SizedBox.shrink();

    final maxScenario = visible.fold<double>(
      0.0,
      (prev, s) => math.max(prev, s.scenarioTotal),
    );
    final rawMax = math.max(maxScenario, availableFunds);
    final chartMaxY = rawMax > 0 ? rawMax * 1.18 : 1000000.0;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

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
                    PhosphorIconsDuotone.chartBar,
                    size: 18,
                    color: AppColors.forest,
                    duotoneSecondaryColor: AppColors.growth,
                    duotoneSecondaryOpacity: 0.35,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Perbandingan Skenario vs Pagu Dana',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.forest,
                        ),
                      ),
                      Text(
                        'Garis putus-putus menandai pagu ${CurrencyFormatter.format(availableFunds)}',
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
            const SizedBox(height: 18),
            SizedBox(
              height: 170,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: Duration(milliseconds: reduceMotion ? 0 : 600),
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) {
                  return BarChart(
                    BarChartData(
                      maxY: chartMaxY,
                      minY: 0,
                      alignment: BarChartAlignment.spaceAround,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: chartMaxY / 3,
                        getDrawingHorizontalLine: (value) => const FlLine(
                          color: AppColors.border,
                          strokeWidth: 0.8,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      extraLinesData: availableFunds > 0
                          ? ExtraLinesData(
                              horizontalLines: [
                                HorizontalLine(
                                  y: availableFunds,
                                  color: AppColors.sage,
                                  strokeWidth: 1.6,
                                  dashArray: [6, 4],
                                ),
                              ],
                            )
                          : const ExtraLinesData(),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 48,
                            interval: chartMaxY / 3,
                            getTitlesWidget: (val, meta) {
                              return Text(
                                _compactRp(val),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.textMuted,
                                ),
                              );
                            },
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            getTitlesWidget: (val, meta) {
                              final idx = val.toInt();
                              if (idx < 0 || idx >= visible.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  _shortName(visible[idx].name),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.forest,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barTouchData: BarTouchData(
                        enabled: true,
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipColor: (_) => AppColors.forestDeep,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final sc = visible[groupIndex];
                            final status = sc.isDeficit ? 'Defisit' : 'Surplus';
                            return BarTooltipItem(
                              '${sc.name}\n${CurrencyFormatter.format(sc.scenarioTotal)} ($status)',
                              const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onPrimary,
                              ),
                            );
                          },
                        ),
                      ),
                      barGroups: List.generate(visible.length, (i) {
                        final sc = visible[i];
                        final rodColor = sc.isDeficit
                            ? AppColors.statusRejectedText
                            : (sc.isSubmitted
                                ? AppColors.statusPaidText
                                : AppColors.forest);
                        return BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: sc.scenarioTotal * progress,
                              width: 24,
                              color: rodColor,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                              backDrawRodData: BackgroundBarChartRodData(
                                show: true,
                                toY: chartMaxY,
                                color: AppColors.mintSoft,
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            const Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _BarLegend(color: AppColors.forest, label: 'Surplus'),
                _BarLegend(color: AppColors.statusPaidText, label: 'Diajukan'),
                _BarLegend(color: AppColors.statusRejectedText, label: 'Defisit'),
                _BarLegend(color: AppColors.sage, label: 'Batas Pagu'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _compactRp(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)} jt';
    }
    if (value >= 1000) {
      return '${(value / 1000).round()} rb';
    }
    return value.round().toString();
  }

  String _shortName(String name) {
    final trimmed = name.trim();
    if (trimmed.length <= 10) return trimmed;
    return '${trimmed.substring(0, 9)}..';
  }
}

class _BarLegend extends StatelessWidget {
  final Color color;
  final String label;

  const _BarLegend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: AppTheme.moneyStyle.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
