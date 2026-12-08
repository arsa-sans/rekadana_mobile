import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Blok shimmer tunggal yang hanya aktif selama proses loading data (R-27).
class ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final bool darkSurface;
  final Color? baseColor;
  final Color? highlightColor;

  const ShimmerBox({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.borderRadius = 6,
    this.darkSurface = false,
    this.baseColor,
    this.highlightColor,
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
    final baseColor = widget.baseColor ??
        (widget.darkSurface
            ? Colors.white.withValues(alpha: 0.14)
            : AppColors.primary100);
    final highlightColor = widget.highlightColor ??
        (widget.darkSurface
            ? Colors.white.withValues(alpha: 0.28)
            : AppColors.mintSoft);

    if (MediaQuery.disableAnimationsOf(context)) {
      return ExcludeSemantics(
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: baseColor,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        ),
      );
    }

    return ExcludeSemantics(
      child: AnimatedBuilder(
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
      ),
    );
  }
}

/// Pembungkus semantik agar pembaca layar mengetahui konteks data yang sedang dimuat.
class ShimmerSection extends StatelessWidget {
  final String label;
  final Widget child;

  const ShimmerSection({
    super.key,
    required this.label,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      liveRegion: true,
      child: child,
    );
  }
}

/// Kerangka loading startup saat memverifikasi sesi login dan konteks awal.
class AuthGateSkeleton extends StatelessWidget {
  const AuthGateSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memeriksa sesi login dan menyiapkan beranda...',
      child: Scaffold(
        backgroundColor: AppColors.cloud,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 156, height: 16),
              SizedBox(height: 6),
              ShimmerBox(width: 96, height: 11),
            ],
          ),
        ),
        body: const SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: DashboardSkeleton(),
          ),
        ),
      ),
    );
  }
}

/// Kerangka loading berbentuk kartu asli beranda anggaran (R-27).
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat ringkasan anggaran beranda...',
      child: Column(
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
                    Flexible(
                      child: ShimmerBox(width: 140, height: 14, darkSurface: true),
                    ),
                    SizedBox(width: 12),
                    ShimmerBox(width: 72, height: 22, darkSurface: true),
                  ],
                ),
                SizedBox(height: 14),
                ShimmerBox(
                  width: 210,
                  height: 32,
                  borderRadius: 8,
                  darkSurface: true,
                ),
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
          const SizedBox(height: 12),
          const Row(
            children: [
              Expanded(child: ShimmerBox(height: 42, borderRadius: 21)),
              SizedBox(width: 8),
              Expanded(child: ShimmerBox(height: 42, borderRadius: 21)),
              SizedBox(width: 8),
              Expanded(child: ShimmerBox(height: 42, borderRadius: 21)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      ShimmerBox(width: 28, height: 20),
                      SizedBox(height: 6),
                      ShimmerBox(width: 58, height: 11),
                    ],
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      ShimmerBox(width: 28, height: 20),
                      SizedBox(height: 6),
                      ShimmerBox(width: 58, height: 11),
                    ],
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    children: [
                      ShimmerBox(width: 28, height: 20),
                      SizedBox(height: 6),
                      ShimmerBox(width: 48, height: 11),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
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
      ),
    );
  }
}

/// Kerangka loading berbentuk kartu daftar pengeluaran, skenario, atau versi RAB.
class ListCardSkeleton extends StatelessWidget {
  final int itemCount;
  final String semanticLabel;

  const ListCardSkeleton({
    super.key,
    this.itemCount = 3,
    this.semanticLabel = 'Memuat daftar data...',
  });

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: semanticLabel,
      child: Column(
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
      ),
    );
  }
}

/// Kerangka loading untuk tab Pengeluaran (filter bar + kartu pengajuan).
class ExpensesTabSkeleton extends StatelessWidget {
  final bool includeFilterBar;

  const ExpensesTabSkeleton({
    super.key,
    this.includeFilterBar = true,
  });

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat daftar pengajuan pengeluaran...',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (includeFilterBar) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(width: 170, height: 16),
                  SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: ShimmerBox(height: 32, borderRadius: 16)),
                      SizedBox(width: 8),
                      Expanded(child: ShimmerBox(height: 32, borderRadius: 16)),
                      SizedBox(width: 8),
                      Expanded(child: ShimmerBox(height: 32, borderRadius: 16)),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.all(16),
            child: ListCardSkeleton(
              itemCount: 3,
              semanticLabel: 'Memuat daftar pengajuan pengeluaran...',
            ),
          ),
        ],
      ),
    );
  }
}

/// Kerangka loading untuk tab Rencana (daftar kegiatan + stepper + Scenario Lab + RAB).
class PlanningTabSkeleton extends StatelessWidget {
  final bool includeEventCard;

  const PlanningTabSkeleton({
    super.key,
    this.includeEventCard = true,
  });

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat skenario dan versi anggaran...',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (includeEventCard) ...[
            _cardShell(
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(child: ShimmerBox(width: 140, height: 18)),
                      SizedBox(width: 12),
                      ShimmerBox(width: 72, height: 34, borderRadius: 10),
                    ],
                  ),
                  SizedBox(height: 14),
                  ShimmerBox(height: 54, borderRadius: 10),
                  SizedBox(height: 8),
                  ShimmerBox(height: 54, borderRadius: 10),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          _cardShell(
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: ShimmerBox(width: 180, height: 16)),
                    SizedBox(width: 8),
                    ShimmerBox(width: 78, height: 22),
                  ],
                ),
                SizedBox(height: 12),
                ShimmerBox(height: 5),
                SizedBox(height: 16),
                ShimmerBox(width: 190, height: 14),
                SizedBox(height: 8),
                ShimmerBox(width: 220, height: 12),
                SizedBox(height: 14),
                ShimmerBox(width: 170, height: 14),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _cardShell(
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 140, height: 16),
                SizedBox(height: 10),
                ShimmerBox(height: 12),
                SizedBox(height: 14),
                ShimmerBox(height: 44, borderRadius: 10),
                SizedBox(height: 12),
                ShimmerBox(height: 40, borderRadius: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kerangka loading untuk daftar anggota kepanitiaan di tab Tim.
class TeamMembersSkeleton extends StatelessWidget {
  final int itemCount;

  const TeamMembersSkeleton({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat daftar anggota kepanitiaan...',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              ShimmerBox(width: 72, height: 28, borderRadius: 8),
              SizedBox(width: 8),
              ShimmerBox(width: 86, height: 28, borderRadius: 8),
              SizedBox(width: 8),
              ShimmerBox(width: 72, height: 28, borderRadius: 8),
            ],
          ),
          const SizedBox(height: 14),
          ...List.generate(itemCount, (idx) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  const ShimmerBox(width: 38, height: 38, borderRadius: 19),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(width: 150, height: 14),
                        SizedBox(height: 6),
                        ShimmerBox(width: 190, height: 11),
                        SizedBox(height: 6),
                        ShimmerBox(width: 96, height: 11),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Kerangka loading untuk daftar kode undangan di tab Tim.
class TeamInvitesSkeleton extends StatelessWidget {
  final int itemCount;

  const TeamInvitesSkeleton({super.key, this.itemCount = 2});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat daftar kode undangan...',
      child: Column(
        children: List.generate(itemCount, (index) {
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.cloud,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 120, height: 18),
                      SizedBox(height: 6),
                      ShimmerBox(width: 160, height: 12),
                    ],
                  ),
                ),
                SizedBox(width: 10),
                ShimmerBox(width: 32, height: 32, borderRadius: 8),
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// Kerangka loading untuk halaman Pilih Organisasi (`OrgSelectionScreen`).
class OrgSelectionSkeleton extends StatelessWidget {
  const OrgSelectionSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat daftar organisasi...',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.forest,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    ShimmerBox(
                      width: 46,
                      height: 46,
                      borderRadius: 12,
                      darkSurface: true,
                    ),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerBox(width: 160, height: 16, darkSurface: true),
                          SizedBox(height: 8),
                          ShimmerBox(height: 12, darkSurface: true),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14),
                ShimmerBox(height: 42, borderRadius: 10, darkSurface: true),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Expanded(child: ShimmerBox(height: 40, borderRadius: 12)),
              SizedBox(width: 10),
              Expanded(child: ShimmerBox(height: 40, borderRadius: 12)),
            ],
          ),
          const SizedBox(height: 18),
          ...List.generate(3, (index) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: const Row(
                children: [
                  ShimmerBox(width: 48, height: 48, borderRadius: 10),
                  SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerBox(width: 170, height: 15),
                        SizedBox(height: 8),
                        ShimmerBox(width: 100, height: 22),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Kerangka loading untuk daftar kegiatan beserta grid 4 metrik (`EventsListScreen`).
class EventsListSkeleton extends StatelessWidget {
  final int itemCount;

  const EventsListSkeleton({super.key, this.itemCount = 2});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat daftar kegiatan dan ringkasan anggaran...',
      child: Column(
        children: List.generate(itemCount, (index) {
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: ShimmerBox(height: 18)),
                    SizedBox(width: 12),
                    ShimmerBox(width: 84, height: 26),
                  ],
                ),
                const SizedBox(height: 8),
                const ShimmerBox(width: 190, height: 13),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceRaised,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Column(
                    children: [
                      Row(
                        children: [
                          Expanded(child: ShimmerBox(height: 32)),
                          SizedBox(width: 16),
                          Expanded(child: ShimmerBox(height: 32)),
                        ],
                      ),
                      SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(child: ShimmerBox(height: 32)),
                          SizedBox(width: 16),
                          Expanded(child: ShimmerBox(height: 32)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const ShimmerBox(height: 46, borderRadius: 12),
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Expanded(child: ShimmerBox(height: 40, borderRadius: 12)),
                    SizedBox(width: 8),
                    Expanded(child: ShimmerBox(height: 40, borderRadius: 12)),
                  ],
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// Kerangka loading untuk halaman Scenario Lab (`ScenarioListScreen`).
class ScenarioListSkeleton extends StatelessWidget {
  final int itemCount;

  const ScenarioListSkeleton({super.key, this.itemCount = 2});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat simulasi skenario anggaran...',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ShimmerBox(height: 58, borderRadius: 10),
          const SizedBox(height: 12),
          const ShimmerBox(height: 44, borderRadius: 10),
          const SizedBox(height: 16),
          ...List.generate(itemCount, (index) {
            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: ShimmerBox(height: 18)),
                      SizedBox(width: 12),
                      ShimmerBox(width: 72, height: 24),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceRaised,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Column(
                      children: [
                        ShimmerBox(height: 14),
                        SizedBox(height: 10),
                        ShimmerBox(height: 14),
                        SizedBox(height: 10),
                        ShimmerBox(height: 14),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const ShimmerBox(height: 44, borderRadius: 8),
                  const SizedBox(height: 8),
                  const ShimmerBox(height: 44, borderRadius: 8),
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      Expanded(child: ShimmerBox(height: 40, borderRadius: 12)),
                      SizedBox(width: 8),
                      Expanded(child: ShimmerBox(height: 40, borderRadius: 12)),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

/// Kerangka loading untuk daftar riwayat versi anggaran (`BudgetVersionListScreen`).
class BudgetVersionListSkeleton extends StatelessWidget {
  final int itemCount;

  const BudgetVersionListSkeleton({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat riwayat versi anggaran...',
      child: Column(
        children: List.generate(itemCount, (index) {
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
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
                    Row(
                      children: [
                        ShimmerBox(width: 34, height: 26),
                        SizedBox(width: 8),
                        ShimmerBox(width: 132, height: 16),
                      ],
                    ),
                    ShimmerBox(width: 78, height: 24),
                  ],
                ),
                SizedBox(height: 12),
                ShimmerBox(width: 190, height: 12),
                SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: ShimmerBox(height: 44, borderRadius: 8)),
                    SizedBox(width: 8),
                    Expanded(child: ShimmerBox(height: 44, borderRadius: 8)),
                    SizedBox(width: 8),
                    Expanded(child: ShimmerBox(height: 44, borderRadius: 8)),
                  ],
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// Kerangka loading untuk halaman detail versi anggaran (`BudgetVersionDetailScreen`).
class BudgetVersionDetailSkeleton extends StatelessWidget {
  const BudgetVersionDetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat rincian versi anggaran...',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cardShell(
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ShimmerBox(width: 160, height: 20),
                    ShimmerBox(width: 80, height: 24),
                  ],
                ),
                SizedBox(height: 10),
                ShimmerBox(width: 210, height: 12),
                SizedBox(height: 6),
                ShimmerBox(width: 180, height: 12),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Expanded(child: ShimmerBox(height: 62, borderRadius: 10)),
              SizedBox(width: 8),
              Expanded(child: ShimmerBox(height: 62, borderRadius: 10)),
              SizedBox(width: 8),
              Expanded(child: ShimmerBox(height: 62, borderRadius: 10)),
            ],
          ),
          const SizedBox(height: 16),
          _cardShell(
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 180, height: 16),
                SizedBox(height: 10),
                ShimmerBox(height: 5),
                SizedBox(height: 14),
                ShimmerBox(width: 200, height: 14),
                SizedBox(height: 10),
                ShimmerBox(width: 170, height: 14),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _cardShell(
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 140, height: 16),
                SizedBox(height: 14),
                ShimmerBox(height: 36),
                SizedBox(height: 10),
                ShimmerBox(height: 36),
                SizedBox(height: 10),
                ShimmerBox(height: 36),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kerangka loading untuk halaman Review Bendahara (`BendaharaReviewScreen`).
class BendaharaReviewSkeleton extends StatelessWidget {
  final int itemCount;

  const BendaharaReviewSkeleton({super.key, this.itemCount = 3});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat antrean review bendahara...',
      child: Column(
        children: List.generate(itemCount, (index) {
          return Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ShimmerBox(width: 84, height: 24),
                    ShimmerBox(width: 90, height: 12),
                  ],
                ),
                SizedBox(height: 12),
                ShimmerBox(width: 200, height: 16),
                SizedBox(height: 6),
                ShimmerBox(width: 140, height: 12),
                SizedBox(height: 14),
                ShimmerBox(height: 48, borderRadius: 10),
                SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: ShimmerBox(height: 44, borderRadius: 12)),
                    SizedBox(width: 12),
                    Expanded(child: ShimmerBox(height: 44, borderRadius: 12)),
                  ],
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// Kerangka loading untuk ringkasan finansial 3-kolom pada Detail Pengeluaran.
class ExpenseFinancialSummarySkeleton extends StatelessWidget {
  const ExpenseFinancialSummarySkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat ringkasan finansial pengeluaran...',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 72, height: 11),
                    SizedBox(height: 6),
                    ShimmerBox(width: 88, height: 16),
                  ],
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 72, height: 11),
                    SizedBox(height: 6),
                    ShimmerBox(width: 88, height: 16),
                  ],
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShimmerBox(width: 72, height: 11),
                    SizedBox(height: 6),
                    ShimmerBox(width: 88, height: 16),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ShimmerBox(width: 110, height: 11),
              ShimmerBox(width: 64, height: 11),
            ],
          ),
          const SizedBox(height: 6),
          const ShimmerBox(height: 6, borderRadius: 3),
        ],
      ),
    );
  }
}

/// Kerangka loading untuk daftar riwayat pembayaran pada Detail Pengeluaran.
class PaymentHistorySkeleton extends StatelessWidget {
  final int itemCount;

  const PaymentHistorySkeleton({super.key, this.itemCount = 2});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat riwayat pembayaran...',
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: List.generate(itemCount, (idx) {
            return Column(
              children: [
                if (idx > 0) const Divider(height: 1),
                const Padding(
                  padding: EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          ShimmerBox(width: 120, height: 16),
                          ShimmerBox(width: 88, height: 11),
                        ],
                      ),
                      SizedBox(height: 8),
                      ShimmerBox(width: 180, height: 12),
                    ],
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

/// Kerangka loading untuk daftar lampiran bukti transaksi pada Detail Pengeluaran.
class EvidenceListSkeleton extends StatelessWidget {
  final int itemCount;

  const EvidenceListSkeleton({super.key, this.itemCount = 2});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Memuat daftar bukti transaksi...',
      child: Column(
        children: List.generate(itemCount, (index) {
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              children: [
                ShimmerBox(width: 44, height: 44, borderRadius: 6),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerBox(width: 160, height: 13),
                      SizedBox(height: 6),
                      ShimmerBox(width: 64, height: 11),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                ShimmerBox(width: 52, height: 28, borderRadius: 6),
              ],
            ),
          );
        }),
      ),
    );
  }
}

/// Kerangka loading untuk dialog pratinjau unduhan bukti transaksi.
class EvidencePreviewSkeleton extends StatelessWidget {
  const EvidencePreviewSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: 'Mengambil bukti transaksi...',
      child: Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: const Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ShimmerBox(width: 180, height: 16),
                    ShimmerBox(width: 28, height: 28, borderRadius: 14),
                  ],
                ),
                SizedBox(height: 12),
                ShimmerBox(height: 220, borderRadius: 8),
                SizedBox(height: 12),
                Text(
                  'Mengambil bukti transaksi...',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Kerangka loading untuk input dropdown pos anggaran pada form pengajuan pengeluaran.
class DropdownFieldSkeleton extends StatelessWidget {
  final String label;

  const DropdownFieldSkeleton({
    super.key,
    this.label = 'Memuat rincian pos anggaran...',
  });

  @override
  Widget build(BuildContext context) {
    return ShimmerSection(
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ShimmerBox(height: 48, borderRadius: 12),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

Widget _cardShell({required Widget child}) {
  return Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.border),
    ),
    child: child,
  );
}
