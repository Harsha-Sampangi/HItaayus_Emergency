import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/app/theme/app_spacing.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/shared/components/prototype_banner.dart';
import 'package:hitaayus/shared/components/section_header.dart';
import 'package:hitaayus/shared/components/status_pill.dart';
import 'package:hitaayus/shared/components/surface_card.dart';

/// Placeholder dashboard for the Emergency Responder role.
class ResponderDashboardScreen extends StatelessWidget {
  const ResponderDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Responder Dashboard'),
        actions: [
          TextButton.icon(
            onPressed: () => context.go(AppRoutes.roleSelection),
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: const Text('Switch Role'),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: ResponsiveScaffoldBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                StatusPill(
                  label: 'Responder Mode',
                  tone: StatusPillTone.blue,
                  icon: Icons.medical_services_outlined,
                ),
                SizedBox(width: AppSpacing.xs),
                StatusPill(
                  label: 'Milestone 01 Foundation',
                  tone: StatusPillTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const PrototypeBanner(),
            const SizedBox(height: AppSpacing.xl),
            SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Privacy-Preserving Emergency Access',
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Hitaayus QR codes contain only an opaque emergency reference token. In Milestone 04, scanning a token resolves permitted fields from local storage and logs an audit entry.',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
              title: 'Responder Workflows',
              subtitle: 'Placeholder routes ready for camera and lookup implementation',
            ),
            const SizedBox(height: AppSpacing.sm),
            SurfaceCard(
              onTap: () => context.push(AppRoutes.qrScanner),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.medicalBlueSoft,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: const Icon(
                      Icons.qr_code_scanner_rounded,
                      color: AppColors.medicalBlueDark,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Scan Emergency QR', style: textTheme.titleSmall),
                        const SizedBox(height: 2),
                        Text(
                          'Open camera scanner or manual token lookup placeholder',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SurfaceCard(
              onTap: () => context.push(AppRoutes.emergencyAccessResult),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primaryTealSoft,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: const Icon(
                      Icons.assignment_ind_outlined,
                      color: AppColors.primaryTealDark,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Emergency Access Result',
                          style: textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Preview authorized blood group, allergies, and contacts view',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textMuted,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
