import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:material_ui/material_ui.dart';

/// Preview item displayed inside a [MedicalCategorySectionCard].
class CategoryPreviewItem {
  const CategoryPreviewItem({
    required this.title,
    required this.subtitle,
    this.trailingBadge,
    this.isHighlighted = false,
  });

  final String title;
  final String subtitle;
  final String? trailingBadge;
  final bool isHighlighted;
}

/// Apple Health-inspired section card summarizing one medical history category.
class MedicalCategorySectionCard extends StatelessWidget {
  const MedicalCategorySectionCard({
    super.key,
    required this.title,
    required this.emptyMessage,
    required this.icon,
    required this.count,
    required this.previews,
    required this.onAdd,
    required this.onViewAll,
    this.accentColor,
    this.accentSoftColor,
    this.alertBadge,
  });

  final String title;
  final String emptyMessage;
  final IconData icon;
  final int count;
  final List<CategoryPreviewItem> previews;
  final VoidCallback onAdd;
  final VoidCallback onViewAll;
  final Color? accentColor;
  final Color? accentSoftColor;
  final String? alertBadge;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final effectiveAccent = accentColor ?? colors.accent;
    final effectiveSoft = accentSoftColor ?? colors.accentSoft;

    return SurfaceCard(
      onTap: onViewAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: effectiveSoft,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Icon(icon, color: effectiveAccent, size: 20),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(title, style: textTheme.titleMedium),
                    StatusPill(
                      label: '$count',
                      tone: count > 0
                          ? StatusPillTone.blue
                          : StatusPillTone.neutral,
                    ),
                    if (alertBadge != null)
                      StatusPill(
                        label: alertBadge!,
                        tone: StatusPillTone.emergency,
                        icon: CupertinoIcons.exclamationmark_triangle_fill,
                      ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: onAdd,
                icon: const Icon(CupertinoIcons.add, size: 17),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          if (previews.isEmpty)
            Text(emptyMessage, style: textTheme.bodySmall)
          else
            Column(
              children: [
                for (final item in previews) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Row(
                      children: [
                        Icon(
                          item.isHighlighted
                              ? CupertinoIcons.exclamationmark_circle_fill
                              : CupertinoIcons.circle_fill,
                          size: item.isHighlighted ? 14 : 6,
                          color: item.isHighlighted
                              ? colors.critical
                              : colors.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                item.subtitle,
                                style: textTheme.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        if (item.trailingBadge != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          StatusPill(
                            label: item.trailingBadge!,
                            tone: item.isHighlighted
                                ? StatusPillTone.emergency
                                : StatusPillTone.neutral,
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          const SizedBox(height: AppSpacing.xxs),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  'Open $title',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelMedium?.copyWith(color: colors.accent),
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                CupertinoIcons.chevron_right,
                size: 16,
                color: colors.accent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
