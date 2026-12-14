import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/date_formatter.dart';
import 'package:hitaayus/core/utils/responsive.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/features/emergency/application/emergency_providers.dart';
import 'package:hitaayus/shared/components/liquid_glass.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/section_header.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';
import 'package:material_ui/material_ui.dart';

enum _ResponderFilter { all, pending, approved, rejected }

enum _AuditFilter { all, granted, denied }

/// Apple-inspired Administrator console for responder governance and audit logs.
class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  _ResponderFilter _responderFilter = _ResponderFilter.all;
  _AuditFilter _auditFilter = _AuditFilter.all;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _updateResponderStatus(
    ResponderProfile responder,
    ResponderVerificationStatus status,
  ) async {
    await ref
        .read(emergencyActionsProvider)
        .setResponderVerification(responderId: responder.id, status: status);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${responder.fullName} marked as ${status.label}.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final respondersAsync = ref.watch(respondersListProvider);
    final logsAsync = ref.watch(auditLogsSummaryProvider);
    final patientsAsync = ref.watch(patientsProvider);
    final isWide = Responsive.isTabletOrLarger(context);
    final colors = context.appColors;
    final textTheme = Theme.of(context).textTheme;

    final patientNamesById = <String, String>{
      for (final p in patientsAsync.asData?.value ?? const <PatientProfile>[])
        p.id: '${p.fullName} (${p.hitaayusId})',
    };

    final query = _searchQuery.trim().toLowerCase();

    final respondersSection = respondersAsync.when(
      data: (responders) {
        final approvedCount = responders
            .where(
              (r) =>
                  r.verificationStatus == ResponderVerificationStatus.approved,
            )
            .length;
        final pendingCount = responders
            .where(
              (r) =>
                  r.verificationStatus == ResponderVerificationStatus.pending,
            )
            .length;
        final rejectedCount = responders
            .where(
              (r) =>
                  r.verificationStatus == ResponderVerificationStatus.rejected,
            )
            .length;

        final filteredByStatus = switch (_responderFilter) {
          _ResponderFilter.all => responders,
          _ResponderFilter.pending =>
            responders
                .where(
                  (r) =>
                      r.verificationStatus ==
                      ResponderVerificationStatus.pending,
                )
                .toList(),
          _ResponderFilter.approved =>
            responders
                .where(
                  (r) =>
                      r.verificationStatus ==
                      ResponderVerificationStatus.approved,
                )
                .toList(),
          _ResponderFilter.rejected =>
            responders
                .where(
                  (r) =>
                      r.verificationStatus ==
                      ResponderVerificationStatus.rejected,
                )
                .toList(),
        };

        final filtered = query.isEmpty
            ? filteredByStatus
            : filteredByStatus
                  .where(
                    (r) =>
                        r.fullName.toLowerCase().contains(query) ||
                        r.badgeCode.toLowerCase().contains(query) ||
                        r.organization.toLowerCase().contains(query),
                  )
                  .toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ResponderStatsRow(
              total: responders.length,
              approved: approvedCount,
              pending: pendingCount,
              rejected: rejectedCount,
            ),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(
              title: 'Responder Registry',
              subtitle:
                  'Approve or reject simulated responder verification status',
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _responderFilter == _ResponderFilter.all,
                  onSelected: (_) =>
                      setState(() => _responderFilter = _ResponderFilter.all),
                ),
                ChoiceChip(
                  label: const Text('Pending'),
                  selected: _responderFilter == _ResponderFilter.pending,
                  onSelected: (_) => setState(
                    () => _responderFilter = _ResponderFilter.pending,
                  ),
                ),
                ChoiceChip(
                  label: const Text('Approved'),
                  selected: _responderFilter == _ResponderFilter.approved,
                  onSelected: (_) => setState(
                    () => _responderFilter = _ResponderFilter.approved,
                  ),
                ),
                ChoiceChip(
                  label: const Text('Rejected'),
                  selected: _responderFilter == _ResponderFilter.rejected,
                  onSelected: (_) => setState(
                    () => _responderFilter = _ResponderFilter.rejected,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (filtered.isEmpty)
              const AppEmptyState(
                icon: CupertinoIcons.person_2,
                title: 'No Matching Responders',
                description:
                    'No responder accounts match the active filter or search.',
              )
            else
              for (final responder in filtered) ...[
                _ResponderGovernanceCard(
                  responder: responder,
                  onApprove: () => _updateResponderStatus(
                    responder,
                    ResponderVerificationStatus.approved,
                  ),
                  onReject: () => _updateResponderStatus(
                    responder,
                    ResponderVerificationStatus.rejected,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
          ],
        );
      },
      loading: () =>
          const AppLoadingState(message: 'Loading responder registry...'),
      error: (e, _) => AppErrorState(
        title: 'Could Not Load Responders',
        description: '$e',
        onRetry: () => ref.invalidate(respondersListProvider),
      ),
    );

    final auditSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(
          title: 'Emergency Access Audit History',
          subtitle: 'Chronological granted and denied responder lookups',
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            ChoiceChip(
              label: const Text('All'),
              selected: _auditFilter == _AuditFilter.all,
              onSelected: (_) =>
                  setState(() => _auditFilter = _AuditFilter.all),
            ),
            ChoiceChip(
              label: const Text('Granted'),
              selected: _auditFilter == _AuditFilter.granted,
              onSelected: (_) =>
                  setState(() => _auditFilter = _AuditFilter.granted),
            ),
            ChoiceChip(
              label: const Text('Denied'),
              selected: _auditFilter == _AuditFilter.denied,
              onSelected: (_) =>
                  setState(() => _auditFilter = _AuditFilter.denied),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        logsAsync.when(
          data: (logs) {
            final filteredByOutcome = switch (_auditFilter) {
              _AuditFilter.all => logs,
              _AuditFilter.granted => logs.where((l) => l.wasGranted).toList(),
              _AuditFilter.denied => logs.where((l) => !l.wasGranted).toList(),
            };

            final filtered = query.isEmpty
                ? filteredByOutcome
                : filteredByOutcome.where((l) {
                    final patientLabel =
                        (patientNamesById[l.patientId] ?? l.patientId)
                            .toLowerCase();
                    return l.responderName.toLowerCase().contains(query) ||
                        patientLabel.contains(query) ||
                        l.tokenReference.toLowerCase().contains(query) ||
                        (l.denialReason?.toLowerCase().contains(query) ??
                            false);
                  }).toList();

            if (filtered.isEmpty) {
              return const AppEmptyState(
                icon: CupertinoIcons.doc_text_search,
                title: 'No Audit Events Found',
                description: 'No granted or denied emergency lookup events match the current filter.',
              );
            }

            return Column(
              children: [
                for (final log in filtered) ...[
                  _AuditEventCard(
                    log: log,
                    patientLabel: patientNamesById[log.patientId],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
              ],
            );
          },
          loading: () =>
              const AppLoadingState(message: 'Loading audit history...'),
          error: (e, _) => AppErrorState(
            title: 'Could Not Load Audit Logs',
            description: '$e',
            onRetry: () => ref.invalidate(auditLogsSummaryProvider),
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: MediaQuery.sizeOf(context).width < 460 ? 12 : 16,
        title: const Text(
          'Administrator Dashboard',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: const Size(0, 44),
            ),
            onPressed: () => context.go(AppRoutes.roleSelection),
            icon: const Icon(CupertinoIcons.arrow_right_arrow_left, size: 17),
            label: const Text('Switch Role'),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ResponsiveScaffoldBody(
        maxWidth: 1120,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LiquidGlassContainer(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.successSoft,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: Icon(
                      CupertinoIcons.slider_horizontal_3,
                      color: colors.success,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Local Prototype Administrator',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Verification governance & audit log inspector',
                          style: textTheme.bodySmall,
                        ),
                        if (MediaQuery.sizeOf(context).width < 560) ...[
                          const SizedBox(height: AppSpacing.xs),
                          const StatusPill(
                            label: 'Simulated Governance',
                            tone: StatusPillTone.neutral,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (MediaQuery.sizeOf(context).width >= 560) ...[
                    const SizedBox(width: AppSpacing.sm),
                    const StatusPill(
                      label: 'Simulated Governance',
                      tone: StatusPillTone.neutral,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const PrototypeBanner(
              message: 'Simulated Admin Console • Approve or reject fictional responder accounts and review local emergency access audit trails.',
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              decoration: InputDecoration(
                prefixIcon: const Icon(CupertinoIcons.search, size: 18),
                labelText: 'Search responders or audit logs',
                hintText: 'Name, badge code, patient ID, or token reference',
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(
                          CupertinoIcons.clear_circled,
                          size: 18,
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: respondersSection),
                  const SizedBox(width: AppSpacing.xl),
                  Expanded(flex: 6, child: auditSection),
                ],
              )
            else ...[
              respondersSection,
              const SizedBox(height: AppSpacing.xl),
              auditSection,
            ],
          ],
        ),
      ),
    );
  }
}

class _ResponderStatsRow extends StatelessWidget {
  const _ResponderStatsRow({
    required this.total,
    required this.approved,
    required this.pending,
    required this.rejected,
  });

  final int total;
  final int approved;
  final int pending;
  final int rejected;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final items = [
      ('Responders', total, colors.accent),
      ('Approved', approved, colors.success),
      ('Pending', pending, colors.warning),
      ('Rejected', rejected, colors.critical),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 520 ? 4 : 2;
        final width =
            (constraints.maxWidth - AppSpacing.sm * (cols - 1)) / cols;
        return Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: SurfaceCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.$2}',
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(color: item.$3),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.$1,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ResponderGovernanceCard extends StatelessWidget {
  const _ResponderGovernanceCard({
    required this.responder,
    required this.onApprove,
    required this.onReject,
  });

  final ResponderProfile responder;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final tone = switch (responder.verificationStatus) {
      ResponderVerificationStatus.approved => StatusPillTone.success,
      ResponderVerificationStatus.pending => StatusPillTone.warning,
      ResponderVerificationStatus.rejected => StatusPillTone.emergency,
    };

    return SurfaceCard(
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
                Text(responder.fullName, style: textTheme.titleMedium),
                StatusPill(
                  label: responder.verificationStatus.label,
                  tone: tone,
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${responder.roleTitle} • ${responder.badgeCode} • ${responder.organization}',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              if (responder.verificationStatus !=
                  ResponderVerificationStatus.approved)
                ElevatedButton.icon(
                  key: Key('approve_${responder.id}'),
                  onPressed: onApprove,
                  icon: const Icon(CupertinoIcons.checkmark, size: 16),
                  label: const Text('Approve'),
                ),
              if (responder.verificationStatus !=
                  ResponderVerificationStatus.rejected)
                OutlinedButton.icon(
                  key: Key('reject_${responder.id}'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.critical,
                    side: BorderSide(
                      color: colors.critical.withValues(alpha: 0.4),
                    ),
                  ),
                  onPressed: onReject,
                  icon: const Icon(CupertinoIcons.xmark, size: 16),
                  label: const Text('Reject'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AuditEventCard extends StatelessWidget {
  const _AuditEventCard({required this.log, required this.patientLabel});

  final EmergencyAccessLog log;
  final String? patientLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    return SurfaceCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      borderColor: log.wasGranted
          ? colors.border
          : colors.critical.withValues(alpha: 0.4),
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
                Text(log.responderName, style: textTheme.titleSmall),
                StatusPill(
                  label: log.wasGranted ? 'Granted' : 'Denied',
                  tone: log.wasGranted
                      ? StatusPillTone.success
                      : StatusPillTone.emergency,
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Patient: ${patientLabel ?? (log.patientId.isEmpty ? 'Unknown / Invalid Token' : log.patientId)}',
            style: textTheme.bodySmall,
          ),
          Text(
            '${log.accessMethod} • ${DateFormatter.formatDateTime(log.accessedAt)}',
            style: textTheme.bodySmall,
          ),
          if (log.tokenReference.isNotEmpty)
            Text(
              'Token Ref: ${log.tokenReference}',
              style: textTheme.bodySmall,
            ),
          if (log.wasGranted && log.categoriesGranted.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                'Granted: ${log.categoriesGranted.join(', ')}',
                style: textTheme.bodySmall?.copyWith(color: colors.success),
              ),
            ),
          if (!log.wasGranted && log.denialReason != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                log.denialReason!,
                style: textTheme.bodySmall?.copyWith(color: colors.critical),
              ),
            ),
        ],
      ),
    );
  }
}
