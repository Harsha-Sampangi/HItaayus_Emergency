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

/// Placeholder dashboard for the Patient role demonstrating local Hive CE wiring.
class PatientDashboardScreen extends ConsumerWidget {
  const PatientDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activePatientAsync = ref.watch(activePatientProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Patient Dashboard'),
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
                  label: 'Patient Mode',
                  tone: StatusPillTone.teal,
                  icon: Icons.person_outline_rounded,
                ),
                SizedBox(width: AppSpacing.xs),
                StatusPill(
                  label: 'Milestone 01 Foundation',
                  tone: StatusPillTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const PrototypeBanner(),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
              title: 'Active Local Profile',
              subtitle: 'Loaded from Hive CE persistent storage',
            ),
            const SizedBox(height: AppSpacing.sm),
            activePatientAsync.when(
              data: (patient) {
                if (patient == null) {
                  return AppEmptyState(
                    title: 'No Patient Profile Found',
                    description: 'Create or select a local patient profile in Milestone 02.',
                    actionLabel: 'Open Auth Simulation',
                    onAction: () => context.push(AppRoutes.patientAuth),
                  );
                }
                return SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.primaryTealSoft,
                            child: Text(
                              patient.bloodGroup,
                              style: textTheme.titleSmall?.copyWith(
                                color: AppColors.primaryTealDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  patient.fullName,
                                  style: textTheme.titleLarge,
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  'DOB: ${DateFormatter.formatShortDate(patient.dateOfBirth)} • ${patient.gender}',
                                  style: textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Divider(),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Opaque Emergency Token: ${patient.emergencyTokenId}',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                );
              },
              loading: () => const AppLoadingState(
                message: 'Reading patient profile from Hive CE...',
              ),
              error: (error, _) => AppErrorState(
                title: 'Unable to Read Patient Profile',
                description: '$error',
                onRetry: () => ref.invalidate(activePatientProvider),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
              title: 'Patient Modules',
              subtitle:
                  'Routes configured for upcoming implementation milestones',
            ),
            const SizedBox(height: AppSpacing.sm),
            _ModuleNavTile(
              icon: Icons.badge_outlined,
              title: 'Patient Profile',
              subtitle: 'Demographics, blood group, and emergency contacts',
              onTap: () => context.push(AppRoutes.patientProfile),
            ),
            const SizedBox(height: AppSpacing.sm),
            _ModuleNavTile(
              icon: Icons.medical_information_outlined,
              title: 'Medical History',
              subtitle:
                  'Conditions, allergies, medications, surgeries, and reports',
              onTap: () => context.push(AppRoutes.medicalHistory),
            ),
            const SizedBox(height: AppSpacing.sm),
            _ModuleNavTile(
              icon: Icons.qr_code_2_rounded,
              title: 'Emergency Profile & QR',
              subtitle:
                  'Opaque emergency token QR and field-level consent flags',
              onTap: () => context.push(AppRoutes.emergencyProfile),
            ),
            const SizedBox(height: AppSpacing.sm),
            _ModuleNavTile(
              icon: Icons.login_rounded,
              title: 'Patient Authentication Simulation',
              subtitle: 'Local registration and profile switching simulation',
              onTap: () => context.push(AppRoutes.patientAuth),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleNavTile extends StatelessWidget {
  const _ModuleNavTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.medicalBlueSoft,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(icon, color: AppColors.medicalBlueDark, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(subtitle, style: textTheme.bodySmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}
