import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/core/widgets/placeholder_feature_screen.dart';

/// Placeholder screen for QR Scanner using mobile_scanner in later milestones.
class QrScannerScreen extends StatelessWidget {
  const QrScannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderFeatureScreen(
      title: 'Emergency QR Scanner',
      moduleLabel: 'Responder',
      icon: Icons.qr_code_scanner_rounded,
      summary: 'Scan a patient\'s opaque emergency token via mobile_scanner or enter a token ID manually when testing on devices without a camera.',
      plannedCapabilities: [
        'Camera-based QR scanning via mobile_scanner with permission handling',
        'Manual opaque token input fallback for emulator and desktop demos',
        'Token verification without storing medical data inside the QR code',
      ],
      milestoneLabel: 'Milestone 04',
      fallbackRoute: AppRoutes.responderDashboard,
      fallbackLabel: 'Return to Responder Dashboard',
    );
  }
}
