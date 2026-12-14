import 'package:hitaayus/data/local/hive_boxes.dart';
import 'package:hitaayus/data/local/hive_database_service.dart';
import 'package:hitaayus/data/models/models.dart';

/// Patient-isolated abstraction for all six medical history record categories.
abstract class MedicalHistoryRepository {
  Future<List<MedicalCondition>> getConditionsForPatient(String patientId);
  Future<void> saveCondition(MedicalCondition condition);
  Future<void> deleteCondition(String id);

  Future<List<Allergy>> getAllergiesForPatient(String patientId);
  Future<void> saveAllergy(Allergy allergy);
  Future<void> deleteAllergy(String id);

  Future<List<Medication>> getMedicationsForPatient(String patientId);
  Future<void> saveMedication(Medication medication);
  Future<void> deleteMedication(String id);

  Future<List<SurgeryRecord>> getSurgeriesForPatient(String patientId);
  Future<void> saveSurgery(SurgeryRecord surgery);
  Future<void> deleteSurgery(String id);

  Future<List<PrescriptionRecord>> getPrescriptionsForPatient(String patientId);
  Future<PrescriptionRecord?> getPrescriptionById(String id);
  Future<void> savePrescription(PrescriptionRecord prescription);
  Future<void> deletePrescription(String id);

  Future<List<DiagnosticReport>> getDiagnosticReportsForPatient(
    String patientId,
  );
  Future<DiagnosticReport?> getDiagnosticReportById(String id);
  Future<void> saveDiagnosticReport(DiagnosticReport report);
  Future<void> deleteDiagnosticReport(String id);

  /// Deletes all medical history records belonging to [patientId] and returns
  /// any local document file paths that should be cleaned up from disk.
  Future<List<String>> deleteAllRecordsForPatient(String patientId);
}

/// Hive CE implementation of [MedicalHistoryRepository] enforcing patient-level isolation.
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

  Future<void> _deleteMatchingByPatient(
    String boxName,
    String patientId,
  ) async {
    final box = _db.recordBox(boxName);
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
  Future<List<MedicalCondition>> getConditionsForPatient(
    String patientId,
  ) async {
    final items = _readByPatient(
      HiveBoxes.medicalConditions,
      patientId,
      MedicalCondition.fromMap,
    );
    items.sort((a, b) {
      if (a.status != b.status) {
        return a.status == ConditionStatus.active ? -1 : 1;
      }
      return b.diagnosedDate.compareTo(a.diagnosedDate);
    });
    return items;
  }

  @override
  Future<void> saveCondition(MedicalCondition condition) async {
    await _db
        .recordBox(HiveBoxes.medicalConditions)
        .put(condition.id, condition.toMap());
  }

  @override
  Future<void> deleteCondition(String id) async {
    await _db.recordBox(HiveBoxes.medicalConditions).delete(id);
  }

  @override
  Future<List<Allergy>> getAllergiesForPatient(String patientId) async {
    final items = _readByPatient(
      HiveBoxes.allergies,
      patientId,
      Allergy.fromMap,
    );
    items.sort((a, b) => b.severity.index.compareTo(a.severity.index));
    return items;
  }

  @override
  Future<void> saveAllergy(Allergy allergy) async {
    await _db.recordBox(HiveBoxes.allergies).put(allergy.id, allergy.toMap());
  }

  @override
  Future<void> deleteAllergy(String id) async {
    await _db.recordBox(HiveBoxes.allergies).delete(id);
  }

  @override
  Future<List<Medication>> getMedicationsForPatient(String patientId) async {
    final items = _readByPatient(
      HiveBoxes.medications,
      patientId,
      Medication.fromMap,
    );
    items.sort((a, b) {
      if (a.isActive != b.isActive) return a.isActive ? -1 : 1;
      return b.startDate.compareTo(a.startDate);
    });
    return items;
  }

  @override
  Future<void> saveMedication(Medication medication) async {
    await _db
        .recordBox(HiveBoxes.medications)
        .put(medication.id, medication.toMap());
  }

  @override
  Future<void> deleteMedication(String id) async {
    await _db.recordBox(HiveBoxes.medications).delete(id);
  }

  @override
  Future<List<SurgeryRecord>> getSurgeriesForPatient(String patientId) async {
    final items = _readByPatient(
      HiveBoxes.surgeries,
      patientId,
      SurgeryRecord.fromMap,
    );
    items.sort((a, b) => b.performedDate.compareTo(a.performedDate));
    return items;
  }

  @override
  Future<void> saveSurgery(SurgeryRecord surgery) async {
    await _db.recordBox(HiveBoxes.surgeries).put(surgery.id, surgery.toMap());
  }

  @override
  Future<void> deleteSurgery(String id) async {
    await _db.recordBox(HiveBoxes.surgeries).delete(id);
  }

  @override
  Future<List<PrescriptionRecord>> getPrescriptionsForPatient(
    String patientId,
  ) async {
    final items = _readByPatient(
      HiveBoxes.prescriptions,
      patientId,
      PrescriptionRecord.fromMap,
    );
    items.sort((a, b) => b.issuedDate.compareTo(a.issuedDate));
    return items;
  }

  @override
  Future<PrescriptionRecord?> getPrescriptionById(String id) async {
    final raw = _db.recordBox(HiveBoxes.prescriptions).get(id);
    if (raw == null) return null;
    return PrescriptionRecord.fromMap(raw);
  }

  @override
  Future<void> savePrescription(PrescriptionRecord prescription) async {
    await _db
        .recordBox(HiveBoxes.prescriptions)
        .put(prescription.id, prescription.toMap());
  }

  @override
  Future<void> deletePrescription(String id) async {
    await _db.recordBox(HiveBoxes.prescriptions).delete(id);
  }

  @override
  Future<List<DiagnosticReport>> getDiagnosticReportsForPatient(
    String patientId,
  ) async {
    final items = _readByPatient(
      HiveBoxes.diagnosticReports,
      patientId,
      DiagnosticReport.fromMap,
    );
    items.sort((a, b) => b.reportDate.compareTo(a.reportDate));
    return items;
  }

  @override
  Future<DiagnosticReport?> getDiagnosticReportById(String id) async {
    final raw = _db.recordBox(HiveBoxes.diagnosticReports).get(id);
    if (raw == null) return null;
    return DiagnosticReport.fromMap(raw);
  }

  @override
  Future<void> saveDiagnosticReport(DiagnosticReport report) async {
    await _db
        .recordBox(HiveBoxes.diagnosticReports)
        .put(report.id, report.toMap());
  }

  @override
  Future<void> deleteDiagnosticReport(String id) async {
    await _db.recordBox(HiveBoxes.diagnosticReports).delete(id);
  }

  @override
  Future<List<String>> deleteAllRecordsForPatient(String patientId) async {
    final filePaths = <String>[];
    for (final rx in await getPrescriptionsForPatient(patientId)) {
      if (rx.localFilePath != null && rx.localFilePath!.isNotEmpty) {
        filePaths.add(rx.localFilePath!);
      }
    }
    for (final report in await getDiagnosticReportsForPatient(patientId)) {
      if (report.localFilePath != null && report.localFilePath!.isNotEmpty) {
        filePaths.add(report.localFilePath!);
      }
    }

    await _deleteMatchingByPatient(HiveBoxes.medicalConditions, patientId);
    await _deleteMatchingByPatient(HiveBoxes.allergies, patientId);
    await _deleteMatchingByPatient(HiveBoxes.medications, patientId);
    await _deleteMatchingByPatient(HiveBoxes.surgeries, patientId);
    await _deleteMatchingByPatient(HiveBoxes.prescriptions, patientId);
    await _deleteMatchingByPatient(HiveBoxes.diagnosticReports, patientId);

    return filePaths;
  }
}
