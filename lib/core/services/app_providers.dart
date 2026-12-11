import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/core/constants/user_role.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/data/repositories/emergency_repository.dart';
import 'package:hitaayus/data/repositories/medical_history_repository.dart';
import 'package:hitaayus/data/repositories/patient_repository.dart';
import 'package:hitaayus/data/repositories/preferences_repository.dart';
import 'package:hitaayus/data/repositories/responder_audit_repository.dart';

/// Singleton Hive database service provider.
final hiveDatabaseServiceProvider = Provider<HiveDatabaseService>((ref) {
  final service = HiveDatabaseService();
  ref.onDispose(() {
    service.close();
  });
  return service;
});

final patientRepositoryProvider = Provider<PatientRepository>((ref) {
  return HivePatientRepository(ref.watch(hiveDatabaseServiceProvider));
});

final medicalHistoryRepositoryProvider = Provider<MedicalHistoryRepository>((
  ref,
) {
  return HiveMedicalHistoryRepository(ref.watch(hiveDatabaseServiceProvider));
});

final emergencyRepositoryProvider = Provider<EmergencyRepository>((ref) {
  return HiveEmergencyRepository(ref.watch(hiveDatabaseServiceProvider));
});

final responderRepositoryProvider = Provider<ResponderRepository>((ref) {
  return HiveResponderRepository(ref.watch(hiveDatabaseServiceProvider));
});

final auditLogRepositoryProvider = Provider<AuditLogRepository>((ref) {
  return HiveAuditLogRepository(ref.watch(hiveDatabaseServiceProvider));
});

final preferencesRepositoryProvider = Provider<PreferencesRepository>((ref) {
  return HivePreferencesRepository(ref.watch(hiveDatabaseServiceProvider));
});

/// Initializes Hive CE local storage and returns whether startup succeeded.
final appBootstrapProvider = FutureProvider<void>((ref) async {
  final db = ref.read(hiveDatabaseServiceProvider);
  await db.initialize();
});

/// Manages the active prototype role selected by the user.
class SelectedRoleNotifier extends Notifier<UserRole?> {
  @override
  UserRole? build() {
    final db = ref.watch(hiveDatabaseServiceProvider);
    if (!db.isInitialized) return null;
    return ref.read(preferencesRepositoryProvider).getSelectedRole();
  }

  Future<void> selectRole(UserRole role) async {
    state = role;
    final db = ref.read(hiveDatabaseServiceProvider);
    if (db.isInitialized) {
      await ref.read(preferencesRepositoryProvider).setSelectedRole(role);
    }
  }

  Future<void> clearRole() async {
    state = null;
    final db = ref.read(hiveDatabaseServiceProvider);
    if (db.isInitialized) {
      await ref.read(preferencesRepositoryProvider).setSelectedRole(null);
    }
  }
}

final selectedRoleProvider = NotifierProvider<SelectedRoleNotifier, UserRole?>(
  SelectedRoleNotifier.new,
);

/// Loads the currently active patient profile from Hive CE for placeholder summaries.
final activePatientProvider = FutureProvider<PatientProfile?>((ref) async {
  await ref.watch(appBootstrapProvider.future);
  final prefs = ref.read(preferencesRepositoryProvider);
  final patientRepo = ref.read(patientRepositoryProvider);

  final activeId = prefs.getActivePatientId();
  if (activeId != null) {
    final patient = await patientRepo.getPatientById(activeId);
    if (patient != null) return patient;
  }

  final all = await patientRepo.getAllPatients();
  return all.isEmpty ? null : all.first;
});

/// Loads audit logs count/list from Hive CE for placeholder dashboards.
final auditLogsSummaryProvider = FutureProvider<List<EmergencyAccessLog>>((
  ref,
) async {
  await ref.watch(appBootstrapProvider.future);
  return ref.read(auditLogRepositoryProvider).getAuditLogs();
});
