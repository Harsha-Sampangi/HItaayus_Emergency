/// Route path and name definitions for Hitaayus navigation.
class AppRoutes {
  const AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String roleSelection = '/role-selection';
  static const String patientAuth = '/auth/patient';

  static const String patientDashboard = '/patient';
  static const String patientRegistration = '/patient/register';
  static const String responderAuth = '/responder/auth';
  static const String responderDashboard = '/responder';
  static const String adminDashboard = '/admin';

  static const String patientProfile = '/patient/profile';
  static const String medicalHistory = '/patient/medical-history';
  static const String medicalConditions = '/patient/medical-history/conditions';
  static const String medicalAllergies = '/patient/medical-history/allergies';
  static const String medicalMedications =
      '/patient/medical-history/medications';
  static const String medicalSurgeries = '/patient/medical-history/surgeries';
  static const String medicalPrescriptions =
      '/patient/medical-history/prescriptions';
  static const String medicalReports = '/patient/medical-history/reports';
  static const String emergencyProfile = '/patient/emergency-profile';
  static const String emergencyPermissions =
      '/patient/emergency-profile/permissions';
  static const String patientAccessHistory =
      '/patient/emergency-profile/history';

  static const String qrScanner = '/responder/scanner';
  static const String emergencyAccessResult = '/responder/access-result';
}
