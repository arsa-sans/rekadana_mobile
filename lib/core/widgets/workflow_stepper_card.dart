import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../constants/app_colors.dart';

class WorkflowStepItem {
  final String title;
  final String subtitle;
  final bool isCompleted;
  final bool isActive;
  final bool isRejected;

  const WorkflowStepItem({
    required this.title,
    required this.subtitle,
    this.isCompleted = false,
    this.isActive = false,
    this.isRejected = false,
  });
}

/// Visualisasi alur progres bertahap selaras panel status di HowItWorks website.
class WorkflowStepperCard extends StatelessWidget {
  final String heading;
  final String? badgeText;
  final List<WorkflowStepItem> steps;

  const WorkflowStepperCard({
    super.key,
    required this.heading,
    this.badgeText,
    required this.steps,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final completedCount = steps.where((s) => s.isCompleted).length;
    final hasRejected = steps.any((s) => s.isRejected);
    final ratio = steps.isNotEmpty
        ? (completedCount / steps.length).clamp(0.0, 1.0)
        : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    heading,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                ),
                if (badgeText != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: hasRejected
                          ? AppColors.statusRejectedBg
                          : AppColors.mint,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: hasRejected
                            ? AppColors.statusRejectedBorder
                            : AppColors.border,
                      ),
                    ),
                    child: Text(
                      badgeText!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: hasRejected
                            ? AppColors.statusRejectedText
                            : AppColors.forest,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: ratio),
              duration: Duration(milliseconds: reduceMotion ? 0 : 520),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: value,
                    minHeight: 5,
                    backgroundColor: AppColors.mint,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      hasRejected
                          ? AppColors.statusRejectedText
                          : AppColors.growth,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            ...List.generate(steps.length, (i) {
              final step = steps[i];
              final isLast = i == steps.length - 1;
              final Color circleBg;
              final Color circleFg;
              final Object iconData;

              if (step.isRejected) {
                circleBg = AppColors.statusRejectedBg;
                circleFg = AppColors.statusRejectedText;
                iconData = PhosphorIconsBold.xCircle;
              } else if (step.isCompleted) {
                circleBg = AppColors.forest;
                circleFg = AppColors.growth;
                iconData = PhosphorIconsFill.checkCircle;
              } else if (step.isActive) {
                circleBg = AppColors.mint;
                circleFg = AppColors.forest;
                iconData = PhosphorIconsDuotone.clockCountdown;
              } else {
                circleBg = AppColors.surfaceRaised;
                circleFg = AppColors.textMuted;
                iconData = PhosphorIconsRegular.circle;
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 26,
                        height: 26,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: circleBg,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: step.isActive
                                ? AppColors.forest
                                : (step.isRejected
                                    ? AppColors.statusRejectedBorder
                                    : Colors.transparent),
                          ),
                        ),
                        child: PhosphorIcon(
                          iconData,
                          size: 15,
                          color: circleFg,
                        ),
                      ),
                      if (!isLast)
                        Container(
                          width: 2,
                          height: 20,
                          color: step.isCompleted
                              ? AppColors.growth
                              : AppColors.border,
                        ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            step.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: (step.isCompleted || step.isActive)
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: step.isRejected
                                  ? AppColors.statusRejectedText
                                  : (step.isCompleted || step.isActive)
                                      ? AppColors.forest
                                      : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            step.subtitle,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}
