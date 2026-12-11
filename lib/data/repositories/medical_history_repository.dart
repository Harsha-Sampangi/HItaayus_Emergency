import 'package:hitaayus/data/local/hive_boxes.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';
import 'package:hitaayus/data/models/models.dart';

/// Abstraction for patient medical history records (conditions, allergies,
/// medications, surgeries, prescriptions, and diagnostic reports).
abstract class MedicalHistoryRepository {
  Future<List<MedicalCondition>> getConditions(String patientId);
  Future<List<Allergy>> getAllergies(String patientId);
  Future<List<Medication>> getMedications(String patientId);
  Future<List<SurgeryRecord>> getSurgeries(String patientId);
  Future<List<PrescriptionRecord>> getPrescriptions(String patientId);
  Future<List<DiagnosticReport>> getDiagnosticReports(String patientId);
}

/// Hive CE implementation of [MedicalHistoryRepository].
class HiveMedicalHistoryRepository implements MedicalHistoryRepository {
  HiveMedicalHistoryRepository(this._db);

  final HiveDatabaseService _db;

  List<T> _readByPatient<T>(
    String boxName,
    String patientId,
    T Function(Map<dynamic, dynamic>) fromMap,
  ) {
    final box = _db.recordBox(boxName);
    return box.values
        .where((raw) => raw['patientId'] == patientId)
        .map(fromMap)
        .toList();
  }

  @override
  Future<List<MedicalCondition>> getConditions(String patientId) async {
    return _readByPatient(
      HiveBoxes.medicalConditions,
      patientId,
      MedicalCondition.fromMap,
    );
  }

  @override
  Future<List<Allergy>> getAllergies(String patientId) async {
    return _readByPatient(HiveBoxes.allergies, patientId, Allergy.fromMap);
  }

  @override
  Future<List<Medication>> getMedications(String patientId) async {
    return _readByPatient(HiveBoxes.medications, patientId, Medication.fromMap);
  }

  @override
  Future<List<SurgeryRecord>> getSurgeries(String patientId) async {
    return _readByPatient(
      HiveBoxes.surgeries,
      patientId,
      SurgeryRecord.fromMap,
    );
  }

  @override
  Future<List<PrescriptionRecord>> getPrescriptions(String patientId) async {
    return _readByPatient(
      HiveBoxes.prescriptions,
      patientId,
      PrescriptionRecord.fromMap,
    );
  }

  @override
  Future<List<DiagnosticReport>> getDiagnosticReports(String patientId) async {
    return _readByPatient(
      HiveBoxes.diagnosticReports,
      patientId,
      DiagnosticReport.fromMap,
    );
  }
}
