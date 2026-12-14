import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/surgery_record.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/features/medical_history/presentation/forms/surgery_form_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/widgets/medical_record_shared_widgets.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';

/// Chronological list and CRUD workspace for surgical history.
class SurgeriesListScreen extends ConsumerWidget {
  const SurgeriesListScreen({super.key});

  Future<void> _openForm(
    BuildContext context,
    String patientId, {
    SurgeryRecord? existing,
  }) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            SurgeryFormScreen(patientId: patientId, existing: existing),
      ),
    );
  }

  Future<void> _deleteSurgery(
    BuildContext context,
    WidgetRef ref,
    SurgeryRecord item,
  ) async {
    final confirmed = await showDeleteRecordConfirmation(
      context,
      title: 'Delete Surgery Record?',
      message: 'Remove "${item.procedureName}" from surgical history?',
    );
    if (!confirmed) return;
    await ref
        .read(medicalHistoryActionsProvider)
        .deleteSurgery(patientId: item.patientId, id: item.id);
  }

  void _openDetails(BuildContext context, WidgetRef ref, SurgeryRecord item) {
    showRecordDetailSheet(
      context,
      title: item.procedureName,
      badges: [
        StatusPill(
          label: DateFormatter.formatShortDate(item.performedDate),
          tone: StatusPillTone.blue,
        ),
        if (item.isSample) const SampleRecordPill(),
      ],
      details: [
        RecordDetailField(
          label: 'Hospital / Facility',
          value: item.facilityName.isEmpty
              ? 'Not specified'
              : item.facilityName,
        ),
        RecordDetailField(
          label: 'Surgeon',
          value: item.surgeonName ?? 'Not specified',
        ),
        RecordDetailField(
          label: 'Notes',
          value: item.notes ?? 'No additional notes',
        ),
      ],
      onEdit: () => _openForm(context, item.patientId, existing: item),
      onDelete: () => _deleteSurgery(context, ref, item),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientAsync = ref.watch(activePatientProvider);

    return patientAsync.when(
      data: (patient) {
        if (patient == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Surgical History')),
            body: const ResponsiveScaffoldBody(
              child: AppEmptyState(
                title: 'No Active Patient',
                description: 'Select or register a patient profile first.',
              ),
            ),
          );
        }

        final surgeriesAsync = ref.watch(
          surgeriesForPatientProvider(patient.id),
        );

        return Scaffold(
          appBar: AppBar(title: const Text('Surgical History')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openForm(context, patient.id),
            backgroundColor: context.appColors.accent,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Surgery'),
          ),
          body: ResponsiveScaffoldBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PrototypeBanner(
                  message: 'Surgical procedures ordered chronologically (most recent first).',
                ),
                const SizedBox(height: AppSpacing.lg),
                surgeriesAsync.when(
                  data: (items) {
                    if (items.isEmpty) {
                      return AppEmptyState(
                        icon: Icons.local_hospital_outlined,
                        title: 'No Surgical History Recorded',
                        description:
                            'Add previous surgeries or procedures for ${patient.fullName}.',
                        actionLabel: 'Add Surgery',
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
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.procedureName,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Edit Surgery',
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
                                      tooltip: 'Delete Surgery',
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                        color: context.appColors.textSecondary,
                                      ),
                                      onPressed: () =>
                                          _deleteSurgery(context, ref, item),
                                    ),
                                  ],
                                ),
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  children: [
                                    StatusPill(
                                      label: DateFormatter.formatShortDate(
                                        item.performedDate,
                                      ),
                                      tone: StatusPillTone.blue,
                                    ),
                                    if (item.isSample) const SampleRecordPill(),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  item.facilityName.isEmpty
                                      ? 'Facility not specified'
                                      : item.facilityName,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                if (item.surgeonName != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Surgeon: ${item.surgeonName}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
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
                  loading: () => const AppLoadingState(
                    message: 'Loading surgical history...',
                  ),
                  error: (e, _) => AppErrorState(
                    title: 'Could Not Load Surgeries',
                    description: '$e',
                    onRetry: () =>
                        ref.invalidate(surgeriesForPatientProvider(patient.id)),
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
