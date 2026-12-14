import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/constants/user_role.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/responsive.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/shared/components/liquid_glass.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/hitaayus_logo.dart';
import 'package:material_ui/material_ui.dart';

/// Role selection gateway separating Patient, Emergency Responder, and Admin journeys.
class RoleSelectionScreen extends ConsumerWidget {
  const RoleSelectionScreen({super.key});

  Future<void> _enterRole(
    BuildContext context,
    WidgetRef ref,
    UserRole role,
  ) async {
    await ref.read(selectedRoleProvider.notifier).selectRole(role);
    if (!context.mounted) return;
    switch (role) {
      case UserRole.patient:
        context.go(AppRoutes.patientAuth);
      case UserRole.emergencyResponder:
        context.go(AppRoutes.responderAuth);
      case UserRole.administrator:
        context.go(AppRoutes.adminDashboard);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;
    final activeRole = ref.watch(selectedRoleProvider);
    final currentTheme = ref.watch(themeModeProvider);
    final isWide = Responsive.isTabletOrLarger(context);

    final cards = [
      _RoleOptionCard(
        title: 'Patient',
        subtitle: 'Manage your health records and Medical ID.',
        badge: 'Personal Health',
        icon: CupertinoIcons.heart_fill,
        accentColor: colors.accent,
        accentBg: colors.accentSoft,
        isSelected: activeRole == UserRole.patient,
        onTap: () => _enterRole(context, ref, UserRole.patient),
      ),
      _RoleOptionCard(
        title: 'Emergency Responder',
        subtitle:
            'Identify patients and access authorised emergency information.',
        badge: 'Clinical Access',
        icon: CupertinoIcons.shield_lefthalf_fill,
        accentColor: colors.critical,
        accentBg: colors.criticalSoft,
        isSelected: activeRole == UserRole.emergencyResponder,
        onTap: () => _enterRole(context, ref, UserRole.emergencyResponder),
      ),
      _RoleOptionCard(
        title: 'Administrator',
        subtitle: 'Manage responders and review system activity.',
        badge: 'Governance & Audit',
        icon: CupertinoIcons.slider_horizontal_3,
        accentColor: colors.success,
        accentBg: colors.successSoft,
        isSelected: activeRole == UserRole.administrator,
        onTap: () => _enterRole(context, ref, UserRole.administrator),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const HitaayusBrandHeader(),
        actions: [
          PopupMenuButton<ThemeMode>(
            tooltip: 'Appearance',
            icon: Icon(
              currentTheme == ThemeMode.dark
                  ? CupertinoIcons.moon_fill
                  : currentTheme == ThemeMode.light
                  ? CupertinoIcons.sun_max_fill
                  : CupertinoIcons.circle_lefthalf_fill,
            ),
            onSelected: (mode) {
              ref.read(themeModeProvider.notifier).setThemeMode(mode);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: ThemeMode.system,
                child: Text('System Default'),
              ),
              PopupMenuItem(value: ThemeMode.light, child: Text('Light Mode')),
              PopupMenuItem(value: ThemeMode.dark, child: Text('Dark Mode')),
            ],
          ),
          IconButton(
            tooltip: 'Welcome Overview',
            icon: const Icon(CupertinoIcons.info_circle),
            onPressed: () => context.push(AppRoutes.onboarding),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: ResponsiveScaffoldBody(
        maxWidth: 960,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LiquidGlassContainer(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Choose Your Workspace Role',
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Select how you want to explore the Hitaayus prototype. All records remain strictly local on this device.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const PrototypeBanner(),
            const SizedBox(height: AppSpacing.lg),
            if (isWide)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (int i = 0; i < cards.length; i++) ...[
                      Expanded(child: cards[i]),
                      if (i < cards.length - 1)
                        const SizedBox(width: AppSpacing.md),
                    ],
                  ],
                ),
              )
            else
              Column(
                children: [
                  for (int i = 0; i < cards.length; i++) ...[
                    cards[i],
                    if (i < cards.length - 1)
                      const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  const _RoleOptionCard({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.icon,
    required this.accentColor,
    required this.accentBg,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String badge;
  final IconData icon;
  final Color accentColor;
  final Color accentBg;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    return SurfaceCard(
      borderColor: isSelected ? colors.accent : colors.border,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accentBg,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: Icon(icon, color: accentColor, size: 24),
              ),
              const Spacer(),
              if (isSelected)
                const StatusPill(label: 'Recent', tone: StatusPillTone.blue)
              else
                Icon(
                  CupertinoIcons.chevron_right,
                  size: 18,
                  color: colors.textSecondary,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          StatusPill(label: badge, tone: StatusPillTone.neutral),
          const SizedBox(height: AppSpacing.sm),
          Text(title, style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(subtitle, style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}
