import 'package:hitaayus/data/local/hive_boxes.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';
import 'package:hitaayus/data/models/models.dart';

/// Abstraction for emergency contacts, permissions, and opaque QR tokens.
abstract class EmergencyRepository {
  Future<List<EmergencyContact>> getContacts(String patientId);
  Future<void> saveContact(EmergencyContact contact);
  Future<void> deleteContact(String contactId);
  Future<void> deleteContactsForPatient(String patientId);

  Future<EmergencyPermission?> getPermission(String patientId);
  Future<void> savePermission(EmergencyPermission permission);
  Future<void> deletePermission(String patientId);

  Future<EmergencyTokenRecord?> getTokenRecord(String tokenId);
  Future<List<EmergencyTokenRecord>> getAllTokenRecords();
  Future<List<EmergencyTokenRecord>> getTokensForPatient(String patientId);
  Future<void> saveTokenRecord(EmergencyTokenRecord tokenRecord);
  Future<void> revokeToken(String tokenId);
  Future<void> revokeAllTokensForPatient(String patientId);
}

/// Hive CE implementation of [EmergencyRepository].
class HiveEmergencyRepository implements EmergencyRepository {
  HiveEmergencyRepository(this._db);

  final HiveDatabaseService _db;

  @override
  Future<List<EmergencyContact>> getContacts(String patientId) async {
    final contacts = _db
        .recordBox(HiveBoxes.emergencyContacts)
        .values
        .where((raw) => raw['patientId'] == patientId)
        .map(EmergencyContact.fromMap)
        .toList();
    contacts.sort((a, b) {
      if (a.isPrimary == b.isPrimary) return a.name.compareTo(b.name);
      return a.isPrimary ? -1 : 1;
    });
    return contacts;
  }

  @override
  Future<void> saveContact(EmergencyContact contact) async {
    await _db
        .recordBox(HiveBoxes.emergencyContacts)
        .put(contact.id, contact.toMap());
  }

  @override
  Future<void> deleteContact(String contactId) async {
    await _db.recordBox(HiveBoxes.emergencyContacts).delete(contactId);
  }

  @override
  Future<void> deleteContactsForPatient(String patientId) async {
    final box = _db.recordBox(HiveBoxes.emergencyContacts);
    final keysToDelete = <dynamic>[];
    for (final entry in box.toMap().entries) {
      if (entry.value['patientId'] == patientId) {
        keysToDelete.add(entry.key);
      }
    }
    if (keysToDelete.isNotEmpty) {
      await box.deleteAll(keysToDelete);
    }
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

  @override
  Future<void> deletePermission(String patientId) async {
    await _db.recordBox(HiveBoxes.emergencyPermissions).delete(patientId);
  }

  @override
  Future<EmergencyTokenRecord?> getTokenRecord(String tokenId) async {
    final raw = _db.recordBox(HiveBoxes.emergencyTokens).get(tokenId);
    if (raw == null) return null;
    return EmergencyTokenRecord.fromMap(raw);
  }

  @override
  Future<List<EmergencyTokenRecord>> getAllTokenRecords() async {
    return _db
        .recordBox(HiveBoxes.emergencyTokens)
        .values
        .map(EmergencyTokenRecord.fromMap)
        .toList();
  }

  @override
  Future<List<EmergencyTokenRecord>> getTokensForPatient(
    String patientId,
  ) async {
    final list = _db
        .recordBox(HiveBoxes.emergencyTokens)
        .values
        .where((raw) => raw['patientId'] == patientId)
        .map(EmergencyTokenRecord.fromMap)
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> saveTokenRecord(EmergencyTokenRecord tokenRecord) async {
    await _db
        .recordBox(HiveBoxes.emergencyTokens)
        .put(tokenRecord.tokenId, tokenRecord.toMap());
  }

  @override
  Future<void> revokeToken(String tokenId) async {
    final existing = await getTokenRecord(tokenId);
    if (existing == null || !existing.isActive) return;
    await saveTokenRecord(
      existing.copyWith(isActive: false, revokedAt: DateTime.now()),
    );
  }

  @override
  Future<void> revokeAllTokensForPatient(String patientId) async {
    final tokens = await getTokensForPatient(patientId);
    final now = DateTime.now();
    for (final token in tokens) {
      if (token.isActive) {
        await saveTokenRecord(token.copyWith(isActive: false, revokedAt: now));
      }
    }
  }
}
