import 'package:hitaayus/data/local/hive_boxes.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';
import 'package:hitaayus/data/models/models.dart';

/// Abstraction for responder profiles and emergency access audit logs.
abstract class ResponderRepository {
  Future<List<ResponderProfile>> getResponders();
}

abstract class AuditLogRepository {
  Future<List<EmergencyAccessLog>> getAuditLogs();
  Future<void> addAuditLog(EmergencyAccessLog log);
}

class HiveResponderRepository implements ResponderRepository {
  HiveResponderRepository(this._db);

  final HiveDatabaseService _db;

  @override
  Future<List<ResponderProfile>> getResponders() async {
    return _db
        .recordBox(HiveBoxes.responders)
        .values
        .map(ResponderProfile.fromMap)
        .toList();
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
  Future<void> addAuditLog(EmergencyAccessLog log) async {
    await _db.recordBox(HiveBoxes.auditLogs).put(log.id, log.toMap());
  }
}
