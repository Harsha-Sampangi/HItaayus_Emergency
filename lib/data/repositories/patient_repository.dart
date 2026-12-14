import 'package:hitaayus/data/local/hive_boxes.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';
import 'package:hitaayus/data/models/patient_profile.dart';

/// Abstraction for patient profile persistence.
abstract class PatientRepository {
  Future<List<PatientProfile>> getAllPatients();
  Future<PatientProfile?> getPatientById(String id);
  Future<PatientProfile?> getPatientByHitaayusId(String hitaayusId);
  Future<PatientProfile?> getPatientByEmergencyToken(String tokenId);
  Future<void> savePatient(PatientProfile patient);
  Future<void> deletePatient(String id);
}

/// Hive CE implementation of [PatientRepository].
class HivePatientRepository implements PatientRepository {
  HivePatientRepository(this._db);

  final HiveDatabaseService _db;

  @override
  Future<List<PatientProfile>> getAllPatients() async {
    final box = _db.recordBox(HiveBoxes.patients);
    final list = box.values.map(PatientProfile.fromMap).toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  @override
  Future<PatientProfile?> getPatientById(String id) async {
    final raw = _db.recordBox(HiveBoxes.patients).get(id);
    if (raw == null) return null;
    return PatientProfile.fromMap(raw);
  }

  @override
  Future<PatientProfile?> getPatientByHitaayusId(String hitaayusId) async {
    final patients = await getAllPatients();
    for (final patient in patients) {
      if (patient.hitaayusId == hitaayusId) {
        return patient;
      }
    }
    return null;
  }

  @override
  Future<PatientProfile?> getPatientByEmergencyToken(String tokenId) async {
    final patients = await getAllPatients();
    for (final patient in patients) {
      if (patient.emergencyTokenId == tokenId) {
        return patient;
      }
    }
    return null;
  }

  @override
  Future<void> savePatient(PatientProfile patient) async {
    await _db.recordBox(HiveBoxes.patients).put(patient.id, patient.toMap());
  }

  @override
  Future<void> deletePatient(String id) async {
    await _db.recordBox(HiveBoxes.patients).delete(id);
  }
}
