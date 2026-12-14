import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/constants/clinical_options.dart';
import 'package:hitaayus/core/utils/input_validators.dart';
import 'package:hitaayus/data/models/emergency_contact.dart';

class EmergencyContactFormResult {
  const EmergencyContactFormResult({
    required this.name,
    required this.relationship,
    required this.phoneNumber,
    required this.isPrimary,
  });

  final String name;
  final String relationship;
  final String phoneNumber;
  final bool isPrimary;
}

/// Modal dialog for adding or editing a patient's emergency contact.
class EmergencyContactDialog extends StatefulWidget {
  const EmergencyContactDialog({
    super.key,
    this.existingContact,
    this.forcePrimary = false,
  });

  final EmergencyContact? existingContact;
  final bool forcePrimary;

  @override
  State<EmergencyContactDialog> createState() => _EmergencyContactDialogState();
}

class _EmergencyContactDialogState extends State<EmergencyContactDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late String _relationship;
  late bool _isPrimary;

  @override
  void initState() {
    super.initState();
    final contact = widget.existingContact;
    _nameController = TextEditingController(text: contact?.name ?? '');
    _phoneController = TextEditingController(text: contact?.phoneNumber ?? '');
    _relationship =
        ClinicalOptions.relationships.contains(contact?.relationship)
        ? contact!.relationship
        : ClinicalOptions.relationships.first;
    _isPrimary = widget.forcePrimary || (contact?.isPrimary ?? false);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      EmergencyContactFormResult(
        name: _nameController.text.trim(),
        relationship: _relationship,
        phoneNumber: _phoneController.text.trim(),
        isPrimary: _isPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingContact != null;
    return AlertDialog(
      title: Text(
        isEditing ? 'Edit Emergency Contact' : 'Add Emergency Contact',
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const Key('ec_dialog_name'),
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Contact Name *'),
                validator: (v) => InputValidators.validateRequiredText(
                  v,
                  fieldName: 'Contact name',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                key: const Key('ec_dialog_relationship'),
                initialValue: _relationship,
                decoration: const InputDecoration(labelText: 'Relationship *'),
                items: ClinicalOptions.relationships
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _relationship = value);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: const Key('ec_dialog_phone'),
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Mobile Number *'),
                validator: (v) => InputValidators.validatePhoneNumber(
                  v,
                  fieldName: 'Mobile number',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _isPrimary,
                onChanged: widget.forcePrimary
                    ? null
                    : (val) => setState(() => _isPrimary = val ?? false),
                title: const Text('Set as primary emergency contact'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(isEditing ? 'Save Contact' : 'Add Contact'),
        ),
      ],
    );
  }
}
