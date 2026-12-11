import 'package:material_ui/material_ui.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/core/widgets/placeholder_feature_screen.dart';

/// Placeholder screen for Medical History Management module.
class MedicalHistoryScreen extends StatelessWidget {
  const MedicalHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderFeatureScreen(
      title: 'Medical History',
      moduleLabel: 'Medical History',
      icon: Icons.medical_information_outlined,
      summary: 'Manage chronic conditions, severe allergies, active medications, surgical history, prescriptions, and diagnostic reports.',
      plannedCapabilities: [
        'CRUD workflows for conditions, allergies, medications, and surgeries',
        'Attach local PDFs and images for prescriptions and diagnostic reports via file_picker',
        'Structured timeline and severity tagging for rapid clinical review',
      ],
      milestoneLabel: 'Milestone 03',
      fallbackRoute: AppRoutes.patientDashboard,
      fallbackLabel: 'Return to Patient Dashboard',
    );
  }
}
