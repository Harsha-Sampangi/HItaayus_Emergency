/// Route path and name definitions for Hitaayus navigation.
class AppRoutes {
  const AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String roleSelection = '/role-selection';
  static const String patientAuth = '/auth/patient';

  static const String patientDashboard = '/patient';
  static const String responderDashboard = '/responder';
  static const String adminDashboard = '/admin';

  static const String patientProfile = '/patient/profile';
  static const String medicalHistory = '/patient/medical-history';
  static const String emergencyProfile = '/patient/emergency-profile';

  static const String qrScanner = '/responder/scanner';
  static const String emergencyAccessResult = '/responder/access-result';
}
