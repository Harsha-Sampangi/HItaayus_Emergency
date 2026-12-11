import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/section_header.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';

/// Placeholder dashboard for the Administrator role.
class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logsAsync = ref.watch(auditLogsSummaryProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Administrator Dashboard'),
        actions: [
          TextButton.icon(
            onPressed: () => context.go(AppRoutes.roleSelection),
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: const Text('Switch Role'),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: ResponsiveScaffoldBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                StatusPill(
                  label: 'Admin Mode',
                  tone: StatusPillTone.neutral,
                  icon: Icons.admin_panel_settings_outlined,
                ),
                SizedBox(width: AppSpacing.xs),
                StatusPill(
                  label: 'Milestone 01 Foundation',
                  tone: StatusPillTone.teal,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const PrototypeBanner(),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
              title: 'Local Emergency Access Audit Logs',
              subtitle: 'Seeded and persisted via Hive CE AuditLogRepository',
            ),
            const SizedBox(height: AppSpacing.sm),
            logsAsync.when(
              data: (logs) {
                if (logs.isEmpty) {
                  return const AppEmptyState(
                    title: 'No Audit Logs Recorded',
                    description: 'Emergency access audit entries will appear here once responders resolve emergency tokens.',
                  );
                }
                final latest = logs.first;
                return SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.primaryTealSoft,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusSm,
                              ),
                            ),
                            child: const Icon(
                              Icons.fact_check_outlined,
                              color: AppColors.primaryTealDark,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${logs.length} Recorded Event${logs.length == 1 ? '' : 's'}',
                                  style: textTheme.titleMedium,
                                ),
                                Text(
                                  'Latest: ${latest.responderName} • ${DateFormatter.formatDateTime(latest.accessedAt)}',
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          StatusPill(
                            label: latest.wasGranted ? 'Granted' : 'Denied',
                            tone: latest.wasGranted
                                ? StatusPillTone.success
                                : StatusPillTone.warning,
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
              loading: () => const AppLoadingState(
                message: 'Loading audit logs from Hive CE...',
              ),
              error: (error, _) => AppErrorState(
                title: 'Unable to Load Audit Logs',
                description: '$error',
                onRetry: () => ref.invalidate(auditLogsSummaryProvider),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Planned Admin Capabilities',
                    style: textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Future milestones will add full responder registry management, searchable audit logs, and local demo dataset reset tools.',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
