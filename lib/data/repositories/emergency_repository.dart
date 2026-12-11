import 'package:hitaayus/data/local/hive_boxes.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';
import 'package:hitaayus/data/models/models.dart';

/// Abstraction for emergency contacts and patient emergency access permissions.
abstract class EmergencyRepository {
  Future<List<EmergencyContact>> getContacts(String patientId);
  Future<EmergencyPermission?> getPermission(String patientId);
  Future<void> savePermission(EmergencyPermission permission);
}

/// Hive CE implementation of [EmergencyRepository].
class HiveEmergencyRepository implements EmergencyRepository {
  HiveEmergencyRepository(this._db);

  final HiveDatabaseService _db;

  @override
  Future<List<EmergencyContact>> getContacts(String patientId) async {
    return _db
        .recordBox(HiveBoxes.emergencyContacts)
        .values
        .where((raw) => raw['patientId'] == patientId)
        .map(EmergencyContact.fromMap)
        .toList();
  }

  @override
  Future<EmergencyPermission?> getPermission(String patientId) async {
    final raw = _db.recordBox(HiveBoxes.emergencyPermissions).get(patientId);
    if (raw == null) return null;
    return EmergencyPermission.fromMap(raw);
  }

  @override
  Future<void> savePermission(EmergencyPermission permission) async {
    await _db
        .recordBox(HiveBoxes.emergencyPermissions)
        .put(permission.patientId, permission.toMap());
  }
}
