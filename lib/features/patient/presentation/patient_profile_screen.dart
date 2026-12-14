import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/utils/input_validators.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/features/patient/application/emergency_contacts_actions.dart';
import 'package:hitaayus/features/patient/presentation/widgets/emergency_contact_dialog.dart';
import 'package:hitaayus/features/patient/presentation/widgets/patient_profile_edit_card.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/section_header.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';
import 'package:hitaayus/shared/widgets/patient_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// Route wrapper displaying [PatientProfileBody] on `/patient/profile`.
class PatientProfileScreen extends ConsumerWidget {
  const PatientProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Patient Profile'),
        leading: IconButton(
          tooltip: 'Back',
          icon: const Icon(CupertinoIcons.back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.patientDashboard);
            }
          },
        ),
        actions: [
          TextButton.icon(
            onPressed: () => context.push(AppRoutes.patientAuth),
            icon: const Icon(CupertinoIcons.person_2, size: 17),
            label: const Text('Switch'),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: const ResponsiveScaffoldBody(child: PatientProfileBody()),
    );
  }
}

/// Reusable Apple Health-inspired profile, contacts, permissions, appearance,
/// privacy, and account management body used in both the Profile tab and deep link.
class PatientProfileBody extends ConsumerStatefulWidget {
  const PatientProfileBody({super.key});

  @override
  ConsumerState<PatientProfileBody> createState() => _PatientProfileBodyState();
}

class _PatientProfileBodyState extends ConsumerState<PatientProfileBody> {
  bool _isEditing = false;
  bool _isSaving = false;

  Future<void> _saveProfile(
    PatientProfile updated, {
    String? removedAvatarPath,
  }) async {
    setState(() => _isSaving = true);
    try {
      await ref
          .read(patientsProvider.notifier)
          .updatePatient(updated, removedAvatarPath: removedAvatarPath);
      if (!mounted) return;
      setState(() => _isEditing = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Patient profile updated.')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDeleteProfile(PatientProfile patient) async {
    final colors = context.appColors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Patient Profile?'),
        content: Text(
          'Are you sure you want to delete ${patient.fullName} (${patient.hitaayusId})? This removes their profile and emergency contacts from local storage.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: colors.critical),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete Profile'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final nextActiveId = await ref
        .read(patientsProvider.notifier)
        .deletePatient(patient.id);

    if (!mounted) return;
    setState(() => _isEditing = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Removed profile for ${patient.fullName}.')),
    );
    if (nextActiveId == null) {
      context.go(AppRoutes.patientRegistration);
    }
  }

  Future<void> _openContactDialog(
    PatientProfile patient, {
    EmergencyContact? existing,
    bool forcePrimary = false,
  }) async {
    final result = await showDialog<EmergencyContactFormResult>(
      context: context,
      builder: (_) => EmergencyContactDialog(
        existingContact: existing,
        forcePrimary: forcePrimary,
      ),
    );
    if (result == null) return;

    await ref
        .read(emergencyContactsActionsProvider)
        .saveContact(
          patientId: patient.id,
          existingContactId: existing?.id,
          name: result.name,
          relationship: result.relationship,
          phoneNumber: result.phoneNumber,
          isPrimary: result.isPrimary,
        );
  }

  Future<void> _deleteContact(
    PatientProfile patient,
    EmergencyContact contact,
  ) async {
    await ref
        .read(emergencyContactsActionsProvider)
        .deleteContact(patientId: patient.id, contactId: contact.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Removed ${contact.name}.')));
  }

  @override
  Widget build(BuildContext context) {
    final activePatientAsync = ref.watch(activePatientProvider);

    return activePatientAsync.when(
      data: (patient) {
        if (patient == null) {
          return AppEmptyState(
            icon: CupertinoIcons.person_crop_circle_badge_exclam,
            title: 'No Active Patient Profile',
            description: 'Register a new patient profile or select an existing one to view demographics and emergency contacts.',
            actionLabel: 'Register New Patient',
            onAction: () => context.go(AppRoutes.patientRegistration),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PrototypeBanner(),
            const SizedBox(height: AppSpacing.lg),
            if (_isEditing)
              PatientProfileEditCard(
                patient: patient,
                isSaving: _isSaving,
                onPickPhoto: () => ref
                    .read(profilePhotoServiceProvider)
                    .pickAndSaveAvatar(patient.id),
                onDeleteUnusedPhoto: (path) => ref
                    .read(profilePhotoServiceProvider)
                    .deleteManagedAvatar(path),
                onSave: _saveProfile,
                onCancel: () => setState(() => _isEditing = false),
              )
            else
              _ProfileOverviewSection(
                patient: patient,
                onEdit: () => setState(() => _isEditing = true),
                onDelete: () => _confirmDeleteProfile(patient),
              ),
            const SizedBox(height: AppSpacing.xl),
            _EmergencyContactsSection(
              patient: patient,
              onAddContact: (isFirst) =>
                  _openContactDialog(patient, forcePrimary: isFirst),
              onEditContact: (contact) =>
                  _openContactDialog(patient, existing: contact),
              onDeleteContact: (contact) => _deleteContact(patient, contact),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
              title: 'Emergency ID & Permissions',
              subtitle: 'Control what responders can view from your Medical ID',
            ),
            const SizedBox(height: AppSpacing.sm),
            const _EmergencyLinksCard(),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
              title: 'Appearance',
              subtitle:
                  'Choose how Hitaayus adapts to system light or dark themes',
            ),
            const SizedBox(height: AppSpacing.sm),
            const _AppearancePreferencesCard(),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
              title: 'Privacy & Security',
              subtitle:
                  'How local storage and opaque QR tokens protect your data',
            ),
            const SizedBox(height: AppSpacing.sm),
            const _PrivacySecurityCard(),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
              title: 'Account & Profiles',
              subtitle:
                  'Manage local patient profiles or switch workspace role',
            ),
            const SizedBox(height: AppSpacing.sm),
            const _AccountSettingsCard(),
          ],
        );
      },
      loading: () =>
          const AppLoadingState(message: 'Loading patient profile...'),
      error: (error, _) => AppErrorState(
        title: 'Failed to Load Patient Profile',
        description: '$error',
        onRetry: () => ref.invalidate(patientsProvider),
      ),
    );
  }
}

class _ProfileOverviewSection extends StatelessWidget {
  const _ProfileOverviewSection({
    required this.patient,
    required this.onEdit,
    required this.onDelete,
  });

  final PatientProfile patient;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final age = InputValidators.calculateAge(patient.dateOfBirth);

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PatientAvatar(
                fullName: patient.fullName,
                avatarPath: patient.avatarPath,
                bloodGroup: patient.bloodGroup,
                radius: 34,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(patient.fullName, style: textTheme.headlineMedium),
                    const SizedBox(height: AppSpacing.xxs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        StatusPill(
                          label: patient.hitaayusId,
                          tone: StatusPillTone.blue,
                          icon: CupertinoIcons.person_badge_plus,
                        ),
                        StatusPill(
                          label: 'Blood ${patient.bloodGroup}',
                          tone: StatusPillTone.emergency,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          const SizedBox(height: AppSpacing.md),
          _ProfileDetailRow(
            label: 'Date of Birth & Age',
            value:
                '${DateFormatter.formatShortDate(patient.dateOfBirth)} ($age yrs)',
          ),
          _ProfileDetailRow(label: 'Gender', value: patient.gender),
          _ProfileDetailRow(label: 'Mobile Number', value: patient.phoneNumber),
          _ProfileDetailRow(
            label: 'Email Address',
            value: (patient.email?.isNotEmpty ?? false)
                ? patient.email!
                : 'Not provided',
          ),
          _ProfileDetailRow(
            label: 'Address',
            value: (patient.address?.isNotEmpty ?? false)
                ? patient.address!
                : 'Not provided',
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ElevatedButton.icon(
                onPressed: onEdit,
                icon: const Icon(CupertinoIcons.pencil, size: 17),
                label: const Text('Edit Profile'),
              ),
              OutlinedButton.icon(
                onPressed: onDelete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.critical,
                  side: BorderSide(
                    color: colors.critical.withValues(alpha: 0.4),
                  ),
                ),
                icon: const Icon(CupertinoIcons.trash, size: 17),
                label: const Text('Delete Profile'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileDetailRow extends StatelessWidget {
  const _ProfileDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 140, child: Text(label, style: textTheme.bodySmall)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              value,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmergencyContactsSection extends ConsumerWidget {
  const _EmergencyContactsSection({
    required this.patient,
    required this.onAddContact,
    required this.onEditContact,
    required this.onDeleteContact,
  });

  final PatientProfile patient;
  final ValueChanged<bool> onAddContact;
  final ValueChanged<EmergencyContact> onEditContact;
  final ValueChanged<EmergencyContact> onDeleteContact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contactsAsync = ref.watch(patientContactsProvider(patient.id));
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    return contactsAsync.when(
      data: (contacts) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: 'Emergency Contacts',
              subtitle: 'People notified during critical care access',
              trailing: TextButton.icon(
                onPressed: () => onAddContact(contacts.isEmpty),
                icon: const Icon(CupertinoIcons.add, size: 17),
                label: const Text('Add'),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (contacts.isEmpty)
              AppEmptyState(
                icon: CupertinoIcons.phone,
                title: 'No Emergency Contacts',
                description: 'Add at least one trusted contact for emergency responders.',
                actionLabel: 'Add Emergency Contact',
                onAction: () => onAddContact(true),
              )
            else
              for (final contact in contacts) ...[
                SurfaceCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: colors.accentSoft,
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusSm,
                          ),
                        ),
                        child: Icon(
                          CupertinoIcons.phone_fill,
                          color: colors.accent,
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(contact.name, style: textTheme.titleSmall),
                                if (contact.isPrimary)
                                  const StatusPill(
                                    label: 'Primary',
                                    tone: StatusPillTone.blue,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${contact.relationship} • ${contact.phoneNumber}',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit Contact',
                        icon: const Icon(CupertinoIcons.pencil, size: 19),
                        onPressed: () => onEditContact(contact),
                      ),
                      IconButton(
                        tooltip: 'Delete Contact',
                        icon: Icon(
                          CupertinoIcons.trash,
                          size: 19,
                          color: colors.textSecondary,
                        ),
                        onPressed: () => onDeleteContact(contact),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
          ],
        );
      },
      loading: () =>
          const AppLoadingState(message: 'Loading emergency contacts...'),
      error: (error, _) => AppErrorState(
        title: 'Unable to Load Emergency Contacts',
        description: '$error',
        onRetry: () => ref.invalidate(patientContactsProvider(patient.id)),
      ),
    );
  }
}

class _EmergencyLinksCard extends StatelessWidget {
  const _EmergencyLinksCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _SettingsRow(
            icon: CupertinoIcons.qrcode,
            accent: colors.critical,
            accentSoft: colors.criticalSoft,
            title: 'Emergency Profile & QR',
            subtitle:
                'View Medical ID summary, active QR code, or revoke token',
            onTap: () => context.push(AppRoutes.emergencyProfile),
            isFirst: true,
          ),
          const Divider(height: 1),
          _SettingsRow(
            icon: CupertinoIcons.slider_horizontal_3,
            accent: colors.accent,
            accentSoft: colors.accentSoft,
            title: 'Emergency Permissions',
            subtitle: 'Choose which categories responders are allowed to see',
            onTap: () => context.push(AppRoutes.emergencyPermissions),
          ),
          const Divider(height: 1),
          _SettingsRow(
            icon: CupertinoIcons.clock,
            accent: colors.success,
            accentSoft: colors.successSoft,
            title: 'Access History',
            subtitle: 'Review granted and denied emergency lookup attempts',
            onTap: () => context.push(AppRoutes.patientAccessHistory),
            isLast: true,
          ),
        ],
      ),
    );
  }
}

class _AppearancePreferencesCard extends ConsumerWidget {
  const _AppearancePreferencesCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentMode = ref.watch(themeModeProvider);
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                currentMode == ThemeMode.dark
                    ? CupertinoIcons.moon_fill
                    : currentMode == ThemeMode.light
                    ? CupertinoIcons.sun_max_fill
                    : CupertinoIcons.circle_lefthalf_fill,
                size: 20,
                color: colors.accent,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Theme Mode', style: textTheme.titleSmall),
                    Text(
                      'Saved locally in device preferences',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.system,
                  label: Text('System'),
                  icon: Icon(CupertinoIcons.device_phone_portrait, size: 16),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.light,
                  label: Text('Light'),
                  icon: Icon(CupertinoIcons.sun_max, size: 16),
                ),
                ButtonSegment<ThemeMode>(
                  value: ThemeMode.dark,
                  label: Text('Dark'),
                  icon: Icon(CupertinoIcons.moon, size: 16),
                ),
              ],
              selected: {currentMode},
              onSelectionChanged: (selected) {
                ref
                    .read(themeModeProvider.notifier)
                    .setThemeMode(selected.first);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PrivacySecurityCard extends StatelessWidget {
  const _PrivacySecurityCard();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    return SurfaceCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.successSoft,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(
              CupertinoIcons.lock_shield_fill,
              color: colors.success,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Local-Only Demonstration Storage',
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Emergency QR codes store only an opaque reference token—never raw allergies, conditions, or phone numbers. Approved responders still require your active permission switches.',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountSettingsCard extends StatelessWidget {
  const _AccountSettingsCard();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          _SettingsRow(
            icon: CupertinoIcons.person_2,
            accent: colors.accent,
            accentSoft: colors.accentSoft,
            title: 'Switch Patient Profile',
            subtitle: 'Select another locally stored profile on this device',
            onTap: () => context.push(AppRoutes.patientAuth),
            isFirst: true,
          ),
          const Divider(height: 1),
          _SettingsRow(
            icon: CupertinoIcons.person_add,
            accent: colors.success,
            accentSoft: colors.successSoft,
            title: 'Register New Patient',
            subtitle: 'Create an isolated local profile with a new Hitaayus ID',
            onTap: () => context.push(AppRoutes.patientRegistration),
          ),
          const Divider(height: 1),
          _SettingsRow(
            icon: CupertinoIcons.arrow_right_arrow_left,
            accent: colors.textSecondary,
            accentSoft: colors.surfaceSecondary,
            title: 'Switch Workspace Role',
            subtitle:
                'Return to Patient, Emergency Responder, or Admin selection',
            onTap: () => context.go(AppRoutes.roleSelection),
            isLast: true,
          ),
        ],
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.accent,
    required this.accentSoft,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isFirst = false,
    this.isLast = false,
  });

  final IconData icon;
  final Color accent;
  final Color accentSoft;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    return InkWell(
      borderRadius: BorderRadius.vertical(
        top: isFirst ? const Radius.circular(AppSpacing.radiusMd) : Radius.zero,
        bottom: isLast
            ? const Radius.circular(AppSpacing.radiusMd)
            : Radius.zero,
      ),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: accentSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: accent, size: 19),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleSmall),
                  const SizedBox(height: 2),
                  Text(subtitle, style: textTheme.bodySmall),
                ],
              ),
            ),
            Icon(
              CupertinoIcons.chevron_right,
              size: 16,
              color: colors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
