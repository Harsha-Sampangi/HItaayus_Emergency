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
import 'package:hitaayus/features/medical_history/presentation/widgets/document_preview_card.dart';
import 'package:hitaayus/features/medical_history/presentation/widgets/medical_record_shared_widgets.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';

/// Detail view for a single [DiagnosticReport] including attachment preview.
class DiagnosticReportDetailScreen extends ConsumerWidget {
  const DiagnosticReportDetailScreen({super.key, required this.reportId});

  final String reportId;

  Future<void> _edit(BuildContext context, DiagnosticReport record) async {
    await Navigator.of(context).push<DiagnosticReport>(
      MaterialPageRoute(
        builder: (_) => DiagnosticReportFormScreen(
          patientId: record.patientId,
          existing: record,
        ),
      ),
    );
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    DiagnosticReport record,
  ) async {
    final confirmed = await showDeleteRecordConfirmation(
      context,
      title: 'Delete Diagnostic Report?',
      message:
          'Delete "${record.title}" and remove its local document attachment?',
    );
    if (!confirmed) return;
    await ref
        .read(medicalHistoryActionsProvider)
        .deleteDiagnosticReport(patientId: record.patientId, record: record);
    if (!context.mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientAsync = ref.watch(activePatientProvider);

    return patientAsync.when(
      data: (patient) {
        if (patient == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Report Detail')),
            body: const ResponsiveScaffoldBody(
              child: AppEmptyState(
                title: 'No Active Patient',
                description: 'Select a patient profile first.',
              ),
            ),
          );
        }

        final listAsync = ref.watch(
          diagnosticReportsForPatientProvider(patient.id),
        );

        return listAsync.when(
          data: (items) {
            DiagnosticReport? record;
            for (final item in items) {
              if (item.id == reportId) {
                record = item;
                break;
              }
            }

            if (record == null) {
              return Scaffold(
                appBar: AppBar(title: const Text('Report Detail')),
                body: const ResponsiveScaffoldBody(
                  child: AppEmptyState(
                    title: 'Report Not Found',
                    description: 'This report may have been deleted or belongs to another patient.',
                  ),
                ),
              );
            }

            return Scaffold(
              appBar: AppBar(
                title: const Text('Report Detail'),
                actions: [
                  IconButton(
                    tooltip: 'Edit Report',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _edit(context, record!),
                  ),
                  IconButton(
                    tooltip: 'Delete Report',
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: context.appColors.critical,
                    ),
                    onPressed: () => _delete(context, ref, record!),
                  ),
                ],
              ),
              body: ResponsiveScaffoldBody(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            record.title,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Wrap(
                            spacing: AppSpacing.xs,
                            children: [
                              StatusPill(
                                label: record.category,
                                tone: StatusPillTone.blue,
                              ),
                              StatusPill(
                                label: DateFormatter.formatShortDate(
                                  record.reportDate,
                                ),
                                tone: StatusPillTone.neutral,
                              ),
                              if (record.isSample) const SampleRecordPill(),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          const Divider(),
                          const SizedBox(height: AppSpacing.md),
                          RecordDetailField(
                            label: 'Healthcare Facility',
                            value: record.facilityName.isEmpty
                                ? 'Not specified'
                                : record.facilityName,
                          ),
                          RecordDetailField(
                            label: 'Notes',
                            value: record.notes ?? 'No additional notes',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    DocumentPreviewCard(
                      localFilePath: record.localFilePath,
                      attachmentName: record.attachmentName,
                      attachmentType: record.attachmentType,
                    ),
                  ],
                ),
              ),
            );
          },
          loading: () => const Scaffold(body: AppLoadingState()),
          error: (e, _) => Scaffold(
            body: ResponsiveScaffoldBody(
              child: AppErrorState(title: 'Error', description: '$e'),
            ),
          ),
        );
      },
      loading: () => const Scaffold(body: AppLoadingState()),
      error: (e, _) => Scaffold(
        body: ResponsiveScaffoldBody(
          child: AppErrorState(title: 'Error', description: '$e'),
        ),
      ),
    );
  }
}
