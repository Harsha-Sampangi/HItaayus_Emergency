import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/utils/responsive.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/features/medical_history/application/medical_history_providers.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/section_header.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';
import 'package:hitaayus/shared/widgets/patient_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// Apple Health-inspired Home view for the active patient in the exact 5-section order:
/// 1. Personalised greeting
/// 2. Medical ID card
/// 3. Health Summary
/// 4. Quick Actions
/// 5. Recent Activity
class PatientHomeTab extends ConsumerWidget {
  const PatientHomeTab({
    super.key,
    required this.patient,
    required this.totalProfilesCount,
    required this.onOpenMedicalHistoryTab,
  });

  final PatientProfile patient;
  final int totalProfilesCount;
  final VoidCallback onOpenMedicalHistoryTab;

  String _timeGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning,';
    if (hour < 17) return 'Good afternoon,';
    return 'Good evening,';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final summaryAsync = ref.watch(
      medicalHistorySummaryForPatientProvider(patient.id),
    );
    final isWide = Responsive.isTabletOrLarger(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PrototypeBanner(),
        const SizedBox(height: AppSpacing.lg),

        // 1. Personalised greeting
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _timeGreeting(),
              style: textTheme.bodyLarge?.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(patient.fullName, style: textTheme.headlineLarge),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              'Your personal health records and Medical ID stay stored locally on this device.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            StatusPill(
              label:
                  '$totalProfilesCount Local ${totalProfilesCount == 1 ? 'Profile' : 'Profiles'}',
              tone: StatusPillTone.neutral,
              icon: CupertinoIcons.person_2,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),

        // 2. Medical ID card (solid high-contrast medical surface)
        _MedicalIdOverviewCard(
          patient: patient,
          onOpenMedicalId: () => context.push(AppRoutes.emergencyProfile),
        ),
        const SizedBox(height: AppSpacing.xl),

        // 3. Health Summary
        const SectionHeader(
          title: 'Health Summary',
          subtitle: 'Live counts from your locally stored medical history',
        ),
        const SizedBox(height: AppSpacing.sm),
        summaryAsync.when(
          data: (summary) =>
              _HealthSummaryGrid(summary: summary, isWide: isWide),
          loading: () =>
              const AppLoadingState(message: 'Loading health summary...'),
          error: (error, _) => AppErrorState(
            title: 'Could Not Load Health Summary',
            description: '$error',
            onRetry: () => ref.invalidate(
              medicalHistorySummaryForPatientProvider(patient.id),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // 4. Quick Actions (exact 3 items per specification)
        const SectionHeader(
          title: 'Quick Actions',
          subtitle:
              'Fast access to your Medical ID, prescriptions, and history',
        ),
        const SizedBox(height: AppSpacing.sm),
        _QuickActionsSection(
          isWide: isWide,
          onViewEmergencyQr: () => context.push(AppRoutes.emergencyProfile),
          onViewPrescriptions: () =>
              context.push(AppRoutes.medicalPrescriptions),
          onViewCompleteHistory: onOpenMedicalHistoryTab,
        ),
        const SizedBox(height: AppSpacing.xl),

        // 5. Recent Activity
        const SectionHeader(
          title: 'Recent Activity',
          subtitle: 'Latest updates in your personal medical records',
        ),
        const SizedBox(height: AppSpacing.sm),
        summaryAsync.when(
          data: (summary) => _RecentActivitySection(summary: summary),
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _MedicalIdOverviewCard extends StatelessWidget {
  const _MedicalIdOverviewCard({
    required this.patient,
    required this.onOpenMedicalId,
  });

  final PatientProfile patient;
  final VoidCallback onOpenMedicalId;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final hasToken = patient.emergencyTokenId.isNotEmpty;

    return SurfaceCard(
      borderColor: colors.critical.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: colors.criticalSoft,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.staroflife_fill,
                        size: 13,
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
                ),
                StatusPill(
                  label: hasToken ? 'QR Active' : 'QR Revoked',
                  tone: hasToken
                      ? StatusPillTone.success
                      : StatusPillTone.warning,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              PatientAvatar(
                fullName: patient.fullName,
                avatarPath: patient.avatarPath,
                bloodGroup: patient.bloodGroup,
                radius: 30,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(patient.fullName, style: textTheme.titleLarge),
                    const SizedBox(height: 3),
                    Text(
                      patient.hitaayusId,
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.accent,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        if (patient.bloodGroup.trim().isNotEmpty)
                          StatusPill(
                            label: 'Blood Group ${patient.bloodGroup}',
                            tone: StatusPillTone.emergency,
                            icon: CupertinoIcons.drop_fill,
                          )
                        else
                          const StatusPill(
                            label: 'Blood Group Not Set',
                            tone: StatusPillTone.neutral,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ElevatedButton.icon(
                onPressed: onOpenMedicalId,
                icon: const Icon(CupertinoIcons.qrcode, size: 18),
                label: const Text('Open Medical ID'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push(AppRoutes.emergencyPermissions),
                icon: const Icon(CupertinoIcons.slider_horizontal_3, size: 18),
                label: const Text('Permissions'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HealthSummaryGrid extends StatelessWidget {
  const _HealthSummaryGrid({required this.summary, required this.isWide});

  final MedicalHistorySummary summary;
  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    final cards = [
      _SummaryMetricCard(
        title: 'Medical Conditions',
        count: summary.conditions.length,
        subtitle: summary.conditions.isEmpty
            ? 'None added'
            : '${summary.activeConditionsCount} active',
        icon: CupertinoIcons.heart_fill,
        accent: colors.accent,
        accentSoft: colors.accentSoft,
        onTap: () => context.push(AppRoutes.medicalConditions),
      ),
      _SummaryMetricCard(
        title: 'Allergies',
        count: summary.allergies.length,
        subtitle: summary.severeAllergiesCount > 0
            ? '${summary.severeAllergiesCount} severe alert'
            : (summary.allergies.isEmpty ? 'None recorded' : 'Recorded'),
        icon: CupertinoIcons.exclamationmark_triangle_fill,
        accent: summary.severeAllergiesCount > 0
            ? colors.critical
            : colors.warning,
        accentSoft: summary.severeAllergiesCount > 0
            ? colors.criticalSoft
            : colors.warningSoft,
        onTap: () => context.push(AppRoutes.medicalAllergies),
      ),
      _SummaryMetricCard(
        title: 'Medications',
        count: summary.medications.length,
        subtitle: summary.medications.isEmpty
            ? 'None added'
            : '${summary.activeMedicationsCount} active',
        icon: CupertinoIcons.capsule_fill,
        accent: colors.success,
        accentSoft: colors.successSoft,
        onTap: () => context.push(AppRoutes.medicalMedications),
      ),
      _SummaryMetricCard(
        title: 'Diagnostic Reports',
        count: summary.diagnosticReports.length,
        subtitle: summary.diagnosticReports.isEmpty
            ? 'No reports yet'
            : 'Lab & imaging',
        icon: CupertinoIcons.lab_flask_solid,
        accent: colors.accent,
        accentSoft: colors.accentSoft,
        onTap: () => context.push(AppRoutes.medicalReports),
      ),
    ];

    if (isWide) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            Expanded(child: cards[i]),
            if (i < cards.length - 1) const SizedBox(width: AppSpacing.sm),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: cards[3]),
          ],
        ),
      ],
    );
  }
}

class _SummaryMetricCard extends StatelessWidget {
  const _SummaryMetricCard({
    required this.title,
    required this.count,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.accentSoft,
    required this.onTap,
  });

  final String title;
  final int count;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Color accentSoft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accentSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const Spacer(),
              Text(
                '$count',
                style: textTheme.headlineMedium?.copyWith(color: accent),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: textTheme.titleSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _QuickActionsSection extends StatelessWidget {
  const _QuickActionsSection({
    required this.isWide,
    required this.onViewEmergencyQr,
    required this.onViewPrescriptions,
    required this.onViewCompleteHistory,
  });

  final bool isWide;
  final VoidCallback onViewEmergencyQr;
  final VoidCallback onViewPrescriptions;
  final VoidCallback onViewCompleteHistory;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final items = [
      _QuickActionTile(
        title: 'View Emergency QR',
        subtitle: 'Open Medical ID, permissions & opaque QR token',
        icon: CupertinoIcons.qrcode_viewfinder,
        accent: colors.critical,
        accentSoft: colors.criticalSoft,
        onTap: onViewEmergencyQr,
      ),
      _QuickActionTile(
        title: 'View Prescriptions',
        subtitle: 'Inspect saved prescription records & attachments',
        icon: CupertinoIcons.doc_text_fill,
        accent: colors.accent,
        accentSoft: colors.accentSoft,
        onTap: onViewPrescriptions,
      ),
      _QuickActionTile(
        title: 'View Complete Medical History',
        subtitle: 'Browse all six health record categories',
        icon: CupertinoIcons.folder_fill,
        accent: colors.success,
        accentSoft: colors.successSoft,
        onTap: onViewCompleteHistory,
      ),
    ];

    if (isWide) {
      return Row(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            Expanded(child: items[i]),
            if (i < items.length - 1) const SizedBox(width: AppSpacing.sm),
          ],
        ],
      );
    }

    return Column(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          items[i],
          if (i < items.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.accentSoft,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Color accentSoft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accentSoft,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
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
    );
  }
}

class _RecentActivityEntry {
  const _RecentActivityEntry({
    required this.title,
    required this.category,
    required this.updatedAt,
    required this.icon,
    required this.route,
    this.isAlert = false,
  });

  final String title;
  final String category;
  final DateTime updatedAt;
  final IconData icon;
  final String route;
  final bool isAlert;
}

class _RecentActivitySection extends StatelessWidget {
  const _RecentActivitySection({required this.summary});

  final MedicalHistorySummary summary;

  List<_RecentActivityEntry> _buildEntries() {
    final entries = <_RecentActivityEntry>[
      for (final c in summary.conditions)
        _RecentActivityEntry(
          title: c.name,
          category: 'Condition • ${c.status.label}',
          updatedAt: c.updatedAt,
          icon: CupertinoIcons.heart,
          route: AppRoutes.medicalConditions,
        ),
      for (final a in summary.allergies)
        _RecentActivityEntry(
          title: a.allergen,
          category: 'Allergy • ${a.severity.label}',
          updatedAt: a.updatedAt,
          icon: CupertinoIcons.exclamationmark_triangle,
          route: AppRoutes.medicalAllergies,
          isAlert: a.severity == AllergySeverity.severe,
        ),
      for (final m in summary.medications)
        _RecentActivityEntry(
          title: '${m.name}${m.strength.isNotEmpty ? ' (${m.strength})' : ''}',
          category: m.isActive ? 'Medication • Active' : 'Medication • Past',
          updatedAt: m.updatedAt,
          icon: CupertinoIcons.capsule,
          route: AppRoutes.medicalMedications,
        ),
      for (final s in summary.surgeries)
        _RecentActivityEntry(
          title: s.procedureName,
          category: 'Surgery • ${s.facilityName}',
          updatedAt: s.updatedAt,
          icon: CupertinoIcons.bandage,
          route: AppRoutes.medicalSurgeries,
        ),
      for (final rx in summary.prescriptions)
        _RecentActivityEntry(
          title: rx.title,
          category: 'Prescription • ${rx.prescriberName}',
          updatedAt: rx.updatedAt,
          icon: CupertinoIcons.doc_text,
          route: AppRoutes.medicalPrescriptions,
        ),
      for (final rep in summary.diagnosticReports)
        _RecentActivityEntry(
          title: rep.title,
          category: 'Report • ${rep.category}',
          updatedAt: rep.updatedAt,
          icon: CupertinoIcons.lab_flask,
          route: AppRoutes.medicalReports,
        ),
    ];

    entries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return entries.take(5).toList();
  }

  @override
  Widget build(BuildContext context) {
    final entries = _buildEntries();
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    if (entries.isEmpty) {
      return SurfaceCard(
        child: Row(
          children: [
            const Text('🩺', style: TextStyle(fontSize: 28)),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No Recent Medical Activity',
                    style: textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Records you add in Medical History will appear here automatically.',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (int i = 0; i < entries.length; i++) ...[
            InkWell(
              borderRadius: BorderRadius.vertical(
                top: i == 0
                    ? const Radius.circular(AppSpacing.radiusMd)
                    : Radius.zero,
                bottom: i == entries.length - 1
                    ? const Radius.circular(AppSpacing.radiusMd)
                    : Radius.zero,
              ),
              onTap: () => context.push(entries[i].route),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm + 4,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: entries[i].isAlert
                            ? colors.criticalSoft
                            : colors.accentSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        entries[i].icon,
                        size: 18,
                        color: entries[i].isAlert
                            ? colors.critical
                            : colors.accent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entries[i].title,
                            style: textTheme.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${entries[i].category} • Updated ${DateFormatter.formatShortDate(entries[i].updatedAt)}',
                            style: textTheme.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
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
            ),
            if (i < entries.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}
