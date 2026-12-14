import 'package:cupertino_ui/cupertino_ui.dart' as cupertino;
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';

/// Reusable structured placeholder screen for routes scheduled in later milestones.
class PlaceholderFeatureScreen extends StatelessWidget {
  const PlaceholderFeatureScreen({
    super.key,
    required this.title,
    required this.moduleLabel,
    required this.summary,
    required this.plannedCapabilities,
    required this.icon,
    this.milestoneLabel = 'Milestone 02+',
    this.fallbackRoute = '/role-selection',
    this.fallbackLabel = 'Back to Role Selection',
  });

  final String title;
  final String moduleLabel;
  final String summary;
  final List<String> plannedCapabilities;
  final IconData icon;
  final String milestoneLabel;
  final String fallbackRoute;
  final String fallbackLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(cupertino.CupertinoIcons.back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(fallbackRoute);
            }
          },
        ),
      ),
      body: ResponsiveScaffoldBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PrototypeBanner(),
            const SizedBox(height: AppSpacing.lg),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colors.accentSoft,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusSm,
                          ),
                        ),
                        child: Icon(icon, color: colors.accent),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: textTheme.titleLarge),
                            const SizedBox(height: AppSpacing.xxs),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: [
                                StatusPill(
                                  label: moduleLabel,
                                  tone: StatusPillTone.blue,
                                ),
                                StatusPill(
                                  label: milestoneLabel,
                                  tone: StatusPillTone.neutral,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(summary, style: textTheme.bodyMedium),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(),
                  const SizedBox(height: AppSpacing.md),
                  Text('Planned Scope', style: textTheme.titleSmall),
                  const SizedBox(height: AppSpacing.xs),
                  for (final item in plannedCapabilities) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Icon(
                              cupertino.CupertinoIcons.check_mark_circled,
                              size: 16,
                              color: colors.accent,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(item, style: textTheme.bodyMedium),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppEmptyState(
              icon: icon,
              title: 'Module Foundation Ready',
              description:
                  'Navigation, local Hive CE storage schema, and repository abstractions are prepared. Interactive UI for this screen begins in $milestoneLabel.',
              actionLabel: fallbackLabel,
              onAction: () => context.go(fallbackRoute),
            ),
          ],
        ),
      ),
    );
  }
}
