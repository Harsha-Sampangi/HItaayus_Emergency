import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hitaayus/app/router/app_routes.dart';
import 'package:hitaayus/core/widgets/responsive_scaffold_body.dart';
import 'package:hitaayus/features/admin/presentation/admin_dashboard_screen.dart';
import 'package:hitaayus/features/authentication/presentation/patient_auth_screen.dart';
import 'package:hitaayus/features/emergency/presentation/emergency_profile_screen.dart';
import 'package:hitaayus/features/medical_history/presentation/medical_history_screen.dart';
import 'package:hitaayus/features/onboarding/presentation/onboarding_screen.dart';
import 'package:hitaayus/features/onboarding/presentation/role_selection_screen.dart';
import 'package:hitaayus/features/onboarding/presentation/splash_screen.dart';
import 'package:hitaayus/features/patient/presentation/patient_dashboard_screen.dart';
import 'package:hitaayus/features/patient/presentation/patient_profile_screen.dart';
import 'package:hitaayus/features/responder/presentation/emergency_access_result_screen.dart';
import 'package:hitaayus/features/responder/presentation/qr_scanner_screen.dart';
import 'package:hitaayus/features/responder/presentation/responder_dashboard_screen.dart';
import 'package:hitaayus/shared/widgets/app_status_view.dart';

/// Declarative GoRouter configuration for all Hitaayus routes.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.roleSelection,
        name: 'roleSelection',
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: AppRoutes.patientAuth,
        name: 'patientAuth',
        builder: (context, state) => const PatientAuthScreen(),
      ),
      GoRoute(
        path: AppRoutes.patientDashboard,
        name: 'patientDashboard',
        builder: (context, state) => const PatientDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.responderDashboard,
        name: 'responderDashboard',
        builder: (context, state) => const ResponderDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.adminDashboard,
        name: 'adminDashboard',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.patientProfile,
        name: 'patientProfile',
        builder: (context, state) => const PatientProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.medicalHistory,
        name: 'medicalHistory',
        builder: (context, state) => const MedicalHistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.emergencyProfile,
        name: 'emergencyProfile',
        builder: (context, state) => const EmergencyProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.qrScanner,
        name: 'qrScanner',
        builder: (context, state) => const QrScannerScreen(),
      ),
      GoRoute(
        path: AppRoutes.emergencyAccessResult,
        name: 'emergencyAccessResult',
        builder: (context, state) => const EmergencyAccessResultScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: ResponsiveScaffoldBody(
        child: AppErrorState(
          title: 'Route Not Found',
          description: 'No screen is configured for "${state.uri}".',
          actionLabel: 'Go to Role Selection',
          onRetry: () => context.go(AppRoutes.roleSelection),
        ),
      ),
    ),
  );
});
