import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/features/medical_history/presentation/forms/allergy_form_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/forms/condition_form_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/forms/diagnostic_report_form_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/forms/medication_form_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/forms/prescription_form_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/forms/surgery_form_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/widgets/medical_category_section_card.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/section_header.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';
import 'package:hitaayus/shared/widgets/patient_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// Route wrapper displaying [MedicalHistoryBody] on `/patient/medical-history`.
class MedicalHistoryScreen extends ConsumerWidget {
  const MedicalHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Medical History'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(CupertinoIcons.back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.patientDashboard);
            }
          },
        ),
        actions: [
          TextButton.icon(
            onPressed: () => context.push(AppRoutes.patientAuth),
            icon: const Icon(CupertinoIcons.person_2, size: 17),
            label: const Text('Switch'),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: const ResponsiveScaffoldBody(child: MedicalHistoryBody()),
    );
  }
}

/// Patient-isolated Medical History Management dashboard body shared between
/// the Patient Medical History tab and `/patient/medical-history`.
class MedicalHistoryBody extends ConsumerWidget {
  const MedicalHistoryBody({super.key});

  Future<void> _pushForm(BuildContext context, Widget form) async {
    await Navigator.of(context)
        .push<dynamic>(MaterialPageRoute(builder: (_) => form));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activePatientAsync = ref.watch(activePatientProvider);

    return activePatientAsync.when(
      data: (patient) {
        if (patient == null) {
          return AppEmptyState(
            icon: CupertinoIcons.person_crop_circle_badge_exclam,
            title: 'No Active Patient Profile',
            description: 'Select or register a patient profile to manage their medical history.',
            actionLabel: 'Register New Patient',
            onAction: () => context.go(AppRoutes.patientRegistration),
          );
        }

        final summaryAsync = ref.watch(
          medicalHistorySummaryForPatientProvider(patient.id),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PrototypeBanner(
              message: 'Demo Medical History Workspace • Records belong strictly to the selected local patient profile. Not for clinical diagnosis.',
            ),
            const SizedBox(height: AppSpacing.md),
            _PatientHeaderCard(patient: patient),
            const SizedBox(height: AppSpacing.xl),
            summaryAsync.when(
              data: (summary) => _DashboardContent(
                patient: patient,
                summary: summary,
                onPushForm: (form) => _pushForm(context, form),
              ),
              loading: () => const AppLoadingState(
                message: 'Loading medical history summary...',
              ),
              error: (error, _) => AppErrorState(
                title: 'Could Not Load Medical History',
                description: '$error',
                onRetry: () => ref.invalidate(
                  medicalHistorySummaryForPatientProvider(patient.id),
                ),
              ),
            ),
          ],
        );
      },
      loading: () =>
          const AppLoadingState(message: 'Loading active patient...'),
      error: (error, _) => AppErrorState(
        title: 'Patient Unavailable',
        description: '$error',
        onRetry: () => ref.invalidate(patientsProvider),
      ),
    );
  }
}

class _PatientHeaderCard extends StatelessWidget {
  const _PatientHeaderCard({required this.patient});

  final PatientProfile patient;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          PatientAvatar(
            fullName: patient.fullName,
            avatarPath: patient.avatarPath,
            bloodGroup: patient.bloodGroup,
            radius: 24,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(patient.fullName, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  children: [
                    StatusPill(
                      label: patient.hitaayusId,
                      tone: StatusPillTone.blue,
                    ),
                    StatusPill(
                      label: 'Blood ${patient.bloodGroup}',
                      tone: StatusPillTone.emergency,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.patient,
    required this.summary,
    required this.onPushForm,
  });

  final PatientProfile patient;
  final MedicalHistorySummary summary;
  final Future<void> Function(Widget form) onPushForm;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Medical History Summary',
          subtitle: 'Counts scoped strictly to this patient profile',
        ),
        const SizedBox(height: AppSpacing.sm),
        _SummaryMetricsGrid(summary: summary),
        const SizedBox(height: AppSpacing.xl),
        const SectionHeader(
          title: 'Record Categories',
          subtitle: 'Tap any section to view all entries or add a new record',
        ),
        const SizedBox(height: AppSpacing.md),
        MedicalCategorySectionCard(
          title: 'Conditions',
          icon: CupertinoIcons.heart_fill,
          accentColor: colors.accent,
          accentSoftColor: colors.accentSoft,
          count: summary.conditions.length,
          emptyMessage: 'No medical conditions recorded for this patient yet.',
          previews: summary.conditions
              .take(2)
              .map(
                (c) => CategoryPreviewItem(
                  title: c.name,
                  subtitle:
                      '${c.status.label} • ${c.severity.label} • ${DateFormatter.formatShortDate(c.diagnosedDate)}',
                  trailingBadge: c.isSample ? 'Sample' : c.status.label,
                ),
              )
              .toList(),
          onAdd: () => onPushForm(ConditionFormScreen(patientId: patient.id)),
          onViewAll: () => context.push(AppRoutes.medicalConditions),
        ),
        const SizedBox(height: AppSpacing.md),
        MedicalCategorySectionCard(
          title: 'Allergies',
          icon: CupertinoIcons.exclamationmark_triangle_fill,
          accentColor: summary.severeAllergiesCount > 0
              ? colors.critical
              : colors.warning,
          accentSoftColor: summary.severeAllergiesCount > 0
              ? colors.criticalSoft
              : colors.warningSoft,
          count: summary.allergies.length,
          alertBadge: summary.severeAllergiesCount > 0
              ? '${summary.severeAllergiesCount} Severe'
              : null,
          emptyMessage: 'No allergies recorded for this patient yet.',
          previews: summary.allergies
              .take(2)
              .map(
                (a) => CategoryPreviewItem(
                  title: a.allergen,
                  subtitle: '${a.category.label} • ${a.reaction}',
                  trailingBadge: a.severity.label,
                  isHighlighted: a.severity == AllergySeverity.severe,
                ),
              )
              .toList(),
          onAdd: () => onPushForm(AllergyFormScreen(patientId: patient.id)),
          onViewAll: () => context.push(AppRoutes.medicalAllergies),
        ),
        const SizedBox(height: AppSpacing.md),
        MedicalCategorySectionCard(
          title: 'Medications',
          icon: CupertinoIcons.capsule_fill,
          accentColor: colors.success,
          accentSoftColor: colors.successSoft,
          count: summary.medications.length,
          emptyMessage: 'No active or discontinued medications recorded yet.',
          previews: summary.medications
              .take(2)
              .map(
                (m) => CategoryPreviewItem(
                  title:
                      '${m.name}${m.strength.isNotEmpty ? ' (${m.strength})' : ''}',
                  subtitle: '${m.dosage} • ${m.frequency}',
                  trailingBadge: m.isActive ? 'Active' : 'Discontinued',
                ),
              )
              .toList(),
          onAdd: () => onPushForm(MedicationFormScreen(patientId: patient.id)),
          onViewAll: () => context.push(AppRoutes.medicalMedications),
        ),
        const SizedBox(height: AppSpacing.md),
        MedicalCategorySectionCard(
          title: 'Surgeries',
          icon: CupertinoIcons.bandage_fill,
          accentColor: colors.accent,
          accentSoftColor: colors.accentSoft,
          count: summary.surgeries.length,
          emptyMessage: 'No previous surgical procedures recorded yet.',
          previews: summary.surgeries
              .take(2)
              .map(
                (s) => CategoryPreviewItem(
                  title: s.procedureName,
                  subtitle:
                      '${DateFormatter.formatShortDate(s.performedDate)} • ${s.facilityName}',
                  trailingBadge: s.isSample ? 'Sample' : null,
                ),
              )
              .toList(),
          onAdd: () => onPushForm(SurgeryFormScreen(patientId: patient.id)),
          onViewAll: () => context.push(AppRoutes.medicalSurgeries),
        ),
        const SizedBox(height: AppSpacing.md),
        MedicalCategorySectionCard(
          title: 'Prescriptions',
          icon: CupertinoIcons.doc_text_fill,
          accentColor: colors.accent,
          accentSoftColor: colors.accentSoft,
          count: summary.prescriptions.length,
          emptyMessage: 'No prescriptions or attached files stored yet.',
          previews: summary.prescriptions
              .take(2)
              .map(
                (p) => CategoryPreviewItem(
                  title: p.title,
                  subtitle:
                      '${p.prescriberName} • ${DateFormatter.formatShortDate(p.issuedDate)}',
                  trailingBadge: p.localFilePath != null ? 'File' : null,
                ),
              )
              .toList(),
          onAdd: () =>
              onPushForm(PrescriptionFormScreen(patientId: patient.id)),
          onViewAll: () => context.push(AppRoutes.medicalPrescriptions),
        ),
        const SizedBox(height: AppSpacing.md),
        MedicalCategorySectionCard(
          title: 'Diagnostic Reports',
          icon: CupertinoIcons.lab_flask_solid,
          accentColor: colors.accent,
          accentSoftColor: colors.accentSoft,
          count: summary.diagnosticReports.length,
          emptyMessage: 'No lab or imaging diagnostic reports stored yet.',
          previews: summary.diagnosticReports
              .take(2)
              .map(
                (r) => CategoryPreviewItem(
                  title: r.title,
                  subtitle:
                      '${r.category} • ${DateFormatter.formatShortDate(r.reportDate)}',
                  trailingBadge: r.localFilePath != null ? 'File' : null,
                ),
              )
              .toList(),
          onAdd: () =>
              onPushForm(DiagnosticReportFormScreen(patientId: patient.id)),
          onViewAll: () => context.push(AppRoutes.medicalReports),
        ),
      ],
    );
  }
}

class _SummaryMetricsGrid extends StatelessWidget {
  const _SummaryMetricsGrid({required this.summary});

  final MedicalHistorySummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final metrics = [
      ('Active Conditions', '${summary.activeConditionsCount}', colors.accent),
      (
        'Allergies',
        '${summary.allergies.length}',
        summary.severeAllergiesCount > 0 ? colors.critical : colors.warning,
      ),
      ('Active Meds', '${summary.activeMedicationsCount}', colors.success),
      ('Surgeries', '${summary.surgeries.length}', colors.textPrimary),
      ('Prescriptions', '${summary.prescriptions.length}', colors.textPrimary),
      ('Reports', '${summary.diagnosticReports.length}', colors.textPrimary),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 560 ? 3 : 2;
        final spacing = AppSpacing.sm;
        final itemWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final m in metrics)
              SizedBox(
                width: itemWidth,
                child: SurfaceCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.$2,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(color: m.$3),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        m.$1,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
