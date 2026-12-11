import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/constants/user_role.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/section_header.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/hitaayus_logo.dart';

/// Entry screen where users choose a demonstration role.
class RoleSelectionScreen extends ConsumerWidget {
  const RoleSelectionScreen({super.key});

  Future<void> _handleRoleTap(
    BuildContext context,
    WidgetRef ref,
    UserRole role,
  ) async {
    await ref.read(selectedRoleProvider.notifier).selectRole(role);
    if (!context.mounted) return;
    switch (role) {
      case UserRole.patient:
        context.go(AppRoutes.patientDashboard);
      case UserRole.emergencyResponder:
        context.go(AppRoutes.responderDashboard);
      case UserRole.administrator:
        context.go(AppRoutes.adminDashboard);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final activeRole = ref.watch(selectedRoleProvider);

    return Scaffold(
      appBar: AppBar(
        title: const HitaayusBrandHeader(),
        actions: [
          TextButton.icon(
            onPressed: () => context.push(AppRoutes.onboarding),
            icon: const Icon(Icons.explore_outlined, size: 18),
            label: const Text('Overview'),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: ResponsiveScaffoldBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PrototypeBanner(),
            const SizedBox(height: AppSpacing.xl),
            Text('Choose Your Workspace Role', style: textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Explore how patients maintain local medical records and how emergency responders access authorized critical information.',
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
              title: 'Available Roles',
              subtitle: 'All data stays locally on this device via Hive CE.',
            ),
            const SizedBox(height: AppSpacing.md),
            _RoleOptionCard(
              role: UserRole.patient,
              icon: Icons.person_outline_rounded,
              accentColor: AppColors.primaryTeal,
              accentSoftColor: AppColors.primaryTealSoft,
              isSelected: activeRole == UserRole.patient,
              onTap: () => _handleRoleTap(context, ref, UserRole.patient),
            ),
            const SizedBox(height: AppSpacing.md),
            _RoleOptionCard(
              role: UserRole.emergencyResponder,
              icon: Icons.medical_services_outlined,
              accentColor: AppColors.medicalBlue,
              accentSoftColor: AppColors.medicalBlueSoft,
              isSelected: activeRole == UserRole.emergencyResponder,
              onTap: () =>
                  _handleRoleTap(context, ref, UserRole.emergencyResponder),
            ),
            const SizedBox(height: AppSpacing.md),
            _RoleOptionCard(
              role: UserRole.administrator,
              icon: Icons.admin_panel_settings_outlined,
              accentColor: AppColors.textSecondary,
              accentSoftColor: AppColors.surfaceMuted,
              isSelected: activeRole == UserRole.administrator,
              onTap: () => _handleRoleTap(context, ref, UserRole.administrator),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  const _RoleOptionCard({
    required this.role,
    required this.icon,
    required this.accentColor,
    required this.accentSoftColor,
    required this.isSelected,
    required this.onTap,
  });

  final UserRole role;
  final IconData icon;
  final Color accentColor;
  final Color accentSoftColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SurfaceCard(
      borderColor: isSelected ? accentColor : AppColors.border,
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: accentSoftColor,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(icon, color: accentColor, size: 24),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(role.title, style: textTheme.titleMedium),
                    ),
                    if (isSelected)
                      const StatusPill(
                        label: 'Last Active',
                        tone: StatusPillTone.teal,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(role.subtitle, style: textTheme.bodyMedium),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
