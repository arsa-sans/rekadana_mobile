import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../constants/app_colors.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final config = _getStatusConfig(status);

    return Semantics(
      label: config.label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: config.backgroundColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: config.borderColor, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PhosphorIcon(config.icon, size: 14, color: config.textColor),
            const SizedBox(width: 5),
            Text(
              config.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: config.textColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  _BadgeConfig _getStatusConfig(String rawStatus) {
    switch (rawStatus.toLowerCase()) {
      case 'approved':
        return _BadgeConfig(
          label: 'Disetujui',
          icon: PhosphorIconsBold.checkCircle,
          textColor: AppColors.statusApprovedText,
          backgroundColor: AppColors.statusApprovedBg,
          borderColor: AppColors.statusApprovedBorder,
        );
      case 'submitted':
      case 'pending':
        return _BadgeConfig(
          label: 'Diajukan',
          icon: PhosphorIconsBold.clock,
          textColor: AppColors.statusSubmittedText,
          backgroundColor: AppColors.statusSubmittedBg,
          borderColor: AppColors.statusSubmittedBorder,
        );
      case 'rejected':
        return _BadgeConfig(
          label: 'Ditolak',
          icon: PhosphorIconsBold.xCircle,
          textColor: AppColors.statusRejectedText,
          backgroundColor: AppColors.statusRejectedBg,
          borderColor: AppColors.statusRejectedBorder,
        );
      case 'paid':
        return _BadgeConfig(
          label: 'Lunas',
          icon: PhosphorIconsFill.sealCheck,
          textColor: AppColors.statusPaidText,
          backgroundColor: AppColors.statusPaidBg,
          borderColor: AppColors.statusPaidBorder,
        );
      case 'partially_paid':
        return _BadgeConfig(
          label: 'Dibayar Sebagian',
          icon: PhosphorIconsBold.hourglass,
          textColor: AppColors.statusPartialText,
          backgroundColor: AppColors.statusPartialBg,
          borderColor: AppColors.statusPartialBorder,
        );
      case 'cancelled':
        return _BadgeConfig(
          label: 'Dibatalkan',
          icon: PhosphorIconsBold.prohibit,
          textColor: AppColors.statusCancelledText,
          backgroundColor: AppColors.statusCancelledBg,
          borderColor: AppColors.statusCancelledBorder,
        );
      case 'draft':
      default:
        return _BadgeConfig(
          label: 'Draf',
          icon: PhosphorIconsBold.notePencil,
          textColor: AppColors.statusDraftText,
          backgroundColor: AppColors.statusDraftBg,
          borderColor: AppColors.statusDraftBorder,
        );
    }
  }
}

class _BadgeConfig {
  final String label;
  final IconData icon;
  final Color textColor;
  final Color backgroundColor;
  final Color borderColor;

  _BadgeConfig({
    required this.label,
    required this.icon,
    required this.textColor,
    required this.backgroundColor,
    required this.borderColor,
  });
}
