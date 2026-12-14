import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/utils/input_validators.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/medical_condition.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/features/medical_history/presentation/widgets/medical_record_shared_widgets.dart';
import 'package:hitaayus/shared/components/surface_card.dart';

/// Add or edit form for a patient's [MedicalCondition].
class ConditionFormScreen extends ConsumerStatefulWidget {
  const ConditionFormScreen({
    super.key,
    required this.patientId,
    this.existing,
  });

  final String patientId;
  final MedicalCondition? existing;

  @override
  ConsumerState<ConditionFormScreen> createState() =>
      _ConditionFormScreenState();
}

class _ConditionFormScreenState extends ConsumerState<ConditionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _doctorController;
  late final TextEditingController _notesController;

  late DateTime? _diagnosedDate;
  late ConditionStatus _status;
  late ClinicalSeverity _severity;
  String? _dateError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _doctorController = TextEditingController(text: e?.diagnosingDoctor ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _diagnosedDate = e?.diagnosedDate;
    _status = e?.status ?? ConditionStatus.active;
    _severity = e?.severity ?? ClinicalSeverity.moderate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _doctorController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _diagnosedDate ?? now,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _diagnosedDate = picked;
      _dateError = null;
    });
  }

  Future<void> _save() async {
    if (_diagnosedDate == null) {
      setState(() => _dateError = 'Diagnosis date is required.');
    }
    if (!(_formKey.currentState?.validate() ?? false) ||
        _diagnosedDate == null ||
        _isSaving) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref
          .read(medicalHistoryActionsProvider)
          .saveCondition(
            patientId: widget.patientId,
            existing: widget.existing,
            name: _nameController.text,
            diagnosedDate: _diagnosedDate!,
            status: _status,
            severity: _severity,
            diagnosingDoctor: _doctorController.text,
            notes: _notesController.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Condition' : 'Add Condition'),
      ),
      body: ResponsiveScaffoldBody(
        child: SurfaceCard(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  key: const Key('cond_name_field'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Condition Name *',
                    hintText: 'e.g., Type 2 Diabetes',
                  ),
                  validator: (v) => InputValidators.validateRequiredText(
                    v,
                    fieldName: 'Condition name',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                MedicalDatePickerField(
                  key: const Key('cond_date_picker'),
                  label: 'Diagnosis Date *',
                  selectedDate: _diagnosedDate,
                  errorText: _dateError,
                  onTap: _pickDate,
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<ConditionStatus>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status *'),
                  items: ConditionStatus.values
                      .map(
                        (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _status = v);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<ClinicalSeverity>(
                  initialValue: _severity,
                  decoration: const InputDecoration(labelText: 'Severity *'),
                  items: ClinicalSeverity.values
                      .map(
                        (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _severity = v);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('cond_doctor_field'),
                  controller: _doctorController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Diagnosing Doctor (Optional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('cond_notes_field'),
                  controller: _notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notes (Optional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    OutlinedButton(
                      onPressed: _isSaving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      child: Text(_isSaving ? 'Saving...' : 'Save Condition'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
