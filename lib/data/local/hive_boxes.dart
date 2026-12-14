/// Hive CE box identifiers and preference keys used by local storage.
class HiveBoxes {
  const HiveBoxes._();

  static const String appPreferences = 'app_preferences';
  static const String patients = 'patients';
  static const String medicalConditions = 'medical_conditions';
  static const String allergies = 'allergies';
  static const String medications = 'medications';
  static const String surgeries = 'surgeries';
  static const String prescriptions = 'prescriptions';
  static const String diagnosticReports = 'diagnostic_reports';
  static const String emergencyContacts = 'emergency_contacts';
  static const String emergencyPermissions = 'emergency_permissions';
  static const String emergencyTokens = 'emergency_tokens';
  static const String responders = 'responders';
  static const String auditLogs = 'audit_logs';

  static const List<String> recordBoxNames = [
    patients,
    medicalConditions,
    allergies,
    medications,
    surgeries,
    prescriptions,
    diagnosticReports,
    emergencyContacts,
    emergencyPermissions,
    emergencyTokens,
    responders,
    auditLogs,
  ];
}

class PreferenceKeys {
  const PreferenceKeys._();

  static const String hasSeededDemoData = 'has_seeded_demo_data';
  static const String hasSeededRespondersV2 = 'has_seeded_responders_v2';
  static const String selectedRoleId = 'selected_role_id';
  static const String activePatientId = 'active_patient_id';
  static const String activeResponderId = 'active_responder_id';
  static const String onboardingCompleted = 'onboarding_completed';
  static const String themeMode = 'theme_mode';
}
