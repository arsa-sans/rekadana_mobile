import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../constants/app_colors.dart';
import '../constants/app_theme.dart';
import '../utils/currency_formatter.dart';
import 'architectural_pattern.dart';
import 'reka_motion.dart';

/// Kartu saldo utama RekaDana selaras visual Hero website dengan meter alokasi interaktif.
class BudgetHeroCard extends StatefulWidget {
  final bool hasActiveBudget;
  final int? activeBudgetVersionNumber;
  final double availableFunds;
  final double approvedBudget;
  final double actualNet;
  final double openCommitments;
  final double remainingControl;
  final int scenariosCount;

  const BudgetHeroCard({
    super.key,
    required this.hasActiveBudget,
    this.activeBudgetVersionNumber,
    required this.availableFunds,
    required this.approvedBudget,
    required this.actualNet,
    required this.openCommitments,
    required this.remainingControl,
    required this.scenariosCount,
  });

  @override
  State<BudgetHeroCard> createState() => _BudgetHeroCardState();
}

class _BudgetHeroCardState extends State<BudgetHeroCard> {
  bool _showRingView = false;

  @override
  Widget build(BuildContext context) {
    final denominator =
        widget.hasActiveBudget ? widget.approvedBudget : widget.availableFunds;
    final allocated = widget.actualNet + widget.openCommitments;
    final progress =
        denominator > 0 ? (allocated / denominator).clamp(0.0, 1.0) : 0.0;
    final actualRatio =
        denominator > 0 ? (widget.actualNet / denominator).clamp(0.0, 1.0) : 0.0;
    final commitRatio = denominator > 0
        ? (widget.openCommitments / denominator).clamp(0.0, 1.0 - actualRatio)
        : 0.0;
    final percentInt = (progress * 100).round();

    return ForestDiagonalBackground(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final highScale =
                    MediaQuery.textScalerOf(context).scale(14) > 18 ||
                        constraints.maxWidth < 250;
                final titleBlock = Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PhosphorIcon(
                      PhosphorIconsDuotone.vault,
                      size: 18,
                      color: AppColors.growth,
                      duotoneSecondaryColor: AppColors.mint,
                      duotoneSecondaryOpacity: 0.3,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        widget.hasActiveBudget
                            ? 'Total Anggaran Resmi'
                            : 'Pagu Dana Kegiatan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.mint,
                        ),
                      ),
                    ),
                  ],
                );

                final controlsRow = Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (widget.hasActiveBudget)
                      Semantics(
                        button: true,
                        label: _showRingView
                            ? 'Ubah tampilan ke diagram batang'
                            : 'Ubah tampilan ke diagram cincin',
                        child: InkWell(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _showRingView = !_showRingView);
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: 44,
                              minWidth: 44,
                            ),
                            child: Center(
                              widthFactor: 1,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.2),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    PhosphorIcon(
                                      _showRingView
                                          ? PhosphorIconsRegular.chartBarHorizontal
                                          : PhosphorIconsRegular.chartDonut,
                                      size: 13,
                                      color: AppColors.mint,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      _showRingView ? 'Bar' : 'Ring',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.mint,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: widget.hasActiveBudget
                            ? AppColors.growth
                            : AppColors.statusPartialBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PhosphorIcon(
                            widget.hasActiveBudget
                                ? PhosphorIconsFill.sealCheck
                                : PhosphorIconsBold.slidersHorizontal,
                            size: 13,
                            color: widget.hasActiveBudget
                                ? AppColors.forest
                                : AppColors.statusPartialText,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            widget.hasActiveBudget
                                ? 'Aktif v${widget.activeBudgetVersionNumber ?? 1}'
                                : 'Tahap Rencana',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: widget.hasActiveBudget
                                  ? AppColors.forest
                                  : AppColors.statusPartialText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );

                if (highScale) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      titleBlock,
                      const SizedBox(height: 8),
                      controlsRow,
                    ],
                  );
                }

                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: titleBlock),
                    const SizedBox(width: 8),
                    controlsRow,
                  ],
                );
              },
            ),
            const SizedBox(height: 12),

            if (_showRingView && widget.hasActiveBudget)
              _buildRingVisualization(
                denominator: denominator,
                allocated: allocated,
                actualRatio: actualRatio,
                commitRatio: commitRatio,
                percentInt: percentInt,
              )
            else
              _buildBarVisualization(
                denominator: denominator,
                allocated: allocated,
                actualRatio: actualRatio,
                commitRatio: commitRatio,
                percentInt: percentInt,
              ),

            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.12),
                ),
              ),
              child: Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _buildFooterMetric(
                    label: 'Pagu Kas',
                    value: CurrencyFormatter.format(widget.availableFunds),
                    color: AppColors.mint,
                  ),
                  if (widget.hasActiveBudget) ...[
                    _buildFooterMetric(
                      label: 'Realisasi',
                      value: CurrencyFormatter.format(widget.actualNet),
                      color: AppColors.growth,
                    ),
                    _buildFooterMetric(
                      label: 'Komitmen',
                      value: CurrencyFormatter.format(widget.openCommitments),
                      color: AppColors.amberBright,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarVisualization({
    required double denominator,
    required double allocated,
    required double actualRatio,
    required double commitRatio,
    required int percentInt,
  }) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: AnimatedCurrencyText(
            value: denominator,
            style: AppTheme.moneyHeroStyle,
          ),
        ),
        const SizedBox(height: 6),
        if (widget.hasActiveBudget)
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AnimatedCurrencyText(
                value: allocated,
                suffix: ' teralokasi ($percentInt%)',
                style: AppTheme.moneyStyle.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.growth,
                ),
              ),
              Text(
                'Sisa ${CurrencyFormatter.format(widget.remainingControl)}',
                style: AppTheme.moneyStyle.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.mint,
                ),
              ),
            ],
          )
        else
          Text(
            '${widget.scenariosCount} skenario tersimpan, belum ada anggaran resmi',
            style: const TextStyle(fontSize: 12, color: AppColors.mint),
          ),
        const SizedBox(height: 14),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: Duration(milliseconds: reduceMotion ? 0 : 650),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) {
            return _SegmentedProgressBar(
              actualRatio: actualRatio * t,
              commitRatio: commitRatio * t,
            );
          },
        ),
        if (widget.hasActiveBudget) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: const [
              _LegendDot(color: AppColors.growth, label: 'Realisasi'),
              _LegendDot(color: AppColors.amberBright, label: 'Komitmen'),
              _LegendDot(color: AppColors.mint, label: 'Sisa kontrol', faded: true),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildRingVisualization({
    required double denominator,
    required double allocated,
    required double actualRatio,
    required double commitRatio,
    required int percentInt,
  }) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scaledFont = MediaQuery.textScalerOf(context).scale(14);
        final stackRing = constraints.maxWidth < 280 || scaledFont > 18;
        final ringSize = scaledFont > 18 ? 108.0 : 88.0;
        final ringWidget = TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: 1),
          duration: Duration(milliseconds: reduceMotion ? 0 : 700),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) {
            return SizedBox(
              width: ringSize,
              height: ringSize,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _BudgetRingPainter(
                    actualRatio: actualRatio * t,
                    commitRatio: commitRatio * t,
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${(percentInt * t).round()}%',
                              style: AppTheme.moneyStyle.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.onPrimary,
                              ),
                            ),
                            const Text(
                              'Terpakai',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: AppColors.mint,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );

        final textColumn = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: AnimatedCurrencyText(
                value: denominator,
                style: AppTheme.moneyHeroStyle.copyWith(fontSize: 24),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Teralokasi: ${CurrencyFormatter.format(allocated)}',
              style: AppTheme.moneyStyle.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.growth,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Sisa kontrol: ${CurrencyFormatter.format(widget.remainingControl)}',
              style: const TextStyle(fontSize: 12, color: AppColors.mint),
            ),
          ],
        );

        if (stackRing) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ringWidget,
              const SizedBox(height: 12),
              textColumn,
            ],
          );
        }

        return Row(
          children: [
            ringWidget,
            const SizedBox(width: 16),
            Expanded(child: textColumn),
          ],
        );
      },
    );
  }

  Widget _buildFooterMetric({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: AppColors.mint.withValues(alpha: 0.8),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTheme.moneyStyle.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _SegmentedProgressBar extends StatelessWidget {
  final double actualRatio;
  final double commitRatio;

  const _SegmentedProgressBar({
    required this.actualRatio,
    required this.commitRatio,
  });

  @override
  Widget build(BuildContext context) {
    final safeActual = actualRatio.clamp(0.0, 1.0);
    final safeCommit = commitRatio.clamp(0.0, 1.0 - safeActual);

    return ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: Container(
        height: 10,
        width: double.infinity,
        color: Colors.white.withValues(alpha: 0.14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxW = constraints.maxWidth;
            return Row(
              children: [
                if (safeActual > 0)
                  Container(
                    width: maxW * safeActual,
                    height: 10,
                    color: AppColors.growth,
                  ),
                if (safeCommit > 0)
                  Container(
                    width: maxW * safeCommit,
                    height: 10,
                    color: AppColors.amberBright,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final bool faded;

  const _LegendDot({
    required this.color,
    required this.label,
    this.faded = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: faded ? Colors.white.withValues(alpha: 0.25) : color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppColors.mint.withValues(alpha: 0.9),
          ),
        ),
      ],
    );
  }
}

class _BudgetRingPainter extends CustomPainter {
  final double actualRatio;
  final double commitRatio;

  _BudgetRingPainter({
    required this.actualRatio,
    required this.commitRatio,
  });

  static final Paint _trackPaint = Paint()
    ..color = Colors.white.withValues(alpha: 0.14)
    ..strokeWidth = 9
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  static final Paint _actualPaint = Paint()
    ..color = AppColors.growth
    ..strokeWidth = 9
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  static final Paint _commitPaint = Paint()
    ..color = AppColors.amberBright
    ..strokeWidth = 9
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 5;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(center, radius, _trackPaint);

    const startAngle = -math.pi / 2;
    final actualSweep = 2 * math.pi * actualRatio.clamp(0.0, 1.0);
    final commitSweep = 2 * math.pi * commitRatio.clamp(0.0, 1.0 - actualRatio);

    if (actualSweep > 0.01) {
      canvas.drawArc(rect, startAngle, actualSweep, false, _actualPaint);
    }
    if (commitSweep > 0.01) {
      canvas.drawArc(
        rect,
        startAngle + actualSweep,
        commitSweep,
        false,
        _commitPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BudgetRingPainter oldDelegate) {
    return oldDelegate.actualRatio != actualRatio ||
        oldDelegate.commitRatio != commitRatio;
  }
}
