import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/utils/input_validators.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/patient_profile.dart';
import 'package:hitaayus/shared/components/liquid_glass.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/section_header.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';
import 'package:hitaayus/shared/widgets/patient_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// Simulated local patient entry and multi-profile switcher screen.
class PatientAuthScreen extends ConsumerWidget {
  const PatientAuthScreen({super.key});

  Future<void> _selectProfile(
    BuildContext context,
    WidgetRef ref,
    PatientProfile patient,
  ) async {
    await ref
        .read(activePatientIdProvider.notifier)
        .setActivePatientId(patient.id);
    if (!context.mounted) return;
    context.go(AppRoutes.patientDashboard);
  }

  Future<void> _confirmDeleteProfile(
    BuildContext context,
    WidgetRef ref,
    PatientProfile patient,
  ) async {
    final colors = context.appColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Patient Profile?'),
        content: Text(
          'This removes ${patient.fullName} (${patient.hitaayusId}) and their emergency contacts from local Hive CE storage.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: colors.critical),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await ref.read(patientsProvider.notifier).deletePatient(patient.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Deleted profile for ${patient.fullName}.')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientsAsync = ref.watch(patientsProvider);
    final activeId = ref.watch(activePatientIdProvider);
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Patient Access'),
        leading: IconButton(
          tooltip: 'Back to Role Selection',
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.go(AppRoutes.roleSelection),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => context.go(AppRoutes.roleSelection),
            icon: const Icon(CupertinoIcons.arrow_right_arrow_left, size: 17),
            label: const Text('Switch Role'),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: ResponsiveScaffoldBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                StatusPill(
                  label: 'Simulated Local Entry',
                  tone: StatusPillTone.blue,
                  icon: CupertinoIcons.checkmark_shield,
                ),
                StatusPill(
                  label: 'No OTP / Offline',
                  tone: StatusPillTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const PrototypeBanner(
              message: 'Demo Mode: Patient entry is simulated locally with no OTP, password, or cloud authentication. Select an existing profile or register a new one.',
            ),
            const SizedBox(height: AppSpacing.lg),
            LiquidGlassContainer(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 340;
                  final actionBtn = ElevatedButton(
                    onPressed: () =>
                        context.push(AppRoutes.patientRegistration),
                    child: const Text('Register'),
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: colors.accent,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusSm,
                              ),
                            ),
                            child: const Icon(
                              CupertinoIcons.person_add,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'New to Hitaayus?',
                                  style: textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Create a new local patient profile with a unique Hitaayus ID.',
                                  style: textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          if (!compact) ...[
                            const SizedBox(width: AppSpacing.sm),
                            actionBtn,
                          ],
                        ],
                      ),
                      if (compact) ...[
                        const SizedBox(height: AppSpacing.sm),
                        actionBtn,
                      ],
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
              title: 'Existing Local Patient Profiles',
              subtitle:
                  'Tap a profile to open your Apple Health-style overview',
            ),
            const SizedBox(height: AppSpacing.md),
            patientsAsync.when(
              data: (patients) {
                if (patients.isEmpty) {
                  return AppEmptyState(
                    icon: CupertinoIcons.person_2,
                    title: 'No Patient Profiles Stored',
                    description: 'All local profiles were removed or none exist yet. Register a new patient profile to get started.',
                    actionLabel: 'Register New Patient',
                    onAction: () => context.push(AppRoutes.patientRegistration),
                  );
                }

                return Column(
                  children: [
                    for (final patient in patients) ...[
                      _PatientProfilePickerCard(
                        patient: patient,
                        isActive:
                            patient.id == activeId ||
                            (activeId == null && patient == patients.first),
                        onTap: () => _selectProfile(context, ref, patient),
                        onDelete: () =>
                            _confirmDeleteProfile(context, ref, patient),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                );
              },
              loading: () => const AppLoadingState(
                message: 'Loading local patient profiles...',
              ),
              error: (error, _) => AppErrorState(
                title: 'Could Not Load Patient Profiles',
                description: '$error',
                onRetry: () => ref.invalidate(patientsProvider),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PatientProfilePickerCard extends StatelessWidget {
  const _PatientProfilePickerCard({
    required this.patient,
    required this.isActive,
    required this.onTap,
    required this.onDelete,
  });

  final PatientProfile patient;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final age = InputValidators.calculateAge(patient.dateOfBirth);

    return SurfaceCard(
      borderColor: isActive ? colors.accent : colors.border,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          PatientAvatar(
            fullName: patient.fullName,
            avatarPath: patient.avatarPath,
            bloodGroup: patient.bloodGroup,
            radius: 26,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(patient.fullName, style: textTheme.titleMedium),
                    if (isActive)
                      const StatusPill(
                        label: 'Active',
                        tone: StatusPillTone.blue,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'ID: ${patient.hitaayusId}',
                  style: textTheme.labelMedium?.copyWith(color: colors.accent),
                ),
                const SizedBox(height: 2),
                Text(
                  '${patient.bloodGroup} • $age yrs • DOB ${DateFormatter.formatShortDate(patient.dateOfBirth)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Delete ${patient.fullName}',
            icon: Icon(
              CupertinoIcons.trash,
              size: 19,
              color: colors.textSecondary,
            ),
            onPressed: onDelete,
          ),
          Icon(
            CupertinoIcons.chevron_right,
            size: 18,
            color: colors.textSecondary,
          ),
        ],
      ),
    );
  }
}
