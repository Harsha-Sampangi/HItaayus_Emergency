import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/utils/input_validators.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/medication.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/features/medical_history/presentation/widgets/medical_record_shared_widgets.dart';
import 'package:hitaayus/shared/components/surface_card.dart';

/// Add or edit form for a patient's [Medication].
class MedicationFormScreen extends ConsumerStatefulWidget {
  const MedicationFormScreen({
    super.key,
    required this.patientId,
    this.existing,
  });

  final String patientId;
  final Medication? existing;

  @override
  ConsumerState<MedicationFormScreen> createState() =>
      _MedicationFormScreenState();
}

class _MedicationFormScreenState extends ConsumerState<MedicationFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _strengthController;
  late final TextEditingController _dosageController;
  late final TextEditingController _frequencyController;
  late final TextEditingController _prescriberController;
  late final TextEditingController _notesController;

  DateTime? _startDate;
  DateTime? _endDate;
  late bool _isActive;
  String? _startDateError;
  String? _endDateError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _strengthController = TextEditingController(text: e?.strength ?? '');
    _dosageController = TextEditingController(text: e?.dosage ?? '');
    _frequencyController = TextEditingController(text: e?.frequency ?? '');
    _prescriberController = TextEditingController(text: e?.prescribedBy ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _startDate = e?.startDate;
    _endDate = e?.endDate;
    _isActive = e?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _strengthController.dispose();
    _dosageController.dispose();
    _frequencyController.dispose();
    _prescriberController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate ?? now,
      firstDate: DateTime(1950),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDate = picked;
      _startDateError = null;
      if (_endDate != null && _endDate!.isBefore(picked)) {
        _endDateError = 'End date cannot precede start date.';
      } else {
        _endDateError = null;
      }
    });
  }

  Future<void> _pickEndDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate ?? _startDate ?? now,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _endDate = picked;
      if (_startDate != null && picked.isBefore(_startDate!)) {
        _endDateError = 'End date cannot precede start date.';
      } else {
        _endDateError = null;
      }
    });
  }

  Future<void> _save() async {
    if (_startDate == null) {
      setState(() => _startDateError = 'Start date is required.');
    }
    if (!(_formKey.currentState?.validate() ?? false) ||
        _startDate == null ||
        _endDateError != null ||
        _isSaving) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref
          .read(medicalHistoryActionsProvider)
          .saveMedication(
            patientId: widget.patientId,
            existing: widget.existing,
            name: _nameController.text,
            strength: _strengthController.text,
            dosage: _dosageController.text,
            frequency: _frequencyController.text,
            startDate: _startDate!,
            endDate: _endDate,
            isActive: _isActive,
            prescribedBy: _prescriberController.text,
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
        title: Text(isEditing ? 'Edit Medication' : 'Add Medication'),
      ),
      body: ResponsiveScaffoldBody(
        child: SurfaceCard(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  key: const Key('med_name_field'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Medicine Name *',
                    hintText: 'e.g., Metformin',
                  ),
                  validator: (v) => InputValidators.validateRequiredText(
                    v,
                    fieldName: 'Medicine name',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('med_strength_field'),
                  controller: _strengthController,
                  decoration: const InputDecoration(
                    labelText: 'Strength *',
                    hintText: 'e.g., 500 mg',
                  ),
                  validator: (v) => InputValidators.validateRequiredText(
                    v,
                    fieldName: 'Strength',
                    minLength: 1,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('med_dosage_field'),
                  controller: _dosageController,
                  decoration: const InputDecoration(
                    labelText: 'Dosage *',
                    hintText: 'e.g., 1 tablet',
                  ),
                  validator: (v) => InputValidators.validateRequiredText(
                    v,
                    fieldName: 'Dosage',
                    minLength: 1,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('med_frequency_field'),
                  controller: _frequencyController,
                  decoration: const InputDecoration(
                    labelText: 'Frequency *',
                    hintText: 'e.g., Twice daily after meals',
                  ),
                  validator: (v) => InputValidators.validateRequiredText(
                    v,
                    fieldName: 'Frequency',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                MedicalDatePickerField(
                  key: const Key('med_start_date_picker'),
                  label: 'Start Date *',
                  selectedDate: _startDate,
                  errorText: _startDateError,
                  onTap: _pickStartDate,
                ),
                const SizedBox(height: AppSpacing.md),
                MedicalDatePickerField(
                  key: const Key('med_end_date_picker'),
                  label: 'End Date (Optional)',
                  selectedDate: _endDate,
                  errorText: _endDateError,
                  placeholder: 'Ongoing / No end date',
                  onTap: _pickEndDate,
                  trailingAction: _endDate == null
                      ? null
                      : TextButton(
                          onPressed: () => setState(() {
                            _endDate = null;
                            _endDateError = null;
                          }),
                          child: const Text('Clear'),
                        ),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<bool>(
                  key: const Key('med_status_dropdown'),
                  initialValue: _isActive,
                  decoration: const InputDecoration(labelText: 'Status *'),
                  items: const [
                    DropdownMenuItem(value: true, child: Text('Active')),
                    DropdownMenuItem(value: false, child: Text('Discontinued')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _isActive = v);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('med_prescriber_field'),
                  controller: _prescriberController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Prescribing Doctor (Optional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('med_notes_field'),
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
                      child: Text(_isSaving ? 'Saving...' : 'Save Medication'),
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
