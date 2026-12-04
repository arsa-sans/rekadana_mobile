import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Blok shimmer tunggal yang hanya aktif selama proses loading data (R-27).
class ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final bool darkSurface;

  const ShimmerBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = 6,
    this.darkSurface = false,
  });

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseColor = widget.darkSurface
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.mint;
    final highlightColor = widget.darkSurface
        ? Colors.white.withValues(alpha: 0.24)
        : AppColors.surface;

    if (MediaQuery.disableAnimationsOf(context)) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final slide = _controller.value * 2 - 0.5;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(slide - 0.6, 0),
              end: Alignment(slide + 0.6, 0),
              colors: [baseColor, highlightColor, baseColor],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        );
      },
    );
  }
}

/// Kerangka loading berbentuk kartu asli beranda anggaran (R-27).
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.forest,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerBox(width: 140, height: 14, darkSurface: true),
                  ShimmerBox(width: 72, height: 22, darkSurface: true),
                ],
              ),
              SizedBox(height: 14),
              ShimmerBox(width: 210, height: 32, borderRadius: 8, darkSurface: true),
              SizedBox(height: 16),
              ShimmerBox(height: 10, borderRadius: 5, darkSurface: true),
              SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: ShimmerBox(height: 14, darkSurface: true)),
                  SizedBox(width: 12),
                  Expanded(child: ShimmerBox(height: 14, darkSurface: true)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Row(
          children: [
            Expanded(child: ShimmerBox(height: 76, borderRadius: 10)),
            SizedBox(width: 10),
            Expanded(child: ShimmerBox(height: 76, borderRadius: 10)),
            SizedBox(width: 10),
            Expanded(child: ShimmerBox(height: 76, borderRadius: 10)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 180, height: 16),
              SizedBox(height: 16),
              ShimmerBox(height: 12),
              SizedBox(height: 8),
              ShimmerBox(height: 8),
              SizedBox(height: 14),
              ShimmerBox(height: 12),
              SizedBox(height: 8),
              ShimmerBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }
}

/// Kerangka loading berbentuk kartu daftar pengeluaran, skenario, atau versi RAB.
class ListCardSkeleton extends StatelessWidget {
  final int itemCount;

  const ListCardSkeleton({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(itemCount, (index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerBox(width: 88, height: 24),
                  ShimmerBox(width: 72, height: 12),
                ],
              ),
              SizedBox(height: 12),
              ShimmerBox(width: 210, height: 16),
              SizedBox(height: 8),
              ShimmerBox(width: 140, height: 12),
              SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ShimmerBox(width: 110, height: 12),
                  ShimmerBox(width: 96, height: 16),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }
}
