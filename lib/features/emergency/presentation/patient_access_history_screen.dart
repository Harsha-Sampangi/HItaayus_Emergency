import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/features/emergency/application/emergency_providers.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';

/// Displays local emergency access audit history for the active patient.
class PatientAccessHistoryScreen extends ConsumerWidget {
  const PatientAccessHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientAsync = ref.watch(activePatientProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Emergency Access History')),
      body: ResponsiveScaffoldBody(
        child: patientAsync.when(
          data: (patient) {
            if (patient == null) {
              return const AppEmptyState(
                title: 'No Active Patient',
                description: 'Select a patient profile first.',
              );
            }

            final logsAsync = ref.watch(
              patientAccessHistoryProvider(patient.id),
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PrototypeBanner(
                  message:
                      'Showing local emergency access events recorded for ${patient.fullName} (${patient.hitaayusId}).',
                ),
                const SizedBox(height: AppSpacing.lg),
                logsAsync.when(
                  data: (logs) {
                    if (logs.isEmpty) {
                      return const AppEmptyState(
                        icon: Icons.history_rounded,
                        title: 'No Emergency Access Events',
                        description: 'Responder lookups and denied attempts for this profile will appear here.',
                      );
                    }

                    return Column(
                      children: [
                        for (final log in logs) ...[
                          SurfaceCard(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        log.responderName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                    ),
                                    StatusPill(
                                      label: log.wasGranted
                                          ? 'Granted'
                                          : 'Denied',
                                      tone: log.wasGranted
                                          ? StatusPillTone.success
                                          : StatusPillTone.emergency,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  '${log.accessMethod} • ${DateFormatter.formatDateTime(log.accessedAt)}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if (log.tokenReference.isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    'Token: ${log.tokenReference}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                                const SizedBox(height: AppSpacing.xs),
                                if (log.wasGranted)
                                  Text(
                                    'Categories granted: ${log.categoriesGranted.isEmpty ? 'None' : log.categoriesGranted.join(', ')}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium,
                                  )
                                else if (log.denialReason != null)
                                  Text(
                                    'Reason: ${log.denialReason}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                      ],
                    );
                  },
                  loading: () => const AppLoadingState(
                    message: 'Loading access history...',
                  ),
                  error: (e, _) => AppErrorState(
                    title: 'Could Not Load History',
                    description: '$e',
                    onRetry: () => ref.invalidate(
                      patientAccessHistoryProvider(patient.id),
                    ),
                  ),
                ),
              ],
            );
          },
          loading: () => const AppLoadingState(),
          error: (e, _) =>
              AppErrorState(title: 'Patient Unavailable', description: '$e'),
        ),
      ),
    );
  }
}
