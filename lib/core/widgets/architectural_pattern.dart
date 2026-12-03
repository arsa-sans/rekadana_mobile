import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Tekstur garis diagonal tipis khas Hero website RekaDana untuk latar Forest gelap.
class ForestDiagonalBackground extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final bool showBorder;

  const ForestDiagonalBackground({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.forest,
            AppColors.forestDeep,
          ],
        ),
        border: showBorder
            ? Border.all(
                color: AppColors.growth.withValues(alpha: 0.35),
                width: 1.2,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: AppColors.forest.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ForestDiagonalPainter(),
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class _ForestDiagonalPainter extends CustomPainter {
  static final Paint _linePaint = Paint()
    ..color = AppColors.growth.withValues(alpha: 0.065)
    ..strokeWidth = 1.0
    ..style = PaintingStyle.stroke;

  static final Paint _accentArcPaint = Paint()
    ..color = AppColors.growth.withValues(alpha: 0.09)
    ..strokeWidth = 1.5
    ..style = PaintingStyle.stroke;

  @override
  void paint(Canvas canvas, Size size) {
    const double step = 22.0;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        _linePaint,
      );
    }

    // Kurva tren halus di kanan atas selaras watermark gelombang Hero website.
    final path = Path()
      ..moveTo(size.width * 0.42, size.height * 0.88)
      ..cubicTo(
        size.width * 0.62,
        size.height * 0.68,
        size.width * 0.78,
        size.height * 0.42,
        size.width * 1.04,
        size.height * 0.18,
      );
    canvas.drawPath(path, _accentArcPaint);
  }

  @override
  bool shouldRepaint(covariant _ForestDiagonalPainter oldDelegate) => false;
}
