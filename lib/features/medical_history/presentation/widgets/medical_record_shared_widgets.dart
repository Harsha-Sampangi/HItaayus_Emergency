import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/shared/components/status_pill.dart';

/// Shared date picker input field for medical record forms.
class MedicalDatePickerField extends StatelessWidget {
  const MedicalDatePickerField({
    super.key,
    required this.label,
    required this.selectedDate,
    required this.onTap,
    this.errorText,
    this.placeholder = 'Select date',
    this.trailingAction,
  });

  final String label;
  final DateTime? selectedDate;
  final VoidCallback onTap;
  final String? errorText;
  final String placeholder;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: textTheme.labelLarge)),
            ?trailingAction,
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          child: InputDecorator(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
              errorText: errorText,
            ),
            child: Text(
              selectedDate == null
                  ? placeholder
                  : DateFormatter.formatShortDate(selectedDate!),
              style: selectedDate == null
                  ? textTheme.bodyMedium?.copyWith(
                      color: context.appColors.textSecondary,
                    )
                  : textTheme.bodyLarge,
            ),
          ),
        ),
      ],
    );
  }
}

/// Severity pill mapped to clinical visual emphasis.
class ClinicalSeverityPill extends StatelessWidget {
  const ClinicalSeverityPill({
    super.key,
    required this.label,
    required this.isSevere,
    required this.isModerate,
  });

  factory ClinicalSeverityPill.fromAllergy(AllergySeverity severity) {
    return ClinicalSeverityPill(
      label: severity.label,
      isSevere: severity == AllergySeverity.severe,
      isModerate: severity == AllergySeverity.moderate,
    );
  }

  factory ClinicalSeverityPill.fromClinical(ClinicalSeverity severity) {
    return ClinicalSeverityPill(
      label: severity.label,
      isSevere: severity == ClinicalSeverity.severe,
      isModerate: severity == ClinicalSeverity.moderate,
    );
  }

  final String label;
  final bool isSevere;
  final bool isModerate;

  @override
  Widget build(BuildContext context) {
    final tone = isSevere
        ? StatusPillTone.emergency
        : (isModerate ? StatusPillTone.warning : StatusPillTone.neutral);
    return StatusPill(
      label: label,
      tone: tone,
      icon: isSevere ? Icons.warning_amber_rounded : null,
    );
  }
}

/// Subtle badge distinguishing seeded fictional demo data from user-added entries.
class SampleRecordPill extends StatelessWidget {
  const SampleRecordPill({super.key});

  @override
  Widget build(BuildContext context) {
    return const StatusPill(label: 'Sample', tone: StatusPillTone.neutral);
  }
}

/// Shared confirmation dialog before deleting a medical record.
Future<bool> showDeleteRecordConfirmation(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: dialogContext.appColors.critical,
          ),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  return result == true;
}

/// Reusable detail row for structured medical record sheets and detail views.
class RecordDetailField extends StatelessWidget {
  const RecordDetailField({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 132, child: Text(label, style: textTheme.bodySmall)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodyMedium?.copyWith(
                color: context.appColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean bottom sheet presenting full details + Edit/Delete actions for a record.
Future<void> showRecordDetailSheet(
  BuildContext context, {
  required String title,
  required List<Widget> details,
  required VoidCallback onEdit,
  required VoidCallback onDelete,
  List<Widget> badges = const [],
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.appColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpacing.radiusLg),
      ),
    ),
    builder: (sheetContext) {
      final sheetColors = sheetContext.appColors;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(sheetContext).textTheme.titleLarge),
                if (badges.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: badges,
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                const Divider(),
                const SizedBox(height: AppSpacing.md),
                ...details,
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        onDelete();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: sheetColors.critical,
                        side: BorderSide(
                          color: sheetColors.critical.withValues(alpha: 0.4),
                        ),
                      ),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Delete'),
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        onEdit();
                      },
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
