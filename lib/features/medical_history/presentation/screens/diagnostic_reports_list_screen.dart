import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/diagnostic_report.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/features/medical_history/presentation/forms/diagnostic_report_form_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/screens/diagnostic_report_detail_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/widgets/medical_record_shared_widgets.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';

/// Chronological list and CRUD workspace for diagnostic reports.
class DiagnosticReportsListScreen extends ConsumerWidget {
  const DiagnosticReportsListScreen({super.key});

  Future<void> _openForm(
    BuildContext context,
    String patientId, {
    DiagnosticReport? existing,
  }) async {
    await Navigator.of(context).push<DiagnosticReport>(
      MaterialPageRoute(
        builder: (_) => DiagnosticReportFormScreen(
          patientId: patientId,
          existing: existing,
        ),
      ),
    );
  }

  Future<void> _openDetail(
    BuildContext context,
    DiagnosticReport record,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => DiagnosticReportDetailScreen(reportId: record.id),
      ),
    );
  }

  Future<void> _deleteReport(
    BuildContext context,
    WidgetRef ref,
    DiagnosticReport item,
  ) async {
    final confirmed = await showDeleteRecordConfirmation(
      context,
      title: 'Delete Diagnostic Report?',
      message:
          'Remove "${item.title}" and any locally attached diagnostic document?',
    );
    if (!confirmed) return;
    await ref
        .read(medicalHistoryActionsProvider)
        .deleteDiagnosticReport(patientId: item.patientId, record: item);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientAsync = ref.watch(activePatientProvider);

    return patientAsync.when(
      data: (patient) {
        if (patient == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Diagnostic Reports')),
            body: const ResponsiveScaffoldBody(
              child: AppEmptyState(
                title: 'No Active Patient',
                description: 'Select or register a patient profile first.',
              ),
            ),
          );
        }

        final reportsAsync = ref.watch(
          diagnosticReportsForPatientProvider(patient.id),
        );

        return Scaffold(
          appBar: AppBar(title: const Text('Diagnostic Reports')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openForm(context, patient.id),
            backgroundColor: context.appColors.accent,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Report'),
          ),
          body: ResponsiveScaffoldBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PrototypeBanner(
                  message: 'Diagnostic reports ordered chronologically. Attached PDFs and images persist in local app storage.',
                ),
                const SizedBox(height: AppSpacing.lg),
                reportsAsync.when(
                  data: (items) {
                    if (items.isEmpty) {
                      return AppEmptyState(
                        icon: Icons.science_outlined,
                        title: 'No Diagnostic Reports Stored',
                        description:
                            'Upload lab results or imaging reports for ${patient.fullName}.',
                        actionLabel: 'Add Report',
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
                                      tooltip: 'Edit Report',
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
                                      tooltip: 'Delete Report',
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                        color: context.appColors.textSecondary,
                                      ),
                                      onPressed: () =>
                                          _deleteReport(context, ref, item),
                                    ),
                                  ],
                                ),
                                Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  children: [
                                    StatusPill(
                                      label: item.category,
                                      tone: StatusPillTone.blue,
                                    ),
                                    StatusPill(
                                      label: DateFormatter.formatShortDate(
                                        item.reportDate,
                                      ),
                                      tone: StatusPillTone.neutral,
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
                                  item.facilityName.isEmpty
                                      ? 'Facility not specified'
                                      : item.facilityName,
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
                    message: 'Loading diagnostic reports...',
                  ),
                  error: (e, _) => AppErrorState(
                    title: 'Could Not Load Reports',
                    description: '$e',
                    onRetry: () => ref.invalidate(
                      diagnosticReportsForPatientProvider(patient.id),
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
