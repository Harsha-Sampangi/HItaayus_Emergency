import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/constants/clinical_options.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/utils/input_validators.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/patient_profile.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/patient_avatar.dart';

/// Multi-section patient registration workflow persisted locally in Hive CE.
class PatientRegistrationScreen extends ConsumerStatefulWidget {
  const PatientRegistrationScreen({super.key});

  @override
  ConsumerState<PatientRegistrationScreen> createState() =>
      _PatientRegistrationScreenState();
}

class _PatientRegistrationScreenState
    extends ConsumerState<PatientRegistrationScreen> {
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  final _step3Key = GlobalKey<FormState>();

  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _emergencyNameController = TextEditingController();
  final _emergencyPhoneController = TextEditingController();

  int _currentStep = 0;
  DateTime? _dateOfBirth;
  String _selectedGender = ClinicalOptions.genders.first;
  String _selectedBloodGroup = ClinicalOptions.bloodGroups.first;
  String _selectedRelationship = ClinicalOptions.relationships.first;
  String? _dobError;
  String? _avatarPath;
  bool _isSaving = false;
  bool _isPickingPhoto = false;

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _emergencyNameController.dispose();
    _emergencyPhoneController.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final initial = _dateOfBirth ?? DateTime(now.year - 25, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(now.year - 130, 1, 1),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _dateOfBirth = picked;
      _dobError = InputValidators.validateDateOfBirth(picked);
    });
  }

  Future<void> _pickProfilePhoto() async {
    if (_isPickingPhoto) return;
    setState(() => _isPickingPhoto = true);
    try {
      final photoService = ref.read(profilePhotoServiceProvider);
      final savedPath = await photoService.pickAndSaveAvatar('reg_temp');
      if (savedPath != null && mounted) {
        final previous = _avatarPath;
        setState(() => _avatarPath = savedPath);
        if (previous != null) {
          await photoService.deleteManagedAvatar(previous);
        }
      }
    } finally {
      if (mounted) setState(() => _isPickingPhoto = false);
    }
  }

  Future<void> _removeProfilePhoto() async {
    final previous = _avatarPath;
    setState(() => _avatarPath = null);
    if (previous != null) {
      await ref.read(profilePhotoServiceProvider).deleteManagedAvatar(previous);
    }
  }

  Future<void> _cancelRegistration() async {
    if (_avatarPath != null) {
      await ref
          .read(profilePhotoServiceProvider)
          .deleteManagedAvatar(_avatarPath);
    }
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.patientAuth);
    }
  }

  bool _validateCurrentStep() {
    switch (_currentStep) {
      case 0:
        final dobValidation = InputValidators.validateDateOfBirth(_dateOfBirth);
        setState(() => _dobError = dobValidation);
        final formValid = _step1Key.currentState?.validate() ?? false;
        return formValid && dobValidation == null;
      case 1:
        return _step2Key.currentState?.validate() ?? false;
      case 2:
        return _step3Key.currentState?.validate() ?? false;
      default:
        return false;
    }
  }

  void _goNext() {
    if (!_validateCurrentStep()) return;
    if (_currentStep < 2) {
      setState(() => _currentStep += 1);
    }
  }

  Future<void> _submitRegistration() async {
    if (!_validateCurrentStep() || _isSaving) return;
    setState(() => _isSaving = true);

    try {
      final created = await ref
          .read(patientsProvider.notifier)
          .registerPatient(
            PatientRegistrationInput(
              fullName: _fullNameController.text,
              dateOfBirth: _dateOfBirth!,
              gender: _selectedGender,
              bloodGroup: _selectedBloodGroup,
              phoneNumber: _phoneController.text,
              email: _emailController.text,
              address: _addressController.text,
              avatarPath: _avatarPath,
              emergencyContactName: _emergencyNameController.text,
              emergencyContactRelationship: _selectedRelationship,
              emergencyContactPhone: _emergencyPhoneController.text,
            ),
          );

      if (!mounted) return;
      await _showRegistrationSuccessDialog(created);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Registration failed: $error')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _showRegistrationSuccessDialog(PatientProfile profile) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final dialogColors = dialogContext.appColors;
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.check_circle_rounded, color: dialogColors.success),
              const SizedBox(width: AppSpacing.xs),
              const Expanded(child: Text('Patient Registered')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${profile.fullName} has been saved locally in Hive CE.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: dialogColors.accentSoft.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hitaayus Patient ID',
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.hitaayusId,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: dialogColors.accent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Record identifier only — not used as an authentication credential.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.go(AppRoutes.patientDashboard);
              },
              child: const Text('Go to Patient Dashboard'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Register New Patient'),
        leading: IconButton(
          tooltip: 'Cancel Registration',
          icon: const Icon(Icons.close_rounded),
          onPressed: _cancelRegistration,
        ),
      ),
      body: ResponsiveScaffoldBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PrototypeBanner(
              message: 'All registration details and photos are saved strictly on this device.',
            ),
            const SizedBox(height: AppSpacing.lg),
            _RegistrationStepperHeader(currentStep: _currentStep),
            const SizedBox(height: AppSpacing.lg),
            if (_currentStep == 0) _buildStep1Personal(context),
            if (_currentStep == 1) _buildStep2ProfileAndContact(context),
            if (_currentStep == 2) _buildStep3EmergencyContact(context),
            const SizedBox(height: AppSpacing.xl),
            _RegistrationActionBar(
              currentStep: _currentStep,
              isSaving: _isSaving,
              onCancel: _cancelRegistration,
              onBack: () => setState(() => _currentStep -= 1),
              onNext: _goNext,
              onSubmit: _submitRegistration,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1Personal(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      child: Form(
        key: _step1Key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const StatusPill(
              label: 'Section 1 of 3 • Personal Information',
              tone: StatusPillTone.teal,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              key: const Key('reg_full_name'),
              controller: _fullNameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full Name *',
                hintText: 'e.g., Priya Kulkarni',
              ),
              validator: (v) => InputValidators.validateRequiredText(
                v,
                fieldName: 'Full name',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Date of Birth *', style: textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xs),
            InkWell(
              key: const Key('reg_dob_picker'),
              onTap: _pickDateOfBirth,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              child: InputDecorator(
                decoration: InputDecoration(
                  prefixIcon: const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                  ),
                  errorText: _dobError,
                ),
                child: Text(
                  _dateOfBirth == null
                      ? 'Select date of birth'
                      : '${DateFormatter.formatShortDate(_dateOfBirth!)} (${InputValidators.calculateAge(_dateOfBirth!)} yrs)',
                  style: _dateOfBirth == null
                      ? textTheme.bodyMedium?.copyWith(
                          color: context.appColors.textSecondary,
                        )
                      : textTheme.bodyLarge,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              key: const Key('reg_gender'),
              initialValue: _selectedGender,
              decoration: const InputDecoration(labelText: 'Gender *'),
              items: ClinicalOptions.genders
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedGender = value);
              },
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              key: const Key('reg_blood_group'),
              initialValue: _selectedBloodGroup,
              decoration: const InputDecoration(labelText: 'Blood Group *'),
              items: ClinicalOptions.bloodGroups
                  .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedBloodGroup = value);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2ProfileAndContact(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      child: Form(
        key: _step2Key,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const StatusPill(
              label: 'Section 2 of 3 • Contact & Profile Photo',
              tone: StatusPillTone.blue,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                PatientAvatar(
                  fullName: _fullNameController.text.isEmpty
                      ? 'New Patient'
                      : _fullNameController.text,
                  avatarPath: _avatarPath,
                  bloodGroup: _selectedBloodGroup,
                  radius: 32,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Profile Photograph (Optional)',
                        style: textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _isPickingPhoto
                                ? null
                                : _pickProfilePhoto,
                            icon: const Icon(
                              Icons.photo_library_outlined,
                              size: 18,
                            ),
                            label: Text(
                              _avatarPath == null
                                  ? 'Choose Photo'
                                  : 'Change Photo',
                            ),
                          ),
                          if (_avatarPath != null)
                            TextButton.icon(
                              onPressed: _removeProfilePhoto,
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: context.appColors.critical,
                              ),
                              label: Text(
                                'Remove',
                                style: TextStyle(
                                  color: context.appColors.critical,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              key: const Key('reg_phone'),
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Mobile Number *',
                hintText: 'e.g., +91 98765 43210',
              ),
              validator: (v) => InputValidators.validatePhoneNumber(v),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              key: const Key('reg_email'),
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address (Optional)',
                hintText: 'e.g., priya@example.com',
              ),
              validator: InputValidators.validateOptionalEmail,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              key: const Key('reg_address'),
              controller: _addressController,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Residential Address *',
                hintText: 'Street, City, State',
              ),
              validator: (v) => InputValidators.validateRequiredText(
                v,
                fieldName: 'Address',
                minLength: 5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep3EmergencyContact(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        SurfaceCard(
          child: Form(
            key: _step3Key,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusPill(
                  label: 'Section 3 of 3 • Primary Emergency Contact',
                  tone: StatusPillTone.teal,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('reg_ec_name'),
                  controller: _emergencyNameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Contact Person Name *',
                    hintText: 'e.g., Rohan Kulkarni',
                  ),
                  validator: (v) => InputValidators.validateRequiredText(
                    v,
                    fieldName: 'Contact name',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  key: const Key('reg_ec_relationship'),
                  initialValue: _selectedRelationship,
                  decoration: const InputDecoration(
                    labelText: 'Relationship *',
                  ),
                  items: ClinicalOptions.relationships
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedRelationship = value);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  key: const Key('reg_ec_phone'),
                  controller: _emergencyPhoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Contact Mobile Number *',
                    hintText: 'e.g., +91 98765 00001',
                  ),
                  validator: (v) => InputValidators.validatePhoneNumber(
                    v,
                    fieldName: 'Emergency contact number',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SurfaceCard(
          backgroundColor: context.appColors.surfaceSecondary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Profile Summary', style: textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${_fullNameController.text.trim()} • $_selectedBloodGroup • $_selectedGender',
                style: textTheme.bodyMedium,
              ),
              Text(
                'Mobile: ${_phoneController.text.trim()}',
                style: textTheme.bodySmall,
              ),
              Text(
                'Address: ${_addressController.text.trim()}',
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RegistrationStepperHeader extends StatelessWidget {
  const _RegistrationStepperHeader({required this.currentStep});

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    const labels = ['Personal', 'Contact & Photo', 'Emergency Contact'];
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 5,
                  decoration: BoxDecoration(
                    color: i <= currentStep
                        ? context.appColors.accent
                        : context.appColors.border,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs + 2),
                Text(
                  '${i + 1}. ${labels[i]}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: i == currentStep
                        ? context.appColors.accent
                        : context.appColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (i < labels.length - 1) const SizedBox(width: AppSpacing.xs),
        ],
      ],
    );
  }
}

class _RegistrationActionBar extends StatelessWidget {
  const _RegistrationActionBar({
    required this.currentStep,
    required this.isSaving,
    required this.onCancel,
    required this.onBack,
    required this.onNext,
    required this.onSubmit,
  });

  final int currentStep;
  final bool isSaving;
  final VoidCallback onCancel;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (currentStep == 0)
          OutlinedButton(
            onPressed: isSaving ? null : onCancel,
            child: const Text('Cancel'),
          )
        else
          OutlinedButton.icon(
            onPressed: isSaving ? null : onBack,
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text('Back'),
          ),
        const Spacer(),
        if (currentStep < 2)
          ElevatedButton.icon(
            onPressed: onNext,
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: const Text('Next'),
          )
        else
          ElevatedButton.icon(
            onPressed: isSaving ? null : onSubmit,
            icon: isSaving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.check_rounded, size: 18),
            label: Text(isSaving ? 'Saving...' : 'Save & Register'),
          ),
      ],
    );
  }
}
