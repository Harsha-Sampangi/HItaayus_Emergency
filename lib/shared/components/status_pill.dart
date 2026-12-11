import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';

enum StatusPillTone { teal, blue, neutral, success, warning, emergency }

/// Accessible compact status or category pill badge.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    this.tone = StatusPillTone.teal,
    this.icon,
  });

  final String label;
  final StatusPillTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      StatusPillTone.teal => (
        AppColors.primaryTealSoft,
        AppColors.primaryTealDark,
      ),
      StatusPillTone.blue => (
        AppColors.medicalBlueSoft,
        AppColors.medicalBlueDark,
      ),
      StatusPillTone.neutral => (
        AppColors.surfaceMuted,
        AppColors.textSecondary,
      ),
      StatusPillTone.success => (AppColors.successSoft, AppColors.success),
      StatusPillTone.warning => (AppColors.warningSoft, AppColors.warning),
      StatusPillTone.emergency => (
        AppColors.emergencySoft,
        AppColors.emergency,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs + 2,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: AppSpacing.xxs + 2),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg),
          ),
        ],
      ),
    );
  }
}
