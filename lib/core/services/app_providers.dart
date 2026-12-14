import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/core/constants/user_role.dart';
import 'package:hitaayus/core/services/document_storage_service.dart';
import 'package:hitaayus/core/services/profile_photo_service.dart';
import 'package:hitaayus/core/utils/id_generator.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/data/repositories/emergency_repository.dart';
import 'package:hitaayus/data/repositories/medical_history_repository.dart';
import 'package:hitaayus/data/repositories/patient_repository.dart';
import 'package:hitaayus/data/repositories/preferences_repository.dart';
import 'package:hitaayus/data/repositories/responder_audit_repository.dart';
import 'package:hitaayus/features/emergency/application/emergency_providers.dart';

/// Singleton Hive database service provider.
final hiveDatabaseServiceProvider = Provider<HiveDatabaseService>((ref) {
  final service = HiveDatabaseService();
  ref.onDispose(() {
    service.close();
  });
  return service;
});

final profilePhotoServiceProvider = Provider<ProfilePhotoService>((ref) {
  return LocalProfilePhotoService();
});

final documentStorageServiceProvider = Provider<DocumentStorageService>((ref) {
  return LocalDocumentStorageService();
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

/// Initializes Hive CE local storage on startup.
final appBootstrapProvider = FutureProvider<void>((ref) async {
  final db = ref.read(hiveDatabaseServiceProvider);
  await db.initialize();
});

/// Manages the active prototype role selected by the user.
class SelectedRoleNotifier extends Notifier<UserRole?> {
  @override
  UserRole? build() {
    final bootstrap = ref.watch(appBootstrapProvider);
    if (!bootstrap.hasValue) return null;
    return ref.read(preferencesRepositoryProvider).getSelectedRole();
  }

  Future<void> selectRole(UserRole role) async {
    state = role;
    ref.read(latestEmergencyDecisionProvider.notifier).clear();
    await ref.read(preferencesRepositoryProvider).setSelectedRole(role);
  }

  Future<void> clearRole() async {
    state = null;
    ref.read(latestEmergencyDecisionProvider.notifier).clear();
    await ref.read(preferencesRepositoryProvider).setSelectedRole(null);
  }
}

final selectedRoleProvider = NotifierProvider<SelectedRoleNotifier, UserRole?>(
  SelectedRoleNotifier.new,
);

/// Tracks whether onboarding has been completed locally.
class OnboardingCompletedNotifier extends Notifier<bool> {
  @override
  bool build() {
    final bootstrap = ref.watch(appBootstrapProvider);
    if (!bootstrap.hasValue) return false;
    return ref.read(preferencesRepositoryProvider).isOnboardingCompleted();
  }

  Future<void> markCompleted() async {
    state = true;
    await ref.read(preferencesRepositoryProvider).setOnboardingCompleted(true);
  }
}

final onboardingCompletedProvider =
    NotifierProvider<OnboardingCompletedNotifier, bool>(
      OnboardingCompletedNotifier.new,
    );

/// Tracks and persists the currently selected patient profile ID.
class ActivePatientIdNotifier extends Notifier<String?> {
  @override
  String? build() {
    final bootstrap = ref.watch(appBootstrapProvider);
    if (!bootstrap.hasValue) return null;
    return ref.read(preferencesRepositoryProvider).getActivePatientId();
  }

  Future<void> setActivePatientId(String? patientId) async {
    state = patientId;
    await ref.read(preferencesRepositoryProvider).setActivePatientId(patientId);
  }
}

final activePatientIdProvider =
    NotifierProvider<ActivePatientIdNotifier, String?>(
      ActivePatientIdNotifier.new,
    );

/// Manages and persists the application's adaptive theme preference.
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final bootstrap = ref.watch(appBootstrapProvider);
    if (!bootstrap.hasValue) return ThemeMode.system;
    final raw = ref
        .read(preferencesRepositoryProvider)
        .getThemeModePreference();
    return _parse(raw);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await ref
        .read(preferencesRepositoryProvider)
        .setThemeModePreference(mode.name);
  }

  static ThemeMode _parse(String value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);

/// Input payload for registering a new local patient profile.
class PatientRegistrationInput {
  const PatientRegistrationInput({
    required this.fullName,
    required this.dateOfBirth,
    required this.gender,
    required this.bloodGroup,
    required this.phoneNumber,
    required this.address,
    required this.emergencyContactName,
    required this.emergencyContactRelationship,
    required this.emergencyContactPhone,
    this.email,
    this.avatarPath,
  });

  final String fullName;
  final DateTime dateOfBirth;
  final String gender;
  final String bloodGroup;
  final String phoneNumber;
  final String address;
  final String? email;
  final String? avatarPath;
  final String emergencyContactName;
  final String emergencyContactRelationship;
  final String emergencyContactPhone;
}

/// Manages the full list of locally persisted patient profiles.
class PatientsNotifier extends AsyncNotifier<List<PatientProfile>> {
  @override
  Future<List<PatientProfile>> build() async {
    await ref.watch(appBootstrapProvider.future);
    return ref.read(patientRepositoryProvider).getAllPatients();
  }

  Future<PatientProfile> registerPatient(PatientRegistrationInput input) async {
    await ref.watch(appBootstrapProvider.future);
    final patientRepo = ref.read(patientRepositoryProvider);
    final emergencyRepo = ref.read(emergencyRepositoryProvider);

    final existing = await patientRepo.getAllPatients();
    final existingTokensFromRepo = (await emergencyRepo.getAllTokenRecords())
        .map((t) => t.tokenId);
    final existingInternalIds = existing.map((p) => p.id).toSet();
    final existingHitaayusIds = existing.map((p) => p.hitaayusId).toSet();
    final existingTokens = {
      ...existing.map((p) => p.emergencyTokenId),
      ...existingTokensFromRepo,
    };

    var recordId = IdGenerator.generateRecordKey('pat');
    while (existingInternalIds.contains(recordId)) {
      recordId = IdGenerator.generateRecordKey('pat');
    }

    final hitaayusId = IdGenerator.generateHitaayusPatientId(
      existingHitaayusIds,
    );
    final emergencyTokenId = IdGenerator.generateEmergencyTokenId(
      existingTokens,
    );
    final now = DateTime.now();

    final profile = PatientProfile(
      id: recordId,
      hitaayusId: hitaayusId,
      fullName: input.fullName.trim(),
      dateOfBirth: input.dateOfBirth,
      bloodGroup: input.bloodGroup,
      gender: input.gender,
      phoneNumber: input.phoneNumber.trim(),
      email: input.email?.trim().isEmpty == true ? null : input.email?.trim(),
      address: input.address.trim(),
      avatarPath: input.avatarPath,
      emergencyTokenId: emergencyTokenId,
      createdAt: now,
      updatedAt: now,
    );

    final primaryContact = EmergencyContact(
      id: IdGenerator.generateRecordKey('ec'),
      patientId: profile.id,
      name: input.emergencyContactName.trim(),
      relationship: input.emergencyContactRelationship.trim(),
      phoneNumber: input.emergencyContactPhone.trim(),
      isPrimary: true,
    );

    final defaultPermission = EmergencyPermission(
      patientId: profile.id,
      isQrAccessEnabled: true,
      shareBloodGroup: true,
      shareAllergies: true,
      shareConditions: true,
      shareMedications: true,
      shareSurgeries: true,
      shareEmergencyContacts: true,
      updatedAt: now,
    );

    final tokenRecord = EmergencyTokenRecord(
      tokenId: emergencyTokenId,
      patientId: profile.id,
      isActive: true,
      createdAt: now,
    );

    await patientRepo.savePatient(profile);
    await emergencyRepo.saveContact(primaryContact);
    await emergencyRepo.savePermission(defaultPermission);
    await emergencyRepo.saveTokenRecord(tokenRecord);
    await ref
        .read(activePatientIdProvider.notifier)
        .setActivePatientId(profile.id);

    final updatedList = await patientRepo.getAllPatients();
    state = AsyncData(updatedList);
    return profile;
  }

  Future<void> updatePatient(
    PatientProfile updated, {
    String? removedAvatarPath,
  }) async {
    final patientRepo = ref.read(patientRepositoryProvider);
    final saved = updated.copyWith(updatedAt: DateTime.now());
    await patientRepo.savePatient(saved);

    if (removedAvatarPath != null && removedAvatarPath != saved.avatarPath) {
      await ref
          .read(profilePhotoServiceProvider)
          .deleteManagedAvatar(removedAvatarPath);
    }

    final updatedList = await patientRepo.getAllPatients();
    state = AsyncData(updatedList);
  }

  Future<void> refresh() async {
    final updatedList = await ref
        .read(patientRepositoryProvider)
        .getAllPatients();
    state = AsyncData(updatedList);
  }

  Future<String?> deletePatient(String patientId) async {
    final patientRepo = ref.read(patientRepositoryProvider);
    final emergencyRepo = ref.read(emergencyRepositoryProvider);
    final medicalRepo = ref.read(medicalHistoryRepositoryProvider);
    final photoService = ref.read(profilePhotoServiceProvider);
    final docService = ref.read(documentStorageServiceProvider);

    final target = await patientRepo.getPatientById(patientId);
    final docPaths = await medicalRepo.deleteAllRecordsForPatient(patientId);
    for (final path in docPaths) {
      await docService.deleteManagedDocument(path);
    }

    await patientRepo.deletePatient(patientId);
    await emergencyRepo.deleteContactsForPatient(patientId);
    await emergencyRepo.deletePermission(patientId);
    await emergencyRepo.revokeAllTokensForPatient(patientId);
    await photoService.deleteManagedAvatar(target?.avatarPath);

    final remaining = await patientRepo.getAllPatients();
    state = AsyncData(remaining);

    final latestDecision = ref.read(latestEmergencyDecisionProvider);
    if (latestDecision?.auditLog.patientId == patientId) {
      ref.read(latestEmergencyDecisionProvider.notifier).clear();
    }

    final currentActiveId = ref.read(activePatientIdProvider);
    String? nextActiveId = currentActiveId;
    if (currentActiveId == patientId || currentActiveId == null) {
      nextActiveId = remaining.isEmpty ? null : remaining.first.id;
      await ref
          .read(activePatientIdProvider.notifier)
          .setActivePatientId(nextActiveId);
    }
    return nextActiveId;
  }
}

final patientsProvider =
    AsyncNotifierProvider<PatientsNotifier, List<PatientProfile>>(
      PatientsNotifier.new,
    );

/// Derives the currently active patient profile reactively from [patientsProvider]
/// and [activePatientIdProvider].
final activePatientProvider = Provider<AsyncValue<PatientProfile?>>((ref) {
  final patientsAsync = ref.watch(patientsProvider);
  final activeId = ref.watch(activePatientIdProvider);

  return patientsAsync.whenData((patients) {
    if (patients.isEmpty) return null;
    if (activeId != null) {
      for (final p in patients) {
        if (p.id == activeId) return p;
      }
    }
    return patients.first;
  });
});

/// Loads emergency contacts for a specific patient ID.
final patientContactsProvider =
    FutureProvider.family<List<EmergencyContact>, String>((
      ref,
      patientId,
    ) async {
      await ref.watch(appBootstrapProvider.future);
      return ref.read(emergencyRepositoryProvider).getContacts(patientId);
    });

/// Loads audit logs count/list from Hive CE for placeholder dashboards.
final auditLogsSummaryProvider = FutureProvider<List<EmergencyAccessLog>>((
  ref,
) async {
  await ref.watch(appBootstrapProvider.future);
  return ref.read(auditLogRepositoryProvider).getAuditLogs();
});
