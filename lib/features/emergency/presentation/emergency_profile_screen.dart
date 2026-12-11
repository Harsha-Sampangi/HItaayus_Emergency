import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/core/widgets/placeholder_feature_screen.dart';

/// Placeholder screen for Patient Emergency Profile & QR Permission controls.
class EmergencyProfileScreen extends StatelessWidget {
  const EmergencyProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderFeatureScreen(
      title: 'Emergency Profile & QR',
      moduleLabel: 'Emergency Access',
      icon: Icons.qr_code_2_rounded,
      summary: 'Configure field-level emergency sharing permissions and generate a token-only QR badge using qr_flutter.',
      plannedCapabilities: [
        'Generate QR codes encoding only an opaque emergencyTokenId (zero PHI in QR)',
        'Toggle patient emergency access and granular field sharing permissions',
        'Preview responder-facing emergency summary card',
      ],
      milestoneLabel: 'Milestone 04',
      fallbackRoute: AppRoutes.patientDashboard,
      fallbackLabel: 'Return to Patient Dashboard',
    );
  }
}
