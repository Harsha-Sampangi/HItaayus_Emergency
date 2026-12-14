import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/features/emergency/application/emergency_access_service.dart';
import 'package:hitaayus/features/emergency/application/emergency_providers.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/section_header.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';
import 'package:material_ui/material_ui.dart';

/// Critical-first Emergency Medical ID view for responders with distinct
/// access-denied states and strict permission enforcement.
class EmergencyAccessResultScreen extends ConsumerWidget {
  const EmergencyAccessResultScreen({super.key});

  Future<void> _handleContactAction(
    BuildContext context,
    EmergencyContact contact,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Contact ${contact.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${contact.relationship} • ${contact.phoneNumber}'),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Demo mode does not place automatic phone calls. You can copy the number to your device dialer.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: contact.phoneNumber));
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Copied ${contact.phoneNumber} to clipboard.'),
                ),
              );
            },
            icon: const Icon(CupertinoIcons.doc_on_doc, size: 16),
            label: const Text('Copy Number'),
          ),
        ],
      ),
    );
  }

  String _denialHeadline(EmergencyDenialReason? reason) {
    return switch (reason) {
      EmergencyDenialReason.malformedPayload => 'Invalid QR Token Format',
      EmergencyDenialReason.unknownToken => 'Unrecognized Emergency Token',
      EmergencyDenialReason.revokedToken => 'Emergency Token Revoked',
      EmergencyDenialReason.responderNotApproved =>
        'Responder Verification Required',
      EmergencyDenialReason.qrAccessDisabled =>
        'Emergency Access Disabled by Patient',
      EmergencyDenialReason.noCategoriesPermitted =>
        'No Categories Permitted by Patient',
      _ => 'Access Denied',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decision = ref.watch(latestEmergencyDecisionProvider);
    final activeResponder = ref.watch(activeResponderProvider).asData?.value;
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    final isResponderBlocked =
        activeResponder != null && !activeResponder.isApproved;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency Access Result'),
        actions: [
          TextButton(
            onPressed: () => context.go(AppRoutes.responderDashboard),
            child: const Text('Done'),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: ResponsiveScaffoldBody(
        maxWidth: 860,
        child: isResponderBlocked
            ? AppErrorState(
                title:
                    activeResponder.verificationStatus ==
                        ResponderVerificationStatus.rejected
                    ? 'Responder Verification Rejected'
                    : 'Responder Approval Pending',
                description:
                    '${activeResponder.fullName} (${activeResponder.verificationStatus.label}) is not approved to view emergency records.',
                actionLabel: 'Back to Responder Dashboard',
                onRetry: () => context.go(AppRoutes.responderDashboard),
              )
            : decision == null
            ? AppEmptyState(
                icon: CupertinoIcons.qrcode_viewfinder,
                title: 'No Emergency Lookup Performed',
                description: 'Scan a patient QR code or enter a token manually to view permitted emergency details.',
                actionLabel: 'Open Scanner',
                onAction: () => context.go(AppRoutes.qrScanner),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PrototypeBanner(
                    message: 'Simulated Emergency Access Demonstration • Audit event recorded locally.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _AccessOutcomeHeader(decision: decision),
                  const SizedBox(height: AppSpacing.lg),
                  if (!decision.isGranted || decision.snapshot == null)
                    SurfaceCard(
                      borderColor: colors.critical,
                      backgroundColor: colors.criticalSoft.withValues(
                        alpha: 0.45,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                CupertinoIcons.lock_shield_fill,
                                color: colors.critical,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  _denialHeadline(decision.denialReason),
                                  style: textTheme.titleLarge?.copyWith(
                                    color: colors.critical,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            decision.denialReason?.message ??
                                'Access could not be granted.',
                            style: textTheme.bodyLarge,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'No patient medical data is disclosed for denied attempts. This event has been logged.',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    )
                  else
                    _PermittedSnapshotView(
                      snapshot: decision.snapshot!,
                      onContactTap: (c) => _handleContactAction(context, c),
                    ),
                ],
              ),
      ),
    );
  }
}

class _AccessOutcomeHeader extends StatelessWidget {
  const _AccessOutcomeHeader({required this.decision});

  final EmergencyAccessDecision decision;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final log = decision.auditLog;
    final granted = decision.isGranted;

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Responder: ${log.responderName}',
                  style: textTheme.titleMedium,
                ),
              ),
              StatusPill(
                label: granted ? 'Access Granted' : 'Access Denied',
                tone: granted
                    ? StatusPillTone.success
                    : StatusPillTone.emergency,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            '${log.accessMethod} • ${DateFormatter.formatDateTime(log.accessedAt)}',
            style: textTheme.bodySmall,
          ),
          if (granted && decision.snapshot != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final c in decision.snapshot!.grantedCategories)
                  StatusPill(label: c.label, tone: StatusPillTone.blue),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Critical-first Apple Medical ID clinical layout:
/// 1. Patient identity
/// 2. Prominent critical medical alerts (severe allergies)
/// 3. Allergies
/// 4. Medical conditions
/// 5. Blood group
/// 6. Current medications
/// 7. Previous surgeries
/// 8. Emergency contacts
class _PermittedSnapshotView extends StatelessWidget {
  const _PermittedSnapshotView({
    required this.snapshot,
    required this.onContactTap,
  });

  final PermittedEmergencySnapshot snapshot;
  final ValueChanged<EmergencyContact> onContactTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Patient Identity
        SurfaceCard(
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
                    'EMERGENCY MEDICAL ID',
                    style: textTheme.labelMedium?.copyWith(
                      color: colors.critical,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(snapshot.patientName, style: textTheme.headlineMedium),
              const SizedBox(height: 2),
              Text(
                'Hitaayus ID: ${snapshot.hitaayusId}',
                style: textTheme.labelMedium?.copyWith(color: colors.accent),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // 2. Prominent Critical Medical Alerts (Severe Allergies)
        if (snapshot.isGranted(EmergencyCategory.allergies) &&
            snapshot.severeAllergies.isNotEmpty) ...[
          SurfaceCard(
            borderColor: colors.critical,
            backgroundColor: colors.criticalSoft.withValues(alpha: 0.55),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      CupertinoIcons.exclamationmark_triangle_fill,
                      color: colors.critical,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      'CRITICAL ALERT • Severe Allergies',
                      style: textTheme.titleMedium?.copyWith(
                        color: colors.critical,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                for (final a in snapshot.severeAllergies)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '• ${a.allergen} (${a.category.label}) — ${a.reaction}',
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],

        // 3. Allergies
        if (snapshot.isGranted(EmergencyCategory.allergies))
          _ExpandableClinicalSection(
            title: 'Allergies',
            icon: CupertinoIcons.exclamationmark_triangle,
            initiallyExpanded: true,
            child:
                snapshot.severeAllergies.isEmpty &&
                    snapshot.otherAllergies.isEmpty
                ? const Text('Negative: No allergies recorded.')
                : snapshot.otherAllergies.isEmpty
                ? const Text('No other non-severe allergies recorded.')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final a in snapshot.otherAllergies)
                        Text(
                          '• ${a.allergen} (${a.severity.label}) — ${a.reaction}',
                        ),
                    ],
                  ),
          )
        else
          const _RestrictedNoticeCard(categoryLabel: 'Allergies'),
        const SizedBox(height: AppSpacing.sm),

        // 4. Medical Conditions
        if (snapshot.isGranted(EmergencyCategory.conditions))
          _ExpandableClinicalSection(
            title: 'Medical Conditions',
            icon: CupertinoIcons.heart,
            initiallyExpanded: true,
            child: snapshot.conditions.isEmpty
                ? const Text('No conditions recorded.')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final c in snapshot.conditions)
                        Text(
                          '• ${c.name} (${c.status.label}, ${c.severity.label})',
                        ),
                    ],
                  ),
          )
        else
          const _RestrictedNoticeCard(categoryLabel: 'Medical Conditions'),
        const SizedBox(height: AppSpacing.sm),

        // 5. Blood Group (solid high-contrast surface)
        if (snapshot.isGranted(EmergencyCategory.bloodGroup))
          SurfaceCard(
            borderColor: colors.critical.withValues(alpha: 0.35),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.criticalSoft,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Icon(
                    CupertinoIcons.drop_fill,
                    color: colors.critical,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text('Blood Group', style: textTheme.titleMedium),
                ),
                Text(
                  snapshot.bloodGroup ?? 'Not recorded',
                  style: textTheme.headlineMedium?.copyWith(
                    color: colors.critical,
                  ),
                ),
              ],
            ),
          )
        else
          const _RestrictedNoticeCard(categoryLabel: 'Blood Group'),
        const SizedBox(height: AppSpacing.sm),

        // 6. Current Medications
        if (snapshot.isGranted(EmergencyCategory.medications))
          _ExpandableClinicalSection(
            title: 'Current Medications',
            icon: CupertinoIcons.capsule,
            initiallyExpanded: true,
            child: snapshot.medications.isEmpty
                ? const Text('No active medications recorded.')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final m in snapshot.medications)
                        Text(
                          '• ${m.name}${m.strength.isNotEmpty ? ' ${m.strength}' : ''} — ${m.dosage}, ${m.frequency}',
                        ),
                    ],
                  ),
          )
        else
          const _RestrictedNoticeCard(categoryLabel: 'Current Medications'),
        const SizedBox(height: AppSpacing.sm),

        // 7. Previous Surgeries
        if (snapshot.isGranted(EmergencyCategory.surgeries))
          _ExpandableClinicalSection(
            title: 'Previous Surgeries',
            icon: CupertinoIcons.bandage,
            initiallyExpanded: true,
            child: snapshot.surgeries.isEmpty
                ? const Text('No previous surgeries recorded.')
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final s in snapshot.surgeries)
                        Text(
                          '• ${s.procedureName} (${DateFormatter.formatShortDate(s.performedDate)})',
                        ),
                    ],
                  ),
          )
        else
          const _RestrictedNoticeCard(categoryLabel: 'Previous Surgeries'),
        const SizedBox(height: AppSpacing.lg),

        // 8. Emergency Contacts
        const SectionHeader(
          title: 'Emergency Contacts',
          subtitle: 'User-initiated contact lookup only (no automatic calls)',
        ),
        const SizedBox(height: AppSpacing.sm),
        if (snapshot.isGranted(EmergencyCategory.emergencyContacts))
          if (snapshot.emergencyContacts.isEmpty)
            const SurfaceCard(child: Text('No emergency contacts recorded.'))
          else
            for (final contact in snapshot.emergencyContacts) ...[
              SurfaceCard(
                onTap: () => onContactTap(contact),
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.phone_fill,
                      color: colors.accent,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(contact.name, style: textTheme.titleSmall),
                          Text(
                            '${contact.relationship} • ${contact.phoneNumber}',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const StatusPill(
                      label: 'Contact',
                      tone: StatusPillTone.blue,
                      icon: CupertinoIcons.phone,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
            ]
        else
          const _RestrictedNoticeCard(categoryLabel: 'Emergency Contacts'),
      ],
    );
  }
}

class _ExpandableClinicalSection extends StatelessWidget {
  const _ExpandableClinicalSection({
    required this.title,
    required this.icon,
    required this.child,
    this.initiallyExpanded = true,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 2,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          leading: Icon(icon, size: 20, color: colors.accent),
          title: Text(title, style: textTheme.titleMedium),
          children: [SizedBox(width: double.infinity, child: child)],
        ),
      ),
    );
  }
}

class _RestrictedNoticeCard extends StatelessWidget {
  const _RestrictedNoticeCard({required this.categoryLabel});

  final String categoryLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return SurfaceCard(
      backgroundColor: colors.surfaceSecondary,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(CupertinoIcons.eye_slash, size: 18, color: colors.textSecondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              '$categoryLabel — Restricted by patient permissions',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
