import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';

/// Overview placeholder screen introducing Hitaayus modules and local privacy model.
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Prototype Overview')),
      body: ResponsiveScaffoldBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PrototypeBanner(),
            const SizedBox(height: AppSpacing.lg),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StatusPill(
                    label: 'Two Core Modules',
                    tone: StatusPillTone.teal,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Designed for Continuity & Rapid Triage',
                    style: textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Hitaayus demonstrates offline-first personal medical history curation paired with consent-controlled emergency responder access.',
                    style: textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _OverviewPoint(
                    icon: Icons.folder_shared_outlined,
                    title: '1. Medical History Management',
                    description: 'Organize conditions, allergies, medications, surgeries, prescriptions, and diagnostic reports locally on device.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _OverviewPoint(
                    icon: Icons.qr_code_2_rounded,
                    title: '2. Emergency Information Access',
                    description: 'QR codes store only an opaque reference token—never raw medical data—resolved locally according to patient permissions.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => context.go(AppRoutes.roleSelection),
                child: const Text('Continue to Role Selection'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewPoint extends StatelessWidget {
  const _OverviewPoint({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.primaryTealSoft,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          ),
          child: Icon(icon, color: AppColors.primaryTealDark, size: 20),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleSmall),
              const SizedBox(height: AppSpacing.xxs),
              Text(description, style: textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
