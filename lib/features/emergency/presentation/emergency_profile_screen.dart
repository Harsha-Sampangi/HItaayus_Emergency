import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/features/emergency/application/emergency_providers.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/section_header.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';
import 'package:hitaayus/shared/widgets/patient_avatar.dart';

/// Patient-facing Emergency Profile, token-only QR generator, and summary.
class EmergencyProfileScreen extends ConsumerStatefulWidget {
  const EmergencyProfileScreen({super.key});

  @override
  ConsumerState<EmergencyProfileScreen> createState() =>
      _EmergencyProfileScreenState();
}

class _EmergencyProfileScreenState
    extends ConsumerState<EmergencyProfileScreen> {
  bool _isUpdatingToken = false;

  Future<void> _confirmRevoke(PatientProfile patient) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Revoke Emergency QR Token?'),
        content: Text(
          'Revoking ${patient.emergencyTokenId} immediately disables responder lookups for this QR code. Historical audit logs and medical history remain intact.',
        ),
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
            child: const Text('Revoke Token'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isUpdatingToken = true);
    try {
      await ref.read(emergencyActionsProvider).revokeCurrentToken(patient);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Emergency QR token revoked.')),
      );
    } finally {
      if (mounted) setState(() => _isUpdatingToken = false);
    }
  }

  Future<void> _confirmRegenerate(PatientProfile patient) async {
    if (patient.emergencyTokenId.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Regenerate Emergency QR Token?'),
          content: const Text(
            'Generating a new token immediately invalidates the current QR code. Responders must scan the new token.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Generate New Token'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _isUpdatingToken = true);
    try {
      final newToken = await ref
          .read(emergencyActionsProvider)
          .regenerateToken(patient);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Generated new emergency token: $newToken')),
      );
    } finally {
      if (mounted) setState(() => _isUpdatingToken = false);
    }
  }

  Future<void> _copyToken(String tokenId) async {
    await Clipboard.setData(ClipboardData(text: tokenId));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Opaque emergency token copied.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final patientAsync = ref.watch(activePatientProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Emergency Profile & QR',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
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
      body: ResponsiveScaffoldBody(
        child: patientAsync.when(
          data: (patient) {
            if (patient == null) {
              return AppEmptyState(
                icon: CupertinoIcons.person_crop_circle_badge_exclam,
                title: 'No Active Patient Profile',
                description: 'Select or register a patient profile to generate an emergency QR badge.',
                actionLabel: 'Register New Patient',
                onAction: () => context.go(AppRoutes.patientRegistration),
              );
            }

            final permAsync = ref.watch(
              emergencyPermissionForPatientProvider(patient.id),
            );
            final summaryAsync = ref.watch(
              medicalHistorySummaryForPatientProvider(patient.id),
            );
            final contactsAsync = ref.watch(
              patientContactsProvider(patient.id),
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PrototypeBanner(
                  message: 'Privacy-by-Design QR • The QR code stores only an opaque emergency reference token—never personal or medical details.',
                ),
                const SizedBox(height: AppSpacing.md),
                _PatientIdentityCard(patient: patient),
                const SizedBox(height: AppSpacing.lg),
                _QrTokenCard(
                  patient: patient,
                  permission: permAsync.asData?.value,
                  isBusy: _isUpdatingToken,
                  onCopyToken: patient.emergencyTokenId.isEmpty
                      ? null
                      : () => _copyToken(patient.emergencyTokenId),
                  onRevoke: patient.emergencyTokenId.isEmpty
                      ? null
                      : () => _confirmRevoke(patient),
                  onRegenerate: () => _confirmRegenerate(patient),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            context.push(AppRoutes.emergencyPermissions),
                        icon: const Icon(
                          CupertinoIcons.slider_horizontal_3,
                          size: 17,
                        ),
                        label: const Text('Permissions'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            context.push(AppRoutes.patientAccessHistory),
                        icon: const Icon(CupertinoIcons.clock, size: 17),
                        label: const Text('Access History'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(
                  title: 'Emergency Profile Summary',
                  subtitle: 'Shows what responders can see when permitted by your settings',
                ),
                const SizedBox(height: AppSpacing.sm),
                _EmergencySummaryBody(
                  patient: patient,
                  permissionAsync: permAsync,
                  summaryAsync: summaryAsync,
                  contactsAsync: contactsAsync,
                ),
              ],
            );
          },
          loading: () =>
              const AppLoadingState(message: 'Loading emergency profile...'),
          error: (error, _) => AppErrorState(
            title: 'Patient Unavailable',
            description: '$error',
            onRetry: () => ref.invalidate(patientsProvider),
          ),
        ),
      ),
    );
  }
}

class _PatientIdentityCard extends StatelessWidget {
  const _PatientIdentityCard({required this.patient});

  final PatientProfile patient;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: colors.critical.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                CupertinoIcons.staroflife_fill,
                size: 14,
                color: colors.critical,
              ),
              const SizedBox(width: 6),
              Text(
                'MEDICAL ID',
                style: textTheme.labelMedium?.copyWith(
                  color: colors.critical,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              PatientAvatar(
                fullName: patient.fullName,
                avatarPath: patient.avatarPath,
                bloodGroup: patient.bloodGroup,
                radius: 26,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(patient.fullName, style: textTheme.titleLarge),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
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
        ],
      ),
    );
  }
}

class _QrTokenCard extends StatelessWidget {
  const _QrTokenCard({
    required this.patient,
    required this.permission,
    required this.isBusy,
    required this.onCopyToken,
    required this.onRevoke,
    required this.onRegenerate,
  });

  final PatientProfile patient;
  final EmergencyPermission? permission;
  final bool isBusy;
  final VoidCallback? onCopyToken;
  final VoidCallback? onRevoke;
  final VoidCallback onRegenerate;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final hasActiveToken = patient.emergencyTokenId.isNotEmpty;
    final qrEnabled = permission?.isQrAccessEnabled ?? true;

    return SurfaceCard(
      borderColor: hasActiveToken
          ? colors.accent.withValues(alpha: 0.35)
          : colors.critical.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Emergency Reference QR',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
              StatusPill(
                label: !hasActiveToken
                    ? 'Revoked'
                    : (qrEnabled ? 'Active' : 'Access Paused'),
                tone: !hasActiveToken
                    ? StatusPillTone.emergency
                    : (qrEnabled
                          ? StatusPillTone.success
                          : StatusPillTone.warning),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (!hasActiveToken)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: colors.criticalSoft.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              ),
              child: Column(
                children: [
                  Icon(CupertinoIcons.qrcode, size: 48, color: colors.critical),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Current Emergency Token Revoked',
                    style: textTheme.titleSmall?.copyWith(
                      color: colors.critical,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Previous QR codes no longer resolve. Generate a new token when ready to restore emergency QR access.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(color: colors.border),
              ),
              child: QrImageView(
                key: const Key('emergency_qr_view'),
                data: patient.emergencyTokenId,
                version: QrVersions.auto,
                size: 184,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Color(0xFF0F172A),
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SelectableText(
              patient.emergencyTokenId,
              style: textTheme.titleSmall?.copyWith(
                color: colors.accent,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Hitaayus ID: ${patient.hitaayusId} • Token is not an auth credential',
              style: textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.center,
            children: [
              if (hasActiveToken)
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onCopyToken,
                  icon: const Icon(CupertinoIcons.doc_on_doc, size: 16),
                  label: const Text('Copy Token'),
                ),
              if (hasActiveToken)
                OutlinedButton.icon(
                  onPressed: isBusy ? null : onRevoke,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.critical,
                    side: BorderSide(
                      color: colors.critical.withValues(alpha: 0.4),
                    ),
                  ),
                  icon: const Icon(CupertinoIcons.nosign, size: 16),
                  label: const Text('Revoke QR'),
                ),
              ElevatedButton.icon(
                onPressed: isBusy ? null : onRegenerate,
                icon: const Icon(CupertinoIcons.refresh, size: 17),
                label: Text(
                  hasActiveToken ? 'Regenerate QR' : 'Generate New QR Token',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmergencySummaryBody extends StatelessWidget {
  const _EmergencySummaryBody({
    required this.patient,
    required this.permissionAsync,
    required this.summaryAsync,
    required this.contactsAsync,
  });

  final PatientProfile patient;
  final AsyncValue<EmergencyPermission> permissionAsync;
  final AsyncValue<MedicalHistorySummary> summaryAsync;
  final AsyncValue<List<EmergencyContact>> contactsAsync;

  @override
  Widget build(BuildContext context) {
    return permissionAsync.when(
      data: (permission) {
        return summaryAsync.when(
          data: (summary) {
            final severeAllergies = summary.allergies
                .where((a) => a.severity == AllergySeverity.severe)
                .toList();
            final otherAllergies = summary.allergies
                .where((a) => a.severity != AllergySeverity.severe)
                .toList();
            final activeMeds = summary.medications
                .where((m) => m.isActive)
                .toList();
            final contacts = contactsAsync.asData?.value ?? const [];

            return Column(
              children: [
                _SummarySectionCard(
                  title: 'Blood Group',
                  isShared:
                      permission.isQrAccessEnabled &&
                      permission.shareBloodGroup,
                  child: Text(
                    'Blood Group: ${patient.bloodGroup}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.appColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _SummarySectionCard(
                  title: 'Severe & Other Allergies',
                  isShared:
                      permission.isQrAccessEnabled && permission.shareAllergies,
                  highlightBorder: severeAllergies.isNotEmpty,
                  child: summary.allergies.isEmpty
                      ? const Text('No allergies recorded.')
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (severeAllergies.isNotEmpty) ...[
                              Text(
                                'Severe Allergies (${severeAllergies.length})',
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(
                                      color: context.appColors.critical,
                                    ),
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              for (final a in severeAllergies)
                                Text('• ${a.allergen} — ${a.reaction}'),
                              if (otherAllergies.isNotEmpty)
                                const SizedBox(height: AppSpacing.sm),
                            ],
                            if (otherAllergies.isNotEmpty) ...[
                              Text(
                                'Other Allergies (${otherAllergies.length})',
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                              const SizedBox(height: AppSpacing.xxs),
                              for (final a in otherAllergies)
                                Text(
                                  '• ${a.allergen} (${a.severity.label}) — ${a.reaction}',
                                ),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _SummarySectionCard(
                  title: 'Medical Conditions',
                  isShared:
                      permission.isQrAccessEnabled &&
                      permission.shareConditions,
                  child: summary.conditions.isEmpty
                      ? const Text('No conditions recorded.')
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final c in summary.conditions)
                              Text(
                                '• ${c.name} (${c.status.label}, ${c.severity.label})',
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _SummarySectionCard(
                  title: 'Current Medications',
                  isShared:
                      permission.isQrAccessEnabled &&
                      permission.shareMedications,
                  child: activeMeds.isEmpty
                      ? const Text('No active medications recorded.')
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final m in activeMeds)
                              Text(
                                '• ${m.name}${m.strength.isNotEmpty ? ' ${m.strength}' : ''} — ${m.dosage}, ${m.frequency}',
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _SummarySectionCard(
                  title: 'Previous Surgeries',
                  isShared:
                      permission.isQrAccessEnabled && permission.shareSurgeries,
                  child: summary.surgeries.isEmpty
                      ? const Text('No surgical history recorded.')
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final s in summary.surgeries)
                              Text(
                                '• ${s.procedureName} (${DateFormatter.formatShortDate(s.performedDate)})',
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _SummarySectionCard(
                  title: 'Emergency Contacts',
                  isShared:
                      permission.isQrAccessEnabled &&
                      permission.shareEmergencyContacts,
                  child: contacts.isEmpty
                      ? const Text('No emergency contacts recorded.')
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final c in contacts)
                              Text(
                                '• ${c.name} (${c.relationship}): ${c.phoneNumber}',
                              ),
                          ],
                        ),
                ),
              ],
            );
          },
          loading: () =>
              const AppLoadingState(message: 'Loading medical summary...'),
          error: (e, _) =>
              AppErrorState(title: 'Summary Error', description: '$e'),
        );
      },
      loading: () => const AppLoadingState(message: 'Loading permissions...'),
      error: (e, _) =>
          AppErrorState(title: 'Permissions Error', description: '$e'),
    );
  }
}

class _SummarySectionCard extends StatelessWidget {
  const _SummarySectionCard({
    required this.title,
    required this.isShared,
    required this.child,
    this.highlightBorder = false,
  });

  final String title;
  final bool isShared;
  final Widget child;
  final bool highlightBorder;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: highlightBorder && isShared
          ? colors.critical.withValues(alpha: 0.45)
          : colors.border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xxs,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                StatusPill(
                  label: isShared ? 'Shared via QR' : 'Hidden',
                  tone: isShared ? StatusPillTone.teal : StatusPillTone.neutral,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          child,
        ],
      ),
    );
  }
}
