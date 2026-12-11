import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/core/widgets/placeholder_feature_screen.dart';

/// Placeholder screen for Patient Profile management.
class PatientProfileScreen extends StatelessWidget {
  const PatientProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderFeatureScreen(
      title: 'Patient Profile',
      moduleLabel: 'Patient',
      icon: Icons.badge_outlined,
      summary: 'View and edit patient demographics, blood group, profile image, and primary emergency contacts persisted locally in Hive CE.',
      plannedCapabilities: [
        'Create and edit patient demographic profiles with persistent storage',
        'Attach profile photo locally using image_picker and path_provider',
        'Add and prioritize emergency contacts',
      ],
      fallbackRoute: AppRoutes.patientDashboard,
      fallbackLabel: 'Return to Patient Dashboard',
    );
  }
}
