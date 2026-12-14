import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/medication.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/features/medical_history/presentation/forms/medication_form_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/widgets/medical_record_shared_widgets.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';

enum MedicationFilter {
  all('All'),
  active('Active'),
  discontinued('Discontinued');

  const MedicationFilter(this.label);
  final String label;
}

/// List, filter, and CRUD workspace for a patient's medications.
class MedicationsListScreen extends ConsumerStatefulWidget {
  const MedicationsListScreen({super.key});

  @override
  ConsumerState<MedicationsListScreen> createState() =>
      _MedicationsListScreenState();
}

class _MedicationsListScreenState extends ConsumerState<MedicationsListScreen> {
  MedicationFilter _filter = MedicationFilter.all;

  Future<void> _openForm(String patientId, {Medication? existing}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            MedicationFormScreen(patientId: patientId, existing: existing),
      ),
    );
  }

  Future<void> _deleteMedication(Medication item) async {
    final confirmed = await showDeleteRecordConfirmation(
      context,
      title: 'Delete Medication?',
      message: 'Remove "${item.name}" from this patient\'s medication list?',
    );
    if (!confirmed) return;
    await ref
        .read(medicalHistoryActionsProvider)
        .deleteMedication(patientId: item.patientId, id: item.id);
  }

  void _openDetails(Medication item) {
    showRecordDetailSheet(
      context,
      title:
          '${item.name}${item.strength.isNotEmpty ? ' (${item.strength})' : ''}',
      badges: [
        StatusPill(
          label: item.isActive ? 'Active' : 'Discontinued',
          tone: item.isActive ? StatusPillTone.teal : StatusPillTone.neutral,
        ),
        if (item.isSample) const SampleRecordPill(),
      ],
      details: [
        RecordDetailField(label: 'Dosage', value: item.dosage),
        RecordDetailField(label: 'Frequency', value: item.frequency),
        RecordDetailField(
          label: 'Start Date',
          value: DateFormatter.formatShortDate(item.startDate),
        ),
        RecordDetailField(
          label: 'End Date',
          value: item.endDate != null
              ? DateFormatter.formatShortDate(item.endDate!)
              : 'Ongoing / Not specified',
        ),
        RecordDetailField(
          label: 'Prescribing Doctor',
          value: item.prescribedBy ?? 'Not specified',
        ),
        RecordDetailField(
          label: 'Notes',
          value: item.notes ?? 'No additional notes',
        ),
      ],
      onEdit: () => _openForm(item.patientId, existing: item),
      onDelete: () => _deleteMedication(item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final patientAsync = ref.watch(activePatientProvider);

    return patientAsync.when(
      data: (patient) {
        if (patient == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Medications')),
            body: const ResponsiveScaffoldBody(
              child: AppEmptyState(
                title: 'No Active Patient',
                description: 'Select or register a patient profile first.',
              ),
            ),
          );
        }

        final medsAsync = ref.watch(medicationsForPatientProvider(patient.id));

        return Scaffold(
          appBar: AppBar(title: const Text('Medications')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openForm(patient.id),
            backgroundColor: context.appColors.accent,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Medication'),
          ),
          body: ResponsiveScaffoldBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PrototypeBanner(
                  message: 'Prototype medication log. Reminder notifications are not active in this milestone.',
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  children: [
                    for (final filter in MedicationFilter.values)
                      ChoiceChip(
                        label: Text(filter.label),
                        selected: _filter == filter,
                        onSelected: (_) => setState(() => _filter = filter),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                medsAsync.when(
                  data: (items) {
                    final filtered = switch (_filter) {
                      MedicationFilter.all => items,
                      MedicationFilter.active =>
                        items.where((m) => m.isActive).toList(),
                      MedicationFilter.discontinued =>
                        items.where((m) => !m.isActive).toList(),
                    };

                    if (filtered.isEmpty) {
                      return AppEmptyState(
                        icon: Icons.medication_outlined,
                        title: items.isEmpty
                            ? 'No Medications Recorded'
                            : 'No ${_filter.label} Medications',
                        description: items.isEmpty
                            ? 'Add current or past medications for ${patient.fullName}.'
                            : 'Switch filters or add a new medication record.',
                        actionLabel: 'Add Medication',
                        onAction: () => _openForm(patient.id),
                      );
                    }

                    return Column(
                      children: [
                        for (final item in filtered) ...[
                          SurfaceCard(
                            onTap: () => _openDetails(item),
                            borderColor: item.isActive
                                ? context.appColors.accent.withValues(
                                    alpha: 0.45,
                                  )
                                : context.appColors.border,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${item.name}${item.strength.isNotEmpty ? ' • ${item.strength}' : ''}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Edit Medication',
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 20,
                                      ),
                                      onPressed: () =>
                                          _openForm(patient.id, existing: item),
                                    ),
                                    IconButton(
                                      tooltip: 'Delete Medication',
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                        color: context.appColors.textSecondary,
                                      ),
                                      onPressed: () => _deleteMedication(item),
                                    ),
                                  ],
                                ),
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  children: [
                                    StatusPill(
                                      label: item.isActive
                                          ? 'Active'
                                          : 'Discontinued',
                                      tone: item.isActive
                                          ? StatusPillTone.blue
                                          : StatusPillTone.neutral,
                                    ),
                                    if (item.isSample) const SampleRecordPill(),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  '${item.dosage} • ${item.frequency}',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: context.appColors.textPrimary,
                                      ),
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  'Started ${DateFormatter.formatShortDate(item.startDate)}'
                                  '${item.endDate != null ? ' • Ended ${DateFormatter.formatShortDate(item.endDate!)}' : ''}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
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
                      const AppLoadingState(message: 'Loading medications...'),
                  error: (e, _) => AppErrorState(
                    title: 'Could Not Load Medications',
                    description: '$e',
                    onRetry: () => ref.invalidate(
                      medicationsForPatientProvider(patient.id),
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
