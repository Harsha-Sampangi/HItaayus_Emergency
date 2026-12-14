import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/allergy.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/features/medical_history/presentation/forms/allergy_form_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/widgets/medical_record_shared_widgets.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';

/// List and CRUD workspace for a patient's allergies with severe highlights.
class AllergiesListScreen extends ConsumerWidget {
  const AllergiesListScreen({super.key});

  Future<void> _openForm(
    BuildContext context,
    String patientId, {
    Allergy? existing,
  }) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            AllergyFormScreen(patientId: patientId, existing: existing),
      ),
    );
  }

  Future<void> _deleteAllergy(
    BuildContext context,
    WidgetRef ref,
    Allergy allergy,
  ) async {
    final confirmed = await showDeleteRecordConfirmation(
      context,
      title: 'Delete Allergy?',
      message: 'Remove "${allergy.allergen}" from recorded allergies?',
    );
    if (!confirmed) return;
    await ref
        .read(medicalHistoryActionsProvider)
        .deleteAllergy(patientId: allergy.patientId, id: allergy.id);
  }

  void _openDetails(BuildContext context, WidgetRef ref, Allergy item) {
    showRecordDetailSheet(
      context,
      title: item.allergen,
      badges: [
        ClinicalSeverityPill.fromAllergy(item.severity),
        StatusPill(label: item.category.label, tone: StatusPillTone.blue),
        if (item.isSample) const SampleRecordPill(),
      ],
      details: [
        RecordDetailField(label: 'Category', value: item.category.label),
        RecordDetailField(label: 'Reaction', value: item.reaction),
        RecordDetailField(
          label: 'Notes',
          value: item.notes ?? 'No additional notes',
        ),
      ],
      onEdit: () => _openForm(context, item.patientId, existing: item),
      onDelete: () => _deleteAllergy(context, ref, item),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final patientAsync = ref.watch(activePatientProvider);

    return patientAsync.when(
      data: (patient) {
        if (patient == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Allergies')),
            body: const ResponsiveScaffoldBody(
              child: AppEmptyState(
                title: 'No Active Patient',
                description: 'Select or register a patient profile first.',
              ),
            ),
          );
        }

        final allergiesAsync = ref.watch(
          allergiesForPatientProvider(patient.id),
        );

        return Scaffold(
          appBar: AppBar(title: const Text('Allergies')),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openForm(context, patient.id),
            backgroundColor: context.appColors.accent,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add Allergy'),
          ),
          body: ResponsiveScaffoldBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PrototypeBanner(
                  message: 'Patient-entered allergy records. Severe allergies are visually highlighted for rapid recognition.',
                ),
                const SizedBox(height: AppSpacing.lg),
                allergiesAsync.when(
                  data: (items) {
                    if (items.isEmpty) {
                      return AppEmptyState(
                        icon: Icons.warning_amber_outlined,
                        title: 'No Allergies Recorded',
                        description:
                            'Add known medication, food, or environmental allergies for ${patient.fullName}.',
                        actionLabel: 'Add Allergy',
                        onAction: () => _openForm(context, patient.id),
                      );
                    }

                    return Column(
                      children: [
                        for (final item in items) ...[
                          _AllergyCard(
                            item: item,
                            onTap: () => _openDetails(context, ref, item),
                            onEdit: () =>
                                _openForm(context, patient.id, existing: item),
                            onDelete: () => _deleteAllergy(context, ref, item),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        const SizedBox(height: 64),
                      ],
                    );
                  },
                  loading: () =>
                      const AppLoadingState(message: 'Loading allergies...'),
                  error: (e, _) => AppErrorState(
                    title: 'Could Not Load Allergies',
                    description: '$e',
                    onRetry: () =>
                        ref.invalidate(allergiesForPatientProvider(patient.id)),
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

class _AllergyCard extends StatelessWidget {
  const _AllergyCard({
    required this.item,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Allergy item;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isSevere = item.severity == AllergySeverity.severe;
    final colors = context.appColors;
    return SurfaceCard(
      onTap: onTap,
      borderColor: isSevere ? colors.critical : colors.border,
      backgroundColor: isSevere
          ? colors.criticalSoft.withValues(alpha: 0.35)
          : colors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (isSevere) ...[
                Icon(Icons.warning_rounded, color: colors.critical, size: 20),
                const SizedBox(width: AppSpacing.xs),
              ],
              Expanded(
                child: Text(
                  item.allergen,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: isSevere ? colors.critical : colors.textPrimary,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit Allergy',
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: onEdit,
              ),
              IconButton(
                tooltip: 'Delete Allergy',
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: colors.textSecondary,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              ClinicalSeverityPill.fromAllergy(item.severity),
              StatusPill(label: item.category.label, tone: StatusPillTone.blue),
              if (item.isSample) const SampleRecordPill(),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Reaction: ${item.reaction}',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.textPrimary),
          ),
          if (item.notes != null) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              item.notes!,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}
