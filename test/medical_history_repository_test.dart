import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hitaayus/core/services/document_storage_service.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';
import 'package:hitaayus/data/local/sample_seed_data.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/data/repositories/medical_history_repository.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hitaayus_m3_repo_test_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('Patient-isolated medical history CRUD, chronological ordering, and Hive restart persistence', () async {
    final db1 = HiveDatabaseService();
    await db1.initialize(customPath: tempDir.path);
    final repo1 = HiveMedicalHistoryRepository(db1);

    const secondPatientId = 'pat-isolated-002';

    // Newly created patient must start with empty medical history (no sample leakage)
    expect(await repo1.getConditionsForPatient(secondPatientId), isEmpty);
    expect(await repo1.getAllergiesForPatient(secondPatientId), isEmpty);
    expect(await repo1.getMedicationsForPatient(secondPatientId), isEmpty);
    expect(await repo1.getSurgeriesForPatient(secondPatientId), isEmpty);
    expect(await repo1.getPrescriptionsForPatient(secondPatientId), isEmpty);
    expect(
      await repo1.getDiagnosticReportsForPatient(secondPatientId),
      isEmpty,
    );

    // Seeded demo patient retains fictional sample dataset
    final demoConditions = await repo1.getConditionsForPatient(
      SampleSeedData.samplePatientId,
    );
    expect(demoConditions, isNotEmpty);
    expect(demoConditions.every((c) => c.isSample), isTrue);

    final now = DateTime(2026, 4, 1, 10, 0);

    // Create & update condition for secondPatientId without duplicating
    final cond = MedicalCondition(
      id: 'cond-p2-1',
      patientId: secondPatientId,
      name: 'Hypothyroidism',
      status: ConditionStatus.active,
      severity: ClinicalSeverity.moderate,
      diagnosedDate: DateTime(2024, 5, 10),
      diagnosingDoctor: 'Dr. Nair',
      createdAt: now,
      updatedAt: now,
    );
    await repo1.saveCondition(cond);
    await repo1.saveCondition(
      cond.copyWith(status: ConditionStatus.resolved, updatedAt: now),
    );

    // Surgeries ordered newest first
    await repo1.saveSurgery(
      SurgeryRecord(
        id: 'surg-p2-older',
        patientId: secondPatientId,
        procedureName: 'Tonsillectomy',
        performedDate: DateTime(2012, 3, 1),
        facilityName: 'North Clinic',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await repo1.saveSurgery(
      SurgeryRecord(
        id: 'surg-p2-newer',
        patientId: secondPatientId,
        procedureName: 'ACL Reconstruction',
        performedDate: DateTime(2022, 9, 15),
        facilityName: 'Ortho Care',
        createdAt: now,
        updatedAt: now,
      ),
    );

    // Create dummy managed document file for prescription deletion test
    final docsFolder = Directory('${tempDir.path}/hitaayus_documents');
    await docsFolder.create(recursive: true);
    final rxFile = File('${docsFolder.path}/rx_test.pdf');
    await rxFile.writeAsString('%PDF-1.4 demo');

    await repo1.savePrescription(
      PrescriptionRecord(
        id: 'rx-p2-1',
        patientId: secondPatientId,
        title: 'Thyroid Follow-up',
        prescriberName: 'Dr. Nair',
        issuedDate: DateTime(2026, 3, 1),
        localFilePath: rxFile.path,
        attachmentName: 'rx_test.pdf',
        attachmentType: 'pdf',
        createdAt: now,
        updatedAt: now,
      ),
    );

    await db1.close();

    // Simulate restart
    final db2 = HiveDatabaseService();
    await db2.initialize(customPath: tempDir.path);
    final repo2 = HiveMedicalHistoryRepository(db2);

    // Verify isolation: demo patient did NOT receive secondPatientId records
    expect(
      (await repo2.getConditionsForPatient(SampleSeedData.samplePatientId))
          .any((c) => c.id == 'cond-p2-1'),
      isFalse,
    );

    final p2Conds = await repo2.getConditionsForPatient(secondPatientId);
    expect(p2Conds.length, 1);
    expect(p2Conds.single.status, ConditionStatus.resolved);

    final p2Surgeries = await repo2.getSurgeriesForPatient(secondPatientId);
    expect(p2Surgeries.map((s) => s.id).toList(), [
      'surg-p2-newer',
      'surg-p2-older',
    ]);

    // Cascade delete & document cleanup
    final removedFiles = await repo2.deleteAllRecordsForPatient(
      secondPatientId,
    );
    expect(removedFiles, [rxFile.path]);

    final docService = LocalDocumentStorageService();
    for (final f in removedFiles) {
      await docService.deleteManagedDocument(f);
    }
    expect(await rxFile.exists(), isFalse);
    expect(await repo2.getConditionsForPatient(secondPatientId), isEmpty);
    expect(await repo2.getPrescriptionsForPatient(secondPatientId), isEmpty);

    await db2.close();
  });

  test('Medical models parse Milestone 01 legacy maps cleanly', () {
    final legacyCondition = MedicalCondition.fromMap({
      'id': 'c1',
      'patientId': 'p1',
      'name': 'Asthma',
      'status': 'Managed',
      'diagnosedDate': DateTime(2020, 1, 1).toIso8601String(),
    });
    expect(legacyCondition.status, ConditionStatus.active);
    expect(legacyCondition.severity, ClinicalSeverity.moderate);

    final legacyMed = Medication.fromMap({
      'id': 'm1',
      'patientId': 'p1',
      'name': 'Inhaler',
      'dosage': '1 puff',
      'frequency': 'PRN',
      'isActive': true,
    });
    expect(legacyMed.strength, '');

    final legacyReport = DiagnosticReport.fromMap({
      'id': 'r1',
      'patientId': 'p1',
      'title': 'CBC',
      'category': 'Lab',
      'reportDate': DateTime(2025, 1, 1).toIso8601String(),
      'summary': 'Normal',
    });
    expect(legacyReport.notes, 'Normal');
  });
}
