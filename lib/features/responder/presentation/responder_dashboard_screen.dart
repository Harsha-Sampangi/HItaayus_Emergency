import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/utils/responsive.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/features/emergency/application/emergency_providers.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/section_header.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';
import 'package:material_ui/material_ui.dart';

/// Hybrid clinical dashboard for Emergency Responders:
/// prioritizes speed, high contrast, large touch targets, and minimal animation.
class ResponderDashboardScreen extends ConsumerWidget {
  const ResponderDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final responderAsync = ref.watch(activeResponderProvider);
    final logsAsync = ref.watch(auditLogsSummaryProvider);
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;
    final isWide = Responsive.isTabletOrLarger(context);

    final isCompact = MediaQuery.sizeOf(context).width < 460;
    final compactActionStyle = TextButton.styleFrom(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 8 : 12,
        vertical: 8,
      ),
      minimumSize: const Size(0, 44),
      tapTargetSize: MaterialTapTargetSize.padded,
      textStyle: Theme.of(context).textTheme.labelLarge
          ?.copyWith(fontSize: isCompact ? 13 : 14),
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: isCompact ? 12 : 16,
        title: const Text(
          'Responder Dashboard',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          TextButton.icon(
            style: compactActionStyle,
            onPressed: () => context.go(AppRoutes.responderAuth),
            icon: Icon(CupertinoIcons.person_2, size: isCompact ? 16 : 17),
            label: const Text('Accounts'),
          ),
          TextButton.icon(
            style: compactActionStyle,
            onPressed: () => context.go(AppRoutes.roleSelection),
            icon: Icon(
              CupertinoIcons.arrow_right_arrow_left,
              size: isCompact ? 16 : 17,
            ),
            label: const Text('Switch Role'),
          ),
          SizedBox(width: isCompact ? 4 : AppSpacing.xs),
        ],
      ),
      body: ResponsiveScaffoldBody(
        maxWidth: 980,
        child: responderAsync.when(
          data: (responder) {
            if (responder == null) {
              return AppEmptyState(
                icon: CupertinoIcons.shield_lefthalf_fill,
                title: 'No Active Responder Selected',
                description: 'Sign in with a simulated responder demo account to check verification status and scan patient QR tokens.',
                actionLabel: 'Open Responder Access',
                onAction: () => context.go(AppRoutes.responderAuth),
              );
            }

            final statusTone = switch (responder.verificationStatus) {
              ResponderVerificationStatus.approved => StatusPillTone.success,
              ResponderVerificationStatus.pending => StatusPillTone.warning,
              ResponderVerificationStatus.rejected => StatusPillTone.emergency,
            };

            final identityCard = SurfaceCard(
              padding: const EdgeInsets.all(AppSpacing.md),
              borderColor: responder.isApproved
                  ? colors.success.withValues(alpha: 0.45)
                  : colors.critical.withValues(alpha: 0.45),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: responder.isApproved
                              ? colors.successSoft
                              : colors.warningSoft,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusSm,
                          ),
                        ),
                        child: Icon(
                          responder.isApproved
                              ? CupertinoIcons.checkmark_shield_fill
                              : CupertinoIcons.shield_slash_fill,
                          color: responder.isApproved
                              ? colors.success
                              : colors.warning,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              responder.fullName,
                              style: textTheme.titleLarge,
                            ),
                            Text(
                              '${responder.roleTitle} • ${responder.organization}',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      StatusPill(
                        label: responder.verificationStatus.label,
                        tone: statusTone,
                      ),
                      StatusPill(
                        label: responder.badgeCode,
                        tone: StatusPillTone.neutral,
                      ),
                    ],
                  ),
                ],
              ),
            );

            final primaryActionPanel = !responder.isApproved
                ? SurfaceCard(
                    borderColor: colors.critical,
                    backgroundColor: colors.criticalSoft.withValues(
                      alpha: 0.45,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.lock_shield_fill,
                              color: colors.critical,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: Text(
                                'Emergency Access Restricted',
                                style: textTheme.titleMedium?.copyWith(
                                  color: colors.critical,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          responder.verificationStatus ==
                                  ResponderVerificationStatus.pending
                              ? 'Your simulated responder account is awaiting administrator approval. Only approved responders can scan or unlock emergency Medical IDs.'
                              : 'This simulated responder account was rejected by an administrator and cannot access patient emergency records.',
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () =>
                                  context.go(AppRoutes.adminDashboard),
                              icon: const Icon(
                                CupertinoIcons.slider_horizontal_3,
                                size: 17,
                              ),
                              label: const Text('Open Admin Review'),
                            ),
                            OutlinedButton(
                              onPressed: () =>
                                  context.go(AppRoutes.responderAuth),
                              child: const Text('Switch Responder Account'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                : SurfaceCard(
                    borderColor: colors.accent.withValues(alpha: 0.4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Emergency Patient Identification',
                          style: textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Scan a patient\'s opaque QR badge or enter an emergency token manually. Only patient-approved categories are disclosed.',
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(54),
                            ),
                            onPressed: () => context.push(AppRoutes.qrScanner),
                            icon: const Icon(
                              CupertinoIcons.qrcode_viewfinder,
                              size: 22,
                            ),
                            label: const Text(
                              'Scan Emergency QR / Token Lookup',
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(48),
                            ),
                            onPressed: () => context.push(AppRoutes.qrScanner),
                            icon: const Icon(CupertinoIcons.keyboard, size: 18),
                            label: const Text('Manual Token Lookup'),
                          ),
                        ),
                      ],
                    ),
                  );

            final activitySection = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader(
                  title: 'Recent Access Activity',
                  subtitle: 'Local audit trail recorded for this responder',
                ),
                const SizedBox(height: AppSpacing.sm),
                logsAsync.when(
                  data: (logs) {
                    final mine = logs
                        .where((l) => l.responderId == responder.id)
                        .take(5)
                        .toList();
                    if (mine.isEmpty) {
                      return SurfaceCard(
                        child: Text(
                          'No emergency lookup attempts recorded for ${responder.fullName} yet.',
                          style: textTheme.bodySmall,
                        ),
                      );
                    }

                    return SurfaceCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (int i = 0; i < mine.length; i++) ...[
                            Padding(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              child: Row(
                                children: [
                                  Icon(
                                    mine[i].wasGranted
                                        ? CupertinoIcons.checkmark_circle_fill
                                        : CupertinoIcons.xmark_circle_fill,
                                    color: mine[i].wasGranted
                                        ? colors.success
                                        : colors.critical,
                                    size: 20,
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${mine[i].accessMethod} • ${mine[i].tokenReference.isEmpty ? 'No token' : mine[i].tokenReference}',
                                          style: textTheme.titleSmall,
                                        ),
                                        Text(
                                          DateFormatter.formatDateTime(
                                            mine[i].accessedAt,
                                          ),
                                          style: textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  StatusPill(
                                    label: mine[i].wasGranted
                                        ? 'Granted'
                                        : 'Denied',
                                    tone: mine[i].wasGranted
                                        ? StatusPillTone.success
                                        : StatusPillTone.emergency,
                                  ),
                                ],
                              ),
                            ),
                            if (i < mine.length - 1) const Divider(height: 1),
                          ],
                        ],
                      ),
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, _) => const SizedBox.shrink(),
                ),
              ],
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PrototypeBanner(
                  message: 'Simulated Clinical Access Workspace • Permissions, token status, and responder verification are validated locally before displaying patient details.',
                ),
                const SizedBox(height: AppSpacing.lg),
                if (isWide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            identityCard,
                            const SizedBox(height: AppSpacing.md),
                            primaryActionPanel,
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(child: activitySection),
                    ],
                  )
                else ...[
                  identityCard,
                  const SizedBox(height: AppSpacing.lg),
                  primaryActionPanel,
                  const SizedBox(height: AppSpacing.xl),
                  activitySection,
                ],
              ],
            );
          },
          loading: () =>
              const AppLoadingState(message: 'Loading responder profile...'),
          error: (e, _) => AppErrorState(
            title: 'Responder Unavailable',
            description: '$e',
            onRetry: () => ref.invalidate(respondersListProvider),
          ),
        ),
      ),
    );
  }
}
