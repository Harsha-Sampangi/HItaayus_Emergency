import 'package:hitaayus/data/local/hive_boxes.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';
import 'package:hitaayus/data/models/models.dart';

/// Abstraction for demo responder profiles and simulated verification states.
abstract class ResponderRepository {
  Future<List<ResponderProfile>> getResponders();
  Future<ResponderProfile?> getResponderById(String id);
  Future<void> saveResponder(ResponderProfile responder);
  Future<void> updateVerificationStatus(
    String responderId,
    ResponderVerificationStatus status,
  );
}

/// Abstraction for emergency access audit logs.
abstract class AuditLogRepository {
  Future<List<EmergencyAccessLog>> getAuditLogs();
  Future<List<EmergencyAccessLog>> getAuditLogsForPatient(String patientId);
  Future<void> addAuditLog(EmergencyAccessLog log);
}

class HiveResponderRepository implements ResponderRepository {
  HiveResponderRepository(this._db);

  final HiveDatabaseService _db;

  @override
  Future<List<ResponderProfile>> getResponders() async {
    final list = _db
        .recordBox(HiveBoxes.responders)
        .values
        .map(ResponderProfile.fromMap)
        .toList();
    list.sort((a, b) => a.fullName.compareTo(b.fullName));
    return list;
  }

  @override
  Future<ResponderProfile?> getResponderById(String id) async {
    final raw = _db.recordBox(HiveBoxes.responders).get(id);
    if (raw == null) return null;
    return ResponderProfile.fromMap(raw);
  }

  @override
  Future<void> saveResponder(ResponderProfile responder) async {
    await _db
        .recordBox(HiveBoxes.responders)
        .put(responder.id, responder.toMap());
  }

  @override
  Future<void> updateVerificationStatus(
    String responderId,
    ResponderVerificationStatus status,
  ) async {
    final existing = await getResponderById(responderId);
    if (existing == null) return;
    await saveResponder(existing.copyWith(verificationStatus: status));
  }
}

class HiveAuditLogRepository implements AuditLogRepository {
  HiveAuditLogRepository(this._db);

  final HiveDatabaseService _db;

  @override
  Future<List<EmergencyAccessLog>> getAuditLogs() async {
    final logs = _db
        .recordBox(HiveBoxes.auditLogs)
        .values
        .map(EmergencyAccessLog.fromMap)
        .toList();
    logs.sort((a, b) => b.accessedAt.compareTo(a.accessedAt));
    return logs;
  }

  @override
  Future<List<EmergencyAccessLog>> getAuditLogsForPatient(
    String patientId,
  ) async {
    final logs = _db
        .recordBox(HiveBoxes.auditLogs)
        .values
        .where((raw) => raw['patientId'] == patientId)
        .map(EmergencyAccessLog.fromMap)
        .toList();
    logs.sort((a, b) => b.accessedAt.compareTo(a.accessedAt));
    return logs;
  }

  @override
  Future<void> addAuditLog(EmergencyAccessLog log) async {
    await _db.recordBox(HiveBoxes.auditLogs).put(log.id, log.toMap());
  }
}
