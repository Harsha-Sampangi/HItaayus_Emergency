import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/medical_condition.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/features/medical_history/presentation/forms/condition_form_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/widgets/medical_record_shared_widgets.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';

/// List and CRUD workspace for a patient's medical conditions.
class ConditionsListScreen extends ConsumerWidget {
  const ConditionsListScreen({super.key});

  Future<void> _openForm(
    BuildContext context,
    String patientId, {
    MedicalCondition? existing,
  }) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            ConditionFormScreen(patientId: patientId, existing: existing),
      ),
    );
  }

  Future<void> _deleteCondition(
    BuildContext context,
    WidgetRef ref,
    MedicalCondition condition,
  ) async {
    final confirmed = await showDeleteRecordConfirmation(
      context,
      title: 'Delete Condition?',
      message:
          'Remove "${condition.name}" from this patient\'s medical history?',
    );
    if (!confirmed) return;
    await ref
        .read(medicalHistoryActionsProvider)
        .deleteCondition(patientId: condition.patientId, id: condition.id);
  }

  void _openDetails(
    BuildContext context,
    WidgetRef ref,
    MedicalCondition item,
  ) {
    showRecordDetailSheet(
      context,
      title: item.name,
      badges: [
        StatusPill(
          label: item.status.label,
          tone: item.status == ConditionStatus.active
              ? StatusPillTone.teal
              : StatusPillTone.success,
        ),
        ClinicalSeverityPill.fromClinical(item.severity),
        if (item.isSample) const SampleRecordPill(),
      ],
      details: [
        RecordDetailField(
          label: 'Diagnosis Date',
          value: DateFormatter.formatShortDate(item.diagnosedDate),
        ),
        RecordDetailField(
          label: 'Diagnosing Doctor',
          value: item.diagnosingDoctor ?? 'Not specified',
        ),
        RecordDetailField(
          label: 'Notes',
          value: item.notes ?? 'No additional notes',
        ),
      ],
      onEdit: () => _openForm(context, item.patientId, existing: item),
      onDelete: () => _deleteCondition(context, ref, item),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientAsync = ref.watch(activePatientProvider);

    return patientAsync.when(
      data: (patient) {
        if (patient == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Medical Conditions')),
            body: const ResponsiveScaffoldBody(
              child: AppEmptyState(
                title: 'No Active Patient',
                description: 'Select or register a patient profile first.',
              ),
            ),
          );
        }

        final conditionsAsync = ref.watch(
          conditionsForPatientProvider(patient.id),
        );

        return Scaffold(
          appBar: AppBar(title: const Text('Medical Conditions')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openForm(context, patient.id),
            backgroundColor: context.appColors.accent,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Condition'),
          ),
          body: ResponsiveScaffoldBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PrototypeBanner(
                  message: 'Prototype record list only. Hitaayus does not diagnose conditions or recommend treatments.',
                ),
                const SizedBox(height: AppSpacing.lg),
                conditionsAsync.when(
                  data: (items) {
                    if (items.isEmpty) {
                      return AppEmptyState(
                        icon: Icons.monitor_heart_outlined,
                        title: 'No Conditions Recorded',
                        description:
                            'Record chronic or past medical conditions for ${patient.fullName}.',
                        actionLabel: 'Add Condition',
                        onAction: () => _openForm(context, patient.id),
                      );
                    }

                    return Column(
                      children: [
                        for (final item in items) ...[
                          SurfaceCard(
                            onTap: () => _openDetails(context, ref, item),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Edit Condition',
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 20,
                                      ),
                                      onPressed: () => _openForm(
                                        context,
                                        patient.id,
                                        existing: item,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Delete Condition',
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                        color: context.appColors.textSecondary,
                                      ),
                                      onPressed: () =>
                                          _deleteCondition(context, ref, item),
                                    ),
                                  ],
                                ),
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  children: [
                                    StatusPill(
                                      label: item.status.label,
                                      tone:
                                          item.status == ConditionStatus.active
                                          ? StatusPillTone.teal
                                          : StatusPillTone.success,
                                    ),
                                    ClinicalSeverityPill.fromClinical(
                                      item.severity,
                                    ),
                                    if (item.isSample) const SampleRecordPill(),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Diagnosed: ${DateFormatter.formatShortDate(item.diagnosedDate)}'
                                  '${item.diagnosingDoctor != null ? ' • ${item.diagnosingDoctor}' : ''}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if (item.notes != null) ...[
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    item.notes!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        const SizedBox(height: 64),
                      ],
                    );
                  },
                  loading: () =>
                      const AppLoadingState(message: 'Loading conditions...'),
                  error: (e, _) => AppErrorState(
                    title: 'Could Not Load Conditions',
                    description: '$e',
                    onRetry: () => ref.invalidate(
                      conditionsForPatientProvider(patient.id),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const Scaffold(body: AppLoadingState()),
      error: (e, _) => Scaffold(
        body: ResponsiveScaffoldBody(
          child: AppErrorState(title: 'Patient Unavailable', description: '$e'),
        ),
      ),
    );
  }
}
