import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/services/document_storage_service.dart';
import 'package:hitaayus/core/utils/input_validators.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/prescription_record.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/features/medical_history/presentation/widgets/document_attachment_picker_section.dart';
import 'package:hitaayus/features/medical_history/presentation/widgets/medical_record_shared_widgets.dart';
import 'package:hitaayus/shared/components/surface_card.dart';

/// Add or edit form for a [PrescriptionRecord] with persistent attachment handling.
class PrescriptionFormScreen extends ConsumerStatefulWidget {
  const PrescriptionFormScreen({
    super.key,
    required this.patientId,
    this.existing,
  });

  final String patientId;
  final PrescriptionRecord? existing;

  @override
  ConsumerState<PrescriptionFormScreen> createState() =>
      _PrescriptionFormScreenState();
}

class _PrescriptionFormScreenState
    extends ConsumerState<PrescriptionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _prescriberController;
  late final TextEditingController _facilityController;
  late final TextEditingController _notesController;

  DateTime? _issuedDate;
  String? _localFilePath;
  String? _attachmentName;
  String? _attachmentType;
  final List<String> _newlyPickedTempPaths = [];
  String? _dateError;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleController = TextEditingController(text: e?.title ?? '');
    _prescriberController = TextEditingController(
      text: e?.prescriberName ?? '',
    );
    _facilityController = TextEditingController(text: e?.facilityName ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _issuedDate = e?.issuedDate;
    _localFilePath = e?.localFilePath;
    _attachmentName = e?.attachmentName;
    _attachmentType = e?.attachmentType;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _prescriberController.dispose();
    _facilityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _issuedDate ?? now,
      firstDate: DateTime(1950),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _issuedDate = picked;
      _dateError = null;
    });
  }

  void _handleAttachmentChanged(StoredDocumentResult? picked) {
    if (picked != null) {
      _newlyPickedTempPaths.add(picked.localFilePath);
    }
    setState(() {
      _localFilePath = picked?.localFilePath;
      _attachmentName = picked?.fileName;
      _attachmentType = picked?.fileType;
    });
  }

  Future<void> _cancel() async {
    final docService = ref.read(documentStorageServiceProvider);
    for (final tempPath in _newlyPickedTempPaths) {
      await docService.deleteManagedDocument(tempPath);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _save() async {
    if (_issuedDate == null) {
      setState(() => _dateError = 'Prescription date is required.');
    }
    if (!(_formKey.currentState?.validate() ?? false) ||
        _issuedDate == null ||
        _isSaving) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      final saved = await ref
          .read(medicalHistoryActionsProvider)
          .savePrescription(
            patientId: widget.patientId,
            existing: widget.existing,
            title: _titleController.text,
            prescriberName: _prescriberController.text,
            issuedDate: _issuedDate!,
            facilityName: _facilityController.text,
            localFilePath: _localFilePath,
            attachmentName: _attachmentName,
            attachmentType: _attachmentType,
            notes: _notesController.text,
          );

      // Clean up any intermediate replacements that were not the final saved path.
      final docService = ref.read(documentStorageServiceProvider);
      for (final tempPath in _newlyPickedTempPaths) {
        if (tempPath != saved.localFilePath) {
          await docService.deleteManagedDocument(tempPath);
        }
      }

      if (!mounted) return;
      Navigator.of(context).pop(saved);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Prescription' : 'Add Prescription'),
      ),
      body: ResponsiveScaffoldBody(
        child: SurfaceCard(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  key: const Key('rx_title_field'),
                  controller: _titleController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Prescription Title *',
                    hintText: 'e.g., Cardiology Follow-up Rx',
                  ),
                  validator: (v) => InputValidators.validateRequiredText(
                    v,
                    fieldName: 'Prescription title',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('rx_prescriber_field'),
                  controller: _prescriberController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Prescribing Doctor *',
                  ),
                  validator: (v) => InputValidators.validateRequiredText(
                    v,
                    fieldName: 'Prescribing doctor',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                MedicalDatePickerField(
                  key: const Key('rx_date_picker'),
                  label: 'Prescription Date *',
                  selectedDate: _issuedDate,
                  errorText: _dateError,
                  onTap: _pickDate,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('rx_facility_field'),
                  controller: _facilityController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Hospital or Clinic (Optional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                DocumentAttachmentPickerSection(
                  patientId: widget.patientId,
                  categoryFolder: 'prescriptions',
                  localFilePath: _localFilePath,
                  attachmentName: _attachmentName,
                  attachmentType: _attachmentType,
                  onAttachmentChanged: _handleAttachmentChanged,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('rx_notes_field'),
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
                      onPressed: _isSaving ? null : _cancel,
                      child: const Text('Cancel'),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      child: Text(
                        _isSaving ? 'Saving...' : 'Save Prescription',
                      ),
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
