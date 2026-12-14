import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/prescription_record.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/features/medical_history/presentation/forms/prescription_form_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/screens/prescription_detail_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/widgets/medical_record_shared_widgets.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';

/// List and CRUD workspace for a patient's prescriptions.
class PrescriptionsListScreen extends ConsumerWidget {
  const PrescriptionsListScreen({super.key});

  Future<void> _openForm(
    BuildContext context,
    String patientId, {
    PrescriptionRecord? existing,
  }) async {
    await Navigator.of(context).push<PrescriptionRecord>(
      MaterialPageRoute(
        builder: (_) =>
            PrescriptionFormScreen(patientId: patientId, existing: existing),
      ),
    );
  }

  Future<void> _openDetail(
    BuildContext context,
    PrescriptionRecord record,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PrescriptionDetailScreen(prescriptionId: record.id),
      ),
    );
  }

  Future<void> _deletePrescription(
    BuildContext context,
    WidgetRef ref,
    PrescriptionRecord item,
  ) async {
    final confirmed = await showDeleteRecordConfirmation(
      context,
      title: 'Delete Prescription?',
      message:
          'Remove "${item.title}" and any locally attached prescription file?',
    );
    if (!confirmed) return;
    await ref
        .read(medicalHistoryActionsProvider)
        .deletePrescription(patientId: item.patientId, record: item);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientAsync = ref.watch(activePatientProvider);

    return patientAsync.when(
      data: (patient) {
        if (patient == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Prescriptions')),
            body: const ResponsiveScaffoldBody(
              child: AppEmptyState(
                title: 'No Active Patient',
                description: 'Select or register a patient profile first.',
              ),
            ),
          );
        }

        final prescriptionsAsync = ref.watch(
          prescriptionsForPatientProvider(patient.id),
        );

        return Scaffold(
          appBar: AppBar(title: const Text('Prescriptions')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openForm(context, patient.id),
            backgroundColor: context.appColors.accent,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Prescription'),
          ),
          body: ResponsiveScaffoldBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PrototypeBanner(
                  message: 'Attached prescription files are copied into persistent local app storage.',
                ),
                const SizedBox(height: AppSpacing.lg),
                prescriptionsAsync.when(
                  data: (items) {
                    if (items.isEmpty) {
                      return AppEmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'No Prescriptions Stored',
                        description:
                            'Add prescription details and attach PDFs or images for ${patient.fullName}.',
                        actionLabel: 'Add Prescription',
                        onAction: () => _openForm(context, patient.id),
                      );
                    }

                    return Column(
                      children: [
                        for (final item in items) ...[
                          SurfaceCard(
                            onTap: () => _openDetail(context, item),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Edit Prescription',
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
                                      tooltip: 'Delete Prescription',
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                        color: context.appColors.textSecondary,
                                      ),
                                      onPressed: () => _deletePrescription(
                                        context,
                                        ref,
                                        item,
                                      ),
                                    ),
                                  ],
                                ),
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  children: [
                                    StatusPill(
                                      label: DateFormatter.formatShortDate(
                                        item.issuedDate,
                                      ),
                                      tone: StatusPillTone.blue,
                                    ),
                                    if (item.localFilePath != null)
                                      StatusPill(
                                        label: item.attachmentType == 'image'
                                            ? 'Image Attached'
                                            : 'Document Attached',
                                        tone: StatusPillTone.teal,
                                        icon: Icons.attach_file_rounded,
                                      ),
                                    if (item.isSample) const SampleRecordPill(),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Prescriber: ${item.prescriberName}'
                                  '${item.facilityName != null ? ' • ${item.facilityName}' : ''}',
                                  style: Theme.of(context).textTheme.bodyMedium,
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
                  loading: () => const AppLoadingState(
                    message: 'Loading prescriptions...',
                  ),
                  error: (e, _) => AppErrorState(
                    title: 'Could Not Load Prescriptions',
                    description: '$e',
                    onRetry: () => ref.invalidate(
                      prescriptionsForPatientProvider(patient.id),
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
