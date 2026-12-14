import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/utils/input_validators.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/surgery_record.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/features/medical_history/presentation/widgets/medical_record_shared_widgets.dart';
import 'package:hitaayus/shared/components/surface_card.dart';

/// Add or edit form for a patient's [SurgeryRecord].
class SurgeryFormScreen extends ConsumerStatefulWidget {
  const SurgeryFormScreen({super.key, required this.patientId, this.existing});

  final String patientId;
  final SurgeryRecord? existing;

  @override
  ConsumerState<SurgeryFormScreen> createState() => _SurgeryFormScreenState();
}

class _SurgeryFormScreenState extends ConsumerState<SurgeryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _procedureController;
  late final TextEditingController _facilityController;
  late final TextEditingController _surgeonController;
  late final TextEditingController _notesController;

  DateTime? _performedDate;
  String? _dateError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _procedureController = TextEditingController(text: e?.procedureName ?? '');
    _facilityController = TextEditingController(text: e?.facilityName ?? '');
    _surgeonController = TextEditingController(text: e?.surgeonName ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _performedDate = e?.performedDate;
  }

  @override
  void dispose() {
    _procedureController.dispose();
    _facilityController.dispose();
    _surgeonController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _performedDate ?? now,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _performedDate = picked;
      _dateError = null;
    });
  }

  Future<void> _save() async {
    if (_performedDate == null) {
      setState(() => _dateError = 'Surgery date is required.');
    }
    if (!(_formKey.currentState?.validate() ?? false) ||
        _performedDate == null ||
        _isSaving) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref
          .read(medicalHistoryActionsProvider)
          .saveSurgery(
            patientId: widget.patientId,
            existing: widget.existing,
            procedureName: _procedureController.text,
            performedDate: _performedDate!,
            facilityName: _facilityController.text,
            surgeonName: _surgeonController.text,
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
      appBar: AppBar(title: Text(isEditing ? 'Edit Surgery' : 'Add Surgery')),
      body: ResponsiveScaffoldBody(
        child: SurfaceCard(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  key: const Key('surg_procedure_field'),
                  controller: _procedureController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Procedure Name *',
                    hintText: 'e.g., Arthroscopic Knee Repair',
                  ),
                  validator: (v) => InputValidators.validateRequiredText(
                    v,
                    fieldName: 'Procedure name',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                MedicalDatePickerField(
                  key: const Key('surg_date_picker'),
                  label: 'Surgery Date *',
                  selectedDate: _performedDate,
                  errorText: _dateError,
                  onTap: _pickDate,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('surg_facility_field'),
                  controller: _facilityController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Hospital or Healthcare Facility *',
                  ),
                  validator: (v) => InputValidators.validateRequiredText(
                    v,
                    fieldName: 'Hospital or facility',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('surg_surgeon_field'),
                  controller: _surgeonController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Surgeon (Optional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('surg_notes_field'),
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
                      child: Text(_isSaving ? 'Saving...' : 'Save Surgery'),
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
