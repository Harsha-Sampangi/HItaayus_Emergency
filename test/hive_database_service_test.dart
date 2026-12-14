import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hitaayus/core/constants/user_role.dart';
import 'package:hitaayus/core/services/profile_photo_service.dart';
import 'package:hitaayus/core/utils/id_generator.dart';
import 'package:hitaayus/core/utils/input_validators.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';
import 'package:hitaayus/data/local/sample_seed_data.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/data/repositories/emergency_repository.dart';
import 'package:hitaayus/data/repositories/patient_repository.dart';
import 'package:hitaayus/data/repositories/preferences_repository.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hitaayus_m2_hive_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('IdGenerator generates unique, non-sequential Hitaayus IDs', () {
    final generated = <String>{};
    for (var i = 0; i < 200; i++) {
      final id = IdGenerator.generateHitaayusPatientId(generated);
      expect(id, matches(RegExp(r'^HTY-[A-Z0-9]{4}-[A-Z0-9]{4}$')));
      expect(generated.add(id), isTrue);
    }
  });

  test('InputValidators validate required fields, DOB, phone, and email', () {
    expect(
      InputValidators.validateRequiredText('', fieldName: 'Full name'),
      isNotNull,
    );
    expect(
      InputValidators.validateRequiredText('A', fieldName: 'Full name'),
      isNotNull,
    );
    expect(
      InputValidators.validateRequiredText('Priya', fieldName: 'Full name'),
      isNull,
    );

    final now = DateTime(2026, 6, 15);
    expect(InputValidators.validateDateOfBirth(null, now: now), isNotNull);
    expect(
      InputValidators.validateDateOfBirth(DateTime(2027, 1, 1), now: now),
      isNotNull,
    );
    expect(
      InputValidators.validateDateOfBirth(DateTime(1890, 1, 1), now: now),
      isNotNull,
    );
    expect(
      InputValidators.validateDateOfBirth(DateTime(1996, 6, 15), now: now),
      isNull,
    );
    expect(InputValidators.calculateAge(DateTime(1996, 6, 15), now: now), 30);

    expect(InputValidators.validatePhoneNumber('12345'), isNotNull);
    expect(InputValidators.validatePhoneNumber('+91 98765 43210'), isNull);
    expect(InputValidators.validateOptionalEmail(''), isNull);
    expect(InputValidators.validateOptionalEmail('bad-email'), isNotNull);
    expect(InputValidators.validateOptionalEmail('priya@demo.org'), isNull);
  });

  test('Hive persistence survives restart for multiple profiles, edits, contacts, and active selection', () async {
    final dbFirst = HiveDatabaseService();
    await dbFirst.initialize(customPath: tempDir.path);

    final patientRepoFirst = HivePatientRepository(dbFirst);
    final emergencyRepoFirst = HiveEmergencyRepository(dbFirst);
    final prefsFirst = HivePreferencesRepository(dbFirst);

    await prefsFirst.setOnboardingCompleted(true);
    await prefsFirst.setSelectedRole(UserRole.patient);

    // Register two additional patients
    final id1 = IdGenerator.generateHitaayusPatientId(
      (await patientRepoFirst.getAllPatients()).map((p) => p.hitaayusId),
    );
    final pat2 = PatientProfile(
      id: 'pat_custom_002',
      hitaayusId: id1,
      fullName: 'Diya Sharma',
      dateOfBirth: DateTime(1996, 3, 12),
      bloodGroup: 'A+',
      gender: 'Female',
      phoneNumber: '+91 98000 00202',
      email: 'diya@demo.local',
      address: '42 Lake Road, Pune',
      emergencyTokenId: IdGenerator.generateEmergencyTokenId(const []),
      createdAt: DateTime(2026, 2, 1),
      updatedAt: DateTime(2026, 2, 1),
    );
    await patientRepoFirst.savePatient(pat2);
    await emergencyRepoFirst.saveContact(
      const EmergencyContact(
        id: 'ec_custom_002',
        patientId: 'pat_custom_002',
        name: 'Karan Sharma',
        relationship: 'Brother',
        phoneNumber: '+91 98000 00203',
        isPrimary: true,
      ),
    );

    // Update pat2 without creating a duplicate
    await patientRepoFirst.savePatient(
      pat2.copyWith(fullName: 'Diya S. Rao', updatedAt: DateTime(2026, 2, 2)),
    );
    await prefsFirst.setActivePatientId(pat2.id);
    await dbFirst.close();

    // Reopen Hive CE to simulate full app restart
    final dbSecond = HiveDatabaseService();
    await dbSecond.initialize(customPath: tempDir.path);

    final patientRepoSecond = HivePatientRepository(dbSecond);
    final emergencyRepoSecond = HiveEmergencyRepository(dbSecond);
    final prefsSecond = HivePreferencesRepository(dbSecond);

    expect(prefsSecond.isOnboardingCompleted(), isTrue);
    expect(prefsSecond.getActivePatientId(), 'pat_custom_002');

    final allPatients = await patientRepoSecond.getAllPatients();
    expect(allPatients.length, 2);
    expect(
      allPatients.where((p) => p.id == 'pat_custom_002').single.fullName,
      'Diya S. Rao',
    );
    expect(
      (await patientRepoSecond.getPatientById(SampleSeedData.samplePatientId))
          ?.fullName,
      'Aarav Mehta',
    );

    final contacts = await emergencyRepoSecond.getContacts('pat_custom_002');
    expect(contacts.length, 1);
    expect(contacts.first.name, 'Karan Sharma');

    // Delete pat2 and its contacts
    await patientRepoSecond.deletePatient('pat_custom_002');
    await emergencyRepoSecond.deleteContactsForPatient('pat_custom_002');
    await emergencyRepoSecond.deletePermission('pat_custom_002');

    expect((await patientRepoSecond.getAllPatients()).length, 1);
    expect(await emergencyRepoSecond.getContacts('pat_custom_002'), isEmpty);

    await dbSecond.close();
  });

  test('PatientProfile.fromMap remains backward-compatible and missing photo paths are handled safely', () {
    final legacyMap = <String, dynamic>{
      'id': 'pat-legacy-1',
      'fullName': 'Legacy Patient',
      'dateOfBirth': DateTime(1988, 5, 20).toIso8601String(),
      'bloodGroup': 'B+',
      'gender': 'Male',
      'phoneNumber': '+91 98000 00999',
      'emergencyTokenId': 'HTY-EMG-LEG-1',
      'createdAt': DateTime(2025, 1, 1).toIso8601String(),
      'updatedAt': DateTime(2025, 1, 1).toIso8601String(),
      'avatarPath': '${tempDir.path}/deleted_photo.jpg',
    };

    final parsed = PatientProfile.fromMap(legacyMap);
    expect(parsed.hitaayusId, startsWith('HTY-'));
    expect(parsed.email, isNull);

    final photoService = LocalProfilePhotoService();
    expect(photoService.avatarExists(parsed.avatarPath), isFalse);
  });
}
