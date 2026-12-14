import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hitaayus/core/utils/id_generator.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';
import 'package:hitaayus/data/local/sample_seed_data.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/data/repositories/emergency_repository.dart';
import 'package:hitaayus/data/repositories/medical_history_repository.dart';
import 'package:hitaayus/data/repositories/patient_repository.dart';
import 'package:hitaayus/data/repositories/responder_audit_repository.dart';
import 'package:hitaayus/features/emergency/application/emergency_access_service.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hitaayus_m4_service_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  EmergencyAccessService buildService(HiveDatabaseService db) {
    return EmergencyAccessService(
      patientRepository: HivePatientRepository(db),
      emergencyRepository: HiveEmergencyRepository(db),
      medicalHistoryRepository: HiveMedicalHistoryRepository(db),
      responderRepository: HiveResponderRepository(db),
      auditLogRepository: HiveAuditLogRepository(db),
    );
  }

  test('Secure QR token generation guarantees uniqueness and format', () {
    final generated = <String>{};
    for (var i = 0; i < 200; i++) {
      final token = IdGenerator.generateEmergencyTokenId(generated);
      expect(EmergencyAccessService.isValidTokenFormat(token), isTrue);
      expect(generated.add(token), isTrue);
    }
  });

  test('EmergencyAccessService enforces responder approval, token revocation, permissions, and Hive persistence', () async {
    final db1 = HiveDatabaseService();
    await db1.initialize(customPath: tempDir.path);
    final service1 = buildService(db1);
    final emergencyRepo1 = HiveEmergencyRepository(db1);
    final patientRepo1 = HivePatientRepository(db1);
    final responderRepo1 = HiveResponderRepository(db1);

    final demoToken = SampleSeedData.emergencyToken.tokenId;

    // 1. Approved responder resolves valid token
    final grantedDecision = await service1.evaluateAndLogAccess(
      EmergencyAccessRequest(
        rawPayload: demoToken,
        responderId: SampleSeedData.sampleResponderId,
        accessMethod: 'QR Scan',
      ),
    );
    expect(grantedDecision.isGranted, isTrue);
    expect(grantedDecision.snapshot?.patientName, 'Aarav Mehta');
    expect(grantedDecision.snapshot?.bloodGroup, 'O+');
    expect(grantedDecision.snapshot?.severeAllergies, isNotEmpty);
    expect(grantedDecision.snapshot?.emergencyContacts, isNotEmpty);
    expect(grantedDecision.auditLog.wasGranted, isTrue);

    // 2. Unverified (pending & rejected) responders are denied
    final pendingDecision = await service1.evaluateAndLogAccess(
      EmergencyAccessRequest(
        rawPayload: demoToken,
        responderId: 'resp-demo-002',
        accessMethod: 'Manual Token Lookup',
      ),
    );
    expect(pendingDecision.isGranted, isFalse);
    expect(
      pendingDecision.denialReason,
      EmergencyDenialReason.responderNotApproved,
    );
    expect(pendingDecision.snapshot, isNull);
    expect(pendingDecision.auditLog.wasGranted, isFalse);

    final rejectedDecision = await service1.evaluateAndLogAccess(
      EmergencyAccessRequest(
        rawPayload: demoToken,
        responderId: 'resp-demo-003',
        accessMethod: 'Manual Token Lookup',
      ),
    );
    expect(rejectedDecision.isGranted, isFalse);
    expect(
      rejectedDecision.denialReason,
      EmergencyDenialReason.responderNotApproved,
    );

    // 3. Malformed payload & unknown token rejected
    final malformedDecision = await service1.evaluateAndLogAccess(
      const EmergencyAccessRequest(
        rawPayload: '{"name":"Aarav","blood":"O+"}',
        responderId: SampleSeedData.sampleResponderId,
        accessMethod: 'QR Scan',
      ),
    );
    expect(malformedDecision.isGranted, isFalse);
    expect(
      malformedDecision.denialReason,
      EmergencyDenialReason.malformedPayload,
    );

    final unknownDecision = await service1.evaluateAndLogAccess(
      const EmergencyAccessRequest(
        rawPayload: 'HTY-EMG-ZZZZ-9999-XXXX',
        responderId: SampleSeedData.sampleResponderId,
        accessMethod: 'Manual Token Lookup',
      ),
    );
    expect(unknownDecision.isGranted, isFalse);
    expect(unknownDecision.denialReason, EmergencyDenialReason.unknownToken);

    // 4. Field-level permissions filter out restricted fields
    final perm = (await emergencyRepo1.getPermission(
      SampleSeedData.samplePatientId,
    ))!;
    await emergencyRepo1.savePermission(
      perm.copyWith(
        shareAllergies: false,
        shareMedications: false,
        shareEmergencyContacts: false,
        updatedAt: DateTime(2026, 5, 1),
      ),
    );

    final partialDecision = await service1.evaluateAndLogAccess(
      EmergencyAccessRequest(
        rawPayload: demoToken,
        responderId: SampleSeedData.sampleResponderId,
        accessMethod: 'QR Scan',
      ),
    );
    expect(partialDecision.isGranted, isTrue);
    expect(partialDecision.snapshot?.bloodGroup, 'O+');
    expect(partialDecision.snapshot?.severeAllergies, isEmpty);
    expect(partialDecision.snapshot?.otherAllergies, isEmpty);
    expect(partialDecision.snapshot?.medications, isEmpty);
    expect(partialDecision.snapshot?.emergencyContacts, isEmpty);
    expect(
      partialDecision.snapshot?.isGranted(EmergencyCategory.allergies),
      isFalse,
    );

    // 5. Revoke old token & regenerate new token
    await emergencyRepo1.revokeToken(demoToken);
    final newToken = IdGenerator.generateEmergencyTokenId({demoToken});
    await emergencyRepo1.saveTokenRecord(
      EmergencyTokenRecord(
        tokenId: newToken,
        patientId: SampleSeedData.samplePatientId,
        isActive: true,
        createdAt: DateTime(2026, 5, 2),
      ),
    );
    final patient = (await patientRepo1.getPatientById(
      SampleSeedData.samplePatientId,
    ))!;
    await patientRepo1.savePatient(
      patient.copyWith(emergencyTokenId: newToken),
    );

    // Admin approves resp-demo-002
    await responderRepo1.updateVerificationStatus(
      'resp-demo-002',
      ResponderVerificationStatus.approved,
    );

    await db1.close();

    // Simulate restart
    final db2 = HiveDatabaseService();
    await db2.initialize(customPath: tempDir.path);
    final service2 = buildService(db2);
    final auditRepo2 = HiveAuditLogRepository(db2);
    final emergencyRepo2 = HiveEmergencyRepository(db2);
    final patientRepo2 = HivePatientRepository(db2);

    // Old revoked token must be rejected after restart
    final revokedDecision = await service2.evaluateAndLogAccess(
      EmergencyAccessRequest(
        rawPayload: demoToken,
        responderId: 'resp-demo-002',
        accessMethod: 'QR Scan',
      ),
    );
    expect(revokedDecision.isGranted, isFalse);
    expect(revokedDecision.denialReason, EmergencyDenialReason.revokedToken);

    // New token succeeds for newly approved responder, preserving restricted perms
    final newTokenDecision = await service2.evaluateAndLogAccess(
      EmergencyAccessRequest(
        rawPayload: newToken,
        responderId: 'resp-demo-002',
        accessMethod: 'QR Scan',
      ),
    );
    expect(newTokenDecision.isGranted, isTrue);
    expect(newTokenDecision.snapshot?.bloodGroup, 'O+');
    expect(newTokenDecision.snapshot?.severeAllergies, isEmpty);

    // Historical audit logs preserved
    final allLogs = await auditRepo2.getAuditLogs();
    expect(allLogs.length, greaterThanOrEqualTo(7));

    // 6. Deleting patient revokes associated tokens while preserving audit history
    await patientRepo2.deletePatient(SampleSeedData.samplePatientId);
    await emergencyRepo2.revokeAllTokensForPatient(
      SampleSeedData.samplePatientId,
    );
    await emergencyRepo2.deletePermission(SampleSeedData.samplePatientId);

    final afterDeleteDecision = await service2.evaluateAndLogAccess(
      EmergencyAccessRequest(
        rawPayload: newToken,
        responderId: SampleSeedData.sampleResponderId,
        accessMethod: 'Manual Token Lookup',
      ),
    );
    expect(afterDeleteDecision.isGranted, isFalse);
    expect(
      afterDeleteDecision.denialReason,
      EmergencyDenialReason.revokedToken,
    );
    expect(
      (await auditRepo2.getAuditLogs()).length,
      greaterThan(allLogs.length),
    );

    await db2.close();
  });
}
