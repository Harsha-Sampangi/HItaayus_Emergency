import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/utils/input_validators.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/allergy.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/shared/components/surface_card.dart';

/// Add or edit form for a patient's [Allergy].
class AllergyFormScreen extends ConsumerStatefulWidget {
  const AllergyFormScreen({super.key, required this.patientId, this.existing});

  final String patientId;
  final Allergy? existing;

  @override
  ConsumerState<AllergyFormScreen> createState() => _AllergyFormScreenState();
}

class _AllergyFormScreenState extends ConsumerState<AllergyFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _allergenController;
  late final TextEditingController _reactionController;
  late final TextEditingController _notesController;

  late AllergyCategory _category;
  late AllergySeverity _severity;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _allergenController = TextEditingController(text: e?.allergen ?? '');
    _reactionController = TextEditingController(text: e?.reaction ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _category = e?.category ?? AllergyCategory.medication;
    _severity = e?.severity ?? AllergySeverity.moderate;
  }

  @override
  void dispose() {
    _allergenController.dispose();
    _reactionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false) || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      await ref
          .read(medicalHistoryActionsProvider)
          .saveAllergy(
            patientId: widget.patientId,
            existing: widget.existing,
            allergen: _allergenController.text,
            category: _category,
            reaction: _reactionController.text,
            severity: _severity,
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
      appBar: AppBar(title: Text(isEditing ? 'Edit Allergy' : 'Add Allergy')),
      body: ResponsiveScaffoldBody(
        child: SurfaceCard(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextFormField(
                  key: const Key('allg_name_field'),
                  controller: _allergenController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Allergen Name *',
                    hintText: 'e.g., Peanuts, Penicillin',
                  ),
                  validator: (v) => InputValidators.validateRequiredText(
                    v,
                    fieldName: 'Allergen name',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<AllergyCategory>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category *'),
                  items: AllergyCategory.values
                      .map(
                        (c) => DropdownMenuItem(value: c, child: Text(c.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _category = v);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('allg_reaction_field'),
                  controller: _reactionController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Reaction *',
                    hintText: 'e.g., Hives, airway swelling',
                  ),
                  validator: (v) => InputValidators.validateRequiredText(
                    v,
                    fieldName: 'Reaction',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<AllergySeverity>(
                  key: const Key('allg_severity_dropdown'),
                  initialValue: _severity,
                  decoration: const InputDecoration(labelText: 'Severity *'),
                  items: AllergySeverity.values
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
                  key: const Key('allg_notes_field'),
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
                      child: Text(_isSaving ? 'Saving...' : 'Save Allergy'),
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
