import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hitaayus/core/constants/user_role.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';
import 'package:hitaayus/data/local/sample_seed_data.dart';
import 'package:hitaayus/data/models/patient_profile.dart';
import 'package:hitaayus/data/repositories/emergency_repository.dart';
import 'package:hitaayus/data/repositories/medical_history_repository.dart';
import 'package:hitaayus/data/repositories/patient_repository.dart';
import 'package:hitaayus/data/repositories/preferences_repository.dart';
import 'package:hitaayus/data/repositories/responder_audit_repository.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hitaayus_hive_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('HiveDatabaseService seeds demo data once and persists new patient across restarts', () async {
    final dbFirstRun = HiveDatabaseService();
    await dbFirstRun.initialize(customPath: tempDir.path);

    final patientRepoFirst = HivePatientRepository(dbFirstRun);
    final seeded = await patientRepoFirst.getPatientById(
      SampleSeedData.samplePatientId,
    );
    expect(seeded, isNotNull);
    expect(seeded!.fullName, 'Aarav Mehta');

    final newPatient = PatientProfile(
      id: 'pat-custom-002',
      fullName: 'Diya Sharma',
      dateOfBirth: DateTime(1996, 3, 12),
      bloodGroup: 'A+',
      gender: 'Female',
      phoneNumber: '+91 98000 00202',
      emergencyTokenId: 'HTY-EMG-9910-TEST',
      createdAt: DateTime(2026, 2, 1),
      updatedAt: DateTime(2026, 2, 1),
    );
    await patientRepoFirst.savePatient(newPatient);

    final prefsFirst = HivePreferencesRepository(dbFirstRun);
    await prefsFirst.setSelectedRole(UserRole.patient);
    await dbFirstRun.close();

    // Simulate app restart against the same Hive directory.
    final dbSecondRun = HiveDatabaseService();
    await dbSecondRun.initialize(customPath: tempDir.path);

    final patientRepoSecond = HivePatientRepository(dbSecondRun);
    final persistedNew = await patientRepoSecond.getPatientById(
      'pat-custom-002',
    );
    expect(persistedNew, isNotNull);
    expect(persistedNew!.fullName, 'Diya Sharma');
    expect(
      (await patientRepoSecond.getPatientByEmergencyToken('HTY-EMG-9910-TEST'))
          ?.id,
      'pat-custom-002',
    );

    final prefsSecond = HivePreferencesRepository(dbSecondRun);
    expect(prefsSecond.getSelectedRole(), UserRole.patient);

    final historyRepo = HiveMedicalHistoryRepository(dbSecondRun);
    expect(
      await historyRepo.getConditions(SampleSeedData.samplePatientId),
      isNotEmpty,
    );
    expect(
      await historyRepo.getAllergies(SampleSeedData.samplePatientId),
      isNotEmpty,
    );
    expect(
      await historyRepo.getMedications(SampleSeedData.samplePatientId),
      isNotEmpty,
    );
    expect(
      await historyRepo.getSurgeries(SampleSeedData.samplePatientId),
      isNotEmpty,
    );
    expect(
      await historyRepo.getPrescriptions(SampleSeedData.samplePatientId),
      isNotEmpty,
    );
    expect(
      await historyRepo.getDiagnosticReports(SampleSeedData.samplePatientId),
      isNotEmpty,
    );

    final emergencyRepo = HiveEmergencyRepository(dbSecondRun);
    expect(
      await emergencyRepo.getContacts(SampleSeedData.samplePatientId),
      isNotEmpty,
    );
    expect(
      (await emergencyRepo.getPermission(SampleSeedData.samplePatientId))
          ?.isQrAccessEnabled,
      isTrue,
    );

    final responderRepo = HiveResponderRepository(dbSecondRun);
    expect(await responderRepo.getResponders(), isNotEmpty);

    final auditRepo = HiveAuditLogRepository(dbSecondRun);
    expect(await auditRepo.getAuditLogs(), isNotEmpty);

    await dbSecondRun.close();
  });
}
