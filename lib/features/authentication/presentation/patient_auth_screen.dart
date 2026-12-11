import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/core/widgets/placeholder_feature_screen.dart';

/// Placeholder screen for simulated local patient sign-in / profile switching.
class PatientAuthScreen extends StatelessWidget {
  const PatientAuthScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderFeatureScreen(
      title: 'Patient Authentication Simulation',
      moduleLabel: 'Authentication',
      icon: Icons.verified_user_outlined,
      summary: 'Simulates local patient sign-in and profile creation/switching without remote servers or live credentials.',
      plannedCapabilities: [
        'Local patient profile registration persisted in Hive CE',
        'Quick profile switching between fictional demo patients',
        'Simulated PIN/biometric gate preview for prototype walkthroughs',
      ],
      fallbackRoute: AppRoutes.patientDashboard,
      fallbackLabel: 'Return to Patient Dashboard',
    );
  }
}
