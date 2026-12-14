import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/utils/input_validators.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/data/models/responder_profile.dart';
import 'package:hitaayus/features/emergency/application/emergency_providers.dart';
import 'package:hitaayus/shared/components/liquid_glass.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/section_header.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';
import 'package:material_ui/material_ui.dart';

/// Simulated clinical responder login and account registration screen.
class ResponderAuthScreen extends ConsumerWidget {
  const ResponderAuthScreen({super.key});

  Future<void> _selectResponder(
    BuildContext context,
    WidgetRef ref,
    ResponderProfile responder,
  ) async {
    await ref
        .read(activeResponderIdProvider.notifier)
        .setActiveResponderId(responder.id);
    if (!context.mounted) return;
    context.go(AppRoutes.responderDashboard);
  }

  Future<void> _openCreateResponderDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final created = await showDialog<ResponderProfile>(
      context: context,
      builder: (_) => const _CreateResponderDialog(),
    );
    if (created == null || !context.mounted) return;
    context.go(AppRoutes.responderDashboard);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final respondersAsync = ref.watch(respondersListProvider);
    final activeId = ref.watch(activeResponderIdProvider);
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Responder Access'),
        leading: IconButton(
          tooltip: 'Back to Role Selection',
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.go(AppRoutes.roleSelection),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => context.go(AppRoutes.roleSelection),
            icon: const Icon(CupertinoIcons.arrow_right_arrow_left, size: 17),
            label: const Text('Switch Role'),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: ResponsiveScaffoldBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                StatusPill(
                  label: 'Simulated Responder Auth',
                  tone: StatusPillTone.blue,
                  icon: CupertinoIcons.shield_lefthalf_fill,
                ),
                StatusPill(
                  label: 'Demo Verification Only',
                  tone: StatusPillTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const PrototypeBanner(
              message: 'Simulated Verification: Demo accounts do not authenticate real medical professionals. Only administrator-approved responders may view patient emergency records.',
            ),
            const SizedBox(height: AppSpacing.lg),
            LiquidGlassContainer(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 340;
                  final actionBtn = OutlinedButton(
                    onPressed: () => _openCreateResponderDialog(context, ref),
                    child: const Text('Add Demo'),
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: colors.accent,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusSm,
                              ),
                            ),
                            child: const Icon(
                              CupertinoIcons.person_add,
                              color: Colors.white,
                              size: 21,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Create Demo Responder',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'New accounts start in Pending Verification until approved by an Administrator.',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          if (!compact) ...[
                            const SizedBox(width: AppSpacing.sm),
                            actionBtn,
                          ],
                        ],
                      ),
                      if (compact) ...[
                        const SizedBox(height: AppSpacing.sm),
                        actionBtn,
                      ],
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
              title: 'Select Demo Responder Account',
              subtitle:
                  'Test approved, pending, and rejected verification states',
            ),
            const SizedBox(height: AppSpacing.md),
            respondersAsync.when(
              data: (responders) {
                if (responders.isEmpty) {
                  return const AppEmptyState(
                    icon: CupertinoIcons.person_2,
                    title: 'No Demo Responders Found',
                    description: 'Create a demo responder account to continue.',
                  );
                }

                return Column(
                  children: [
                    for (final responder in responders) ...[
                      _ResponderAccountCard(
                        responder: responder,
                        isSelected:
                            responder.id == activeId ||
                            (activeId == null && responder == responders.first),
                        onTap: () => _selectResponder(context, ref, responder),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                );
              },
              loading: () =>
                  const AppLoadingState(message: 'Loading demo responders...'),
              error: (e, _) => AppErrorState(
                title: 'Unable to Load Responders',
                description: '$e',
                onRetry: () => ref.invalidate(respondersListProvider),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResponderAccountCard extends StatelessWidget {
  const _ResponderAccountCard({
    required this.responder,
    required this.isSelected,
    required this.onTap,
  });

  final ResponderProfile responder;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final statusTone = switch (responder.verificationStatus) {
      ResponderVerificationStatus.approved => StatusPillTone.success,
      ResponderVerificationStatus.pending => StatusPillTone.warning,
      ResponderVerificationStatus.rejected => StatusPillTone.emergency,
    };

    return SurfaceCard(
      borderColor: isSelected ? colors.accent : colors.border,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.accentSoft,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(
              CupertinoIcons.shield_lefthalf_fill,
              color: colors.accent,
              size: 22,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xxs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(responder.fullName, style: textTheme.titleMedium),
                    StatusPill(
                      label: responder.verificationStatus.label,
                      tone: statusTone,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${responder.roleTitle} • ${responder.badgeCode}',
                  style: textTheme.bodySmall,
                ),
                Text(responder.organization, style: textTheme.bodySmall),
              ],
            ),
          ),
          Icon(
            CupertinoIcons.chevron_right,
            size: 18,
            color: colors.textSecondary,
          ),
        ],
      ),
    );
  }
}

class _CreateResponderDialog extends ConsumerStatefulWidget {
  const _CreateResponderDialog();

  @override
  ConsumerState<_CreateResponderDialog> createState() =>
      _CreateResponderDialogState();
}

class _CreateResponderDialogState
    extends ConsumerState<_CreateResponderDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _badgeController = TextEditingController();
  final _orgController = TextEditingController();
  final _roleController = TextEditingController(text: 'Paramedic');
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _badgeController.dispose();
    _orgController.dispose();
    _roleController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false) || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      final created = await ref
          .read(emergencyActionsProvider)
          .createSimulatedResponder(
            fullName: _nameController.text,
            badgeCode: _badgeController.text,
            organization: _orgController.text,
            roleTitle: _roleController.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(created);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create Simulated Responder'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full Name *'),
                validator: (v) =>
                    InputValidators.validateRequiredText(v, fieldName: 'Name'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _badgeController,
                decoration: const InputDecoration(
                  labelText: 'Demo Badge Code *',
                  hintText: 'e.g., EMT-509-DEMO',
                ),
                validator: (v) => InputValidators.validateRequiredText(
                  v,
                  fieldName: 'Badge code',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _roleController,
                decoration: const InputDecoration(labelText: 'Role Title *'),
                validator: (v) => InputValidators.validateRequiredText(
                  v,
                  fieldName: 'Role title',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _orgController,
                decoration: const InputDecoration(
                  labelText: 'Organization *',
                  hintText: 'e.g., Metro EMS (Demo)',
                ),
                validator: (v) => InputValidators.validateRequiredText(
                  v,
                  fieldName: 'Organization',
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _submit,
          child: const Text('Create Pending Account'),
        ),
      ],
    );
  }
}
