import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/constants/clinical_options.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/utils/input_validators.dart';
import 'package:hitaayus/data/models/patient_profile.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/patient_avatar.dart';

/// Structured edit form for updating an existing [PatientProfile].
class PatientProfileEditCard extends StatefulWidget {
  const PatientProfileEditCard({
    super.key,
    required this.patient,
    required this.isSaving,
    required this.onPickPhoto,
    required this.onDeleteUnusedPhoto,
    required this.onSave,
    required this.onCancel,
  });

  final PatientProfile patient;
  final bool isSaving;
  final Future<String?> Function() onPickPhoto;
  final Future<void> Function(String path) onDeleteUnusedPhoto;
  final Future<void> Function(
    PatientProfile updated, {
    String? removedAvatarPath,
  })
  onSave;
  final VoidCallback onCancel;

  @override
  State<PatientProfileEditCard> createState() => _PatientProfileEditCardState();
}

class _PatientProfileEditCardState extends State<PatientProfileEditCard> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;

  late DateTime _dateOfBirth;
  late String _gender;
  late String _bloodGroup;
  String? _avatarPath;
  final List<String> _newlyPickedPaths = [];
  String? _dobError;
  bool _isPickingPhoto = false;

  @override
  void initState() {
    super.initState();
    final p = widget.patient;
    _nameController = TextEditingController(text: p.fullName);
    _phoneController = TextEditingController(text: p.phoneNumber);
    _emailController = TextEditingController(text: p.email ?? '');
    _addressController = TextEditingController(text: p.address ?? '');
    _dateOfBirth = p.dateOfBirth;
    _gender = ClinicalOptions.genders.contains(p.gender)
        ? p.gender
        : ClinicalOptions.genders.first;
    _bloodGroup = ClinicalOptions.bloodGroups.contains(p.bloodGroup)
        ? p.bloodGroup
        : ClinicalOptions.bloodGroups.first;
    _avatarPath = p.avatarPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth.isAfter(now) ? now : _dateOfBirth,
      firstDate: DateTime(now.year - 130, 1, 1),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dateOfBirth = picked;
      _dobError = InputValidators.validateDateOfBirth(picked);
    });
  }

  Future<void> _handlePickPhoto() async {
    if (_isPickingPhoto) return;
    setState(() => _isPickingPhoto = true);
    try {
      final path = await widget.onPickPhoto();
      if (path != null && mounted) {
        _newlyPickedPaths.add(path);
        setState(() => _avatarPath = path);
      }
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  Future<void> _handleCancel() async {
    for (final path in _newlyPickedPaths) {
      if (path != widget.patient.avatarPath) {
        await widget.onDeleteUnusedPhoto(path);
      }
    }
    if (!mounted) return;
    widget.onCancel();
  }

  Future<void> _handleSave() async {
    final dobErr = InputValidators.validateDateOfBirth(_dateOfBirth);
    setState(() => _dobError = dobErr);
    if (!(_formKey.currentState?.validate() ?? false) || dobErr != null) {
      return;
    }

    final trimmedEmail = _emailController.text.trim();
    final trimmedAddress = _addressController.text.trim();
    final previousAvatar = widget.patient.avatarPath;

    final updated = widget.patient.copyWith(
      fullName: _nameController.text.trim(),
      dateOfBirth: _dateOfBirth,
      gender: _gender,
      bloodGroup: _bloodGroup,
      phoneNumber: _phoneController.text.trim(),
      email: trimmedEmail.isEmpty ? null : trimmedEmail,
      clearEmail: trimmedEmail.isEmpty,
      address: trimmedAddress.isEmpty ? null : trimmedAddress,
      clearAddress: trimmedAddress.isEmpty,
      avatarPath: _avatarPath,
      clearAvatarPath: _avatarPath == null,
    );

    await widget.onSave(
      updated,
      removedAvatarPath: previousAvatar != _avatarPath ? previousAvatar : null,
    );

    for (final path in _newlyPickedPaths) {
      if (path != _avatarPath && path != previousAvatar) {
        await widget.onDeleteUnusedPhoto(path);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SurfaceCard(
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit Personal Information', style: textTheme.titleLarge),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                PatientAvatar(
                  fullName: _nameController.text.isEmpty
                      ? widget.patient.fullName
                      : _nameController.text,
                  avatarPath: _avatarPath,
                  bloodGroup: _bloodGroup,
                  radius: 30,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _isPickingPhoto ? null : _handlePickPhoto,
                        icon: const Icon(
                          Icons.photo_library_outlined,
                          size: 18,
                        ),
                        label: Text(
                          _avatarPath == null ? 'Upload Photo' : 'Change Photo',
                        ),
                      ),
                      if (_avatarPath != null)
                        TextButton.icon(
                          onPressed: () => setState(() => _avatarPath = null),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          label: Text(
                            'Remove Photo',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              key: const Key('edit_full_name'),
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Full Name *'),
              validator: (v) => InputValidators.validateRequiredText(
                v,
                fieldName: 'Full name',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            InkWell(
              onTap: _pickDob,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'Date of Birth *',
                  prefixIcon: const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                  ),
                  errorText: _dobError,
                ),
                child: Text(
                  '${DateFormatter.formatShortDate(_dateOfBirth)} (${InputValidators.calculateAge(_dateOfBirth)} yrs)',
                  style: textTheme.bodyLarge,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _gender,
              decoration: const InputDecoration(labelText: 'Gender *'),
              items: ClinicalOptions.genders
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _gender = value);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _bloodGroup,
              decoration: const InputDecoration(labelText: 'Blood Group *'),
              items: ClinicalOptions.bloodGroups
                  .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _bloodGroup = value);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              key: const Key('edit_phone'),
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Mobile Number *'),
              validator: (v) => InputValidators.validatePhoneNumber(v),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              key: const Key('edit_email'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address (Optional)',
              ),
              validator: InputValidators.validateOptionalEmail,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              key: const Key('edit_address'),
              controller: _addressController,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Address *'),
              validator: (v) => InputValidators.validateRequiredText(
                v,
                fieldName: 'Address',
                minLength: 5,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                OutlinedButton(
                  onPressed: widget.isSaving ? null : _handleCancel,
                  child: const Text('Cancel'),
                ),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: widget.isSaving ? null : _handleSave,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(widget.isSaving ? 'Saving...' : 'Save Changes'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
