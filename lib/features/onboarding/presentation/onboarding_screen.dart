import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/constants/app_constants.dart';
import 'package:hitaayus/core/constants/user_role.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/shared/components/liquid_glass.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';
import 'package:hitaayus/shared/widgets/hitaayus_logo.dart';
import 'package:material_ui/material_ui.dart';

/// Single-page Apple-inspired welcome and module introduction screen for Hitaayus.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  Future<void> _completeAndGo(
    BuildContext context,
    WidgetRef ref,
    String route, {
    UserRole? presetRole,
  }) async {
    await ref.read(onboardingCompletedProvider.notifier).markCompleted();
    if (presetRole != null) {
      await ref.read(selectedRoleProvider.notifier).selectRole(presetRole);
    }
    if (!context.mounted) return;
    context.go(route);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.appColors;

    return Scaffold(
      body: ResponsiveScaffoldBody(
        maxWidth: 680,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: AppSpacing.xs),
            LiquidGlassContainer(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                children: [
                  const HitaayusFullLogo(size: 148),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Welcome to ${AppConstants.appName}',
                    style: textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Personal medical history and permission-controlled emergency access on your device.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            const PrototypeBanner(),
            const SizedBox(height: AppSpacing.md),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StatusPill(
                    label: 'Local-First Care Companion',
                    tone: StatusPillTone.blue,
                    icon: CupertinoIcons.checkmark_shield,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Structured Health Records Ready When Seconds Matter',
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _OnboardingFeatureRow(
                    icon: CupertinoIcons.doc_text_fill,
                    accentColor: colors.accent,
                    accentBg: colors.accentSoft,
                    title: 'Medical History Management',
                    description: 'Maintain multiple local patient profiles with demographics, emergency contacts, conditions, allergies, medications, and reports.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(),
                  const SizedBox(height: AppSpacing.md),
                  _OnboardingFeatureRow(
                    icon: CupertinoIcons.qrcode_viewfinder,
                    accentColor: colors.critical,
                    accentBg: colors.criticalSoft,
                    title: 'Emergency Information Access',
                    description: 'Share only patient-approved critical details via an opaque QR reference token—never storing raw medical data inside QR codes.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            ElevatedButton.icon(
              onPressed: () =>
                  _completeAndGo(context, ref, AppRoutes.roleSelection),
              icon: const Icon(CupertinoIcons.arrow_right),
              label: const Text('Get Started'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => _completeAndGo(
                context,
                ref,
                AppRoutes.patientAuth,
                presetRole: UserRole.patient,
              ),
              icon: const Icon(CupertinoIcons.person),
              label: const Text('Continue to Patient Entry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingFeatureRow extends StatelessWidget {
  const _OnboardingFeatureRow({
    required this.icon,
    required this.accentColor,
    required this.accentBg,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final Color accentColor;
  final Color accentBg;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: accentBg,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          ),
          child: Icon(icon, color: accentColor, size: 22),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.xxs),
              Text(description, style: textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
