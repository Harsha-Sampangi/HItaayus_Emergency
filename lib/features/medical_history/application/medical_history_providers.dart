import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/utils/id_generator.dart';
import 'package:hitaayus/data/models/models.dart';

/// Aggregated medical history overview scoped strictly to a single patient.
class MedicalHistorySummary {
  const MedicalHistorySummary({
    required this.conditions,
    required this.allergies,
    required this.medications,
    required this.surgeries,
    required this.prescriptions,
    required this.diagnosticReports,
  });

  final List<MedicalCondition> conditions;
  final List<Allergy> allergies;
  final List<Medication> medications;
  final List<SurgeryRecord> surgeries;
  final List<PrescriptionRecord> prescriptions;
  final List<DiagnosticReport> diagnosticReports;

  int get activeConditionsCount =>
      conditions.where((c) => c.status == ConditionStatus.active).length;

  int get severeAllergiesCount =>
      allergies.where((a) => a.severity == AllergySeverity.severe).length;

  int get activeMedicationsCount => medications.where((m) => m.isActive).length;
}

final conditionsForPatientProvider =
    FutureProvider.family<List<MedicalCondition>, String>((
      ref,
      patientId,
    ) async {
      await ref.watch(appBootstrapProvider.future);
      return ref
          .read(medicalHistoryRepositoryProvider)
          .getConditionsForPatient(patientId);
    });

final allergiesForPatientProvider =
    FutureProvider.family<List<Allergy>, String>((ref, patientId) async {
      await ref.watch(appBootstrapProvider.future);
      return ref
          .read(medicalHistoryRepositoryProvider)
          .getAllergiesForPatient(patientId);
    });

final medicationsForPatientProvider =
    FutureProvider.family<List<Medication>, String>((ref, patientId) async {
      await ref.watch(appBootstrapProvider.future);
      return ref
          .read(medicalHistoryRepositoryProvider)
          .getMedicationsForPatient(patientId);
    });

final surgeriesForPatientProvider =
    FutureProvider.family<List<SurgeryRecord>, String>((ref, patientId) async {
      await ref.watch(appBootstrapProvider.future);
      return ref
          .read(medicalHistoryRepositoryProvider)
          .getSurgeriesForPatient(patientId);
    });

final prescriptionsForPatientProvider =
    FutureProvider.family<List<PrescriptionRecord>, String>((
      ref,
      patientId,
    ) async {
      await ref.watch(appBootstrapProvider.future);
      return ref
          .read(medicalHistoryRepositoryProvider)
          .getPrescriptionsForPatient(patientId);
    });

final diagnosticReportsForPatientProvider =
    FutureProvider.family<List<DiagnosticReport>, String>((
      ref,
      patientId,
    ) async {
      await ref.watch(appBootstrapProvider.future);
      return ref
          .read(medicalHistoryRepositoryProvider)
          .getDiagnosticReportsForPatient(patientId);
    });

final medicalHistorySummaryForPatientProvider =
    FutureProvider.family<MedicalHistorySummary, String>((
      ref,
      patientId,
    ) async {
      final conditions = await ref.watch(
        conditionsForPatientProvider(patientId).future,
      );
      final allergies = await ref.watch(
        allergiesForPatientProvider(patientId).future,
      );
      final medications = await ref.watch(
        medicationsForPatientProvider(patientId).future,
      );
      final surgeries = await ref.watch(
        surgeriesForPatientProvider(patientId).future,
      );
      final prescriptions = await ref.watch(
        prescriptionsForPatientProvider(patientId).future,
      );
      final diagnosticReports = await ref.watch(
        diagnosticReportsForPatientProvider(patientId).future,
      );

      return MedicalHistorySummary(
        conditions: conditions,
        allergies: allergies,
        medications: medications,
        surgeries: surgeries,
        prescriptions: prescriptions,
        diagnosticReports: diagnosticReports,
      );
    });

/// Coordinates patient-scoped CRUD mutations and local attachment cleanup.
class MedicalHistoryActions {
  MedicalHistoryActions(this._ref);

  final Ref _ref;

  Future<void> saveCondition({
    required String patientId,
    MedicalCondition? existing,
    required String name,
    required DateTime diagnosedDate,
    required ConditionStatus status,
    required ClinicalSeverity severity,
    String? diagnosingDoctor,
    String? notes,
  }) async {
    final now = DateTime.now();
    final record = MedicalCondition(
      id: existing?.id ?? IdGenerator.generateRecordKey('cond'),
      patientId: patientId,
      name: name.trim(),
      status: status,
      severity: severity,
      diagnosedDate: diagnosedDate,
      diagnosingDoctor: _cleanOptional(diagnosingDoctor),
      notes: _cleanOptional(notes),
      isSample: existing?.isSample ?? false,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _ref.read(medicalHistoryRepositoryProvider).saveCondition(record);
    _ref.invalidate(conditionsForPatientProvider(patientId));
  }

  Future<void> deleteCondition({
    required String patientId,
    required String id,
  }) async {
    await _ref.read(medicalHistoryRepositoryProvider).deleteCondition(id);
    _ref.invalidate(conditionsForPatientProvider(patientId));
  }

  Future<void> saveAllergy({
    required String patientId,
    Allergy? existing,
    required String allergen,
    required AllergyCategory category,
    required String reaction,
    required AllergySeverity severity,
    String? notes,
  }) async {
    final now = DateTime.now();
    final record = Allergy(
      id: existing?.id ?? IdGenerator.generateRecordKey('allg'),
      patientId: patientId,
      allergen: allergen.trim(),
      category: category,
      reaction: reaction.trim(),
      severity: severity,
      notes: _cleanOptional(notes),
      isSample: existing?.isSample ?? false,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _ref.read(medicalHistoryRepositoryProvider).saveAllergy(record);
    _ref.invalidate(allergiesForPatientProvider(patientId));
  }

  Future<void> deleteAllergy({
    required String patientId,
    required String id,
  }) async {
    await _ref.read(medicalHistoryRepositoryProvider).deleteAllergy(id);
    _ref.invalidate(allergiesForPatientProvider(patientId));
  }

  Future<void> saveMedication({
    required String patientId,
    Medication? existing,
    required String name,
    required String strength,
    required String dosage,
    required String frequency,
    required DateTime startDate,
    DateTime? endDate,
    required bool isActive,
    String? prescribedBy,
    String? notes,
  }) async {
    final now = DateTime.now();
    final record = Medication(
      id: existing?.id ?? IdGenerator.generateRecordKey('med'),
      patientId: patientId,
      name: name.trim(),
      strength: strength.trim(),
      dosage: dosage.trim(),
      frequency: frequency.trim(),
      startDate: startDate,
      endDate: endDate,
      isActive: isActive,
      prescribedBy: _cleanOptional(prescribedBy),
      notes: _cleanOptional(notes),
      isSample: existing?.isSample ?? false,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _ref.read(medicalHistoryRepositoryProvider).saveMedication(record);
    _ref.invalidate(medicationsForPatientProvider(patientId));
  }

  Future<void> deleteMedication({
    required String patientId,
    required String id,
  }) async {
    await _ref.read(medicalHistoryRepositoryProvider).deleteMedication(id);
    _ref.invalidate(medicationsForPatientProvider(patientId));
  }

  Future<void> saveSurgery({
    required String patientId,
    SurgeryRecord? existing,
    required String procedureName,
    required DateTime performedDate,
    required String facilityName,
    String? surgeonName,
    String? notes,
  }) async {
    final now = DateTime.now();
    final record = SurgeryRecord(
      id: existing?.id ?? IdGenerator.generateRecordKey('surg'),
      patientId: patientId,
      procedureName: procedureName.trim(),
      performedDate: performedDate,
      facilityName: facilityName.trim(),
      surgeonName: _cleanOptional(surgeonName),
      notes: _cleanOptional(notes),
      isSample: existing?.isSample ?? false,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _ref.read(medicalHistoryRepositoryProvider).saveSurgery(record);
    _ref.invalidate(surgeriesForPatientProvider(patientId));
  }

  Future<void> deleteSurgery({
    required String patientId,
    required String id,
  }) async {
    await _ref.read(medicalHistoryRepositoryProvider).deleteSurgery(id);
    _ref.invalidate(surgeriesForPatientProvider(patientId));
  }

  Future<PrescriptionRecord> savePrescription({
    required String patientId,
    PrescriptionRecord? existing,
    required String title,
    required String prescriberName,
    required DateTime issuedDate,
    String? facilityName,
    String? localFilePath,
    String? attachmentName,
    String? attachmentType,
    String? notes,
  }) async {
    final now = DateTime.now();
    final record = PrescriptionRecord(
      id: existing?.id ?? IdGenerator.generateRecordKey('rx'),
      patientId: patientId,
      title: title.trim(),
      prescriberName: prescriberName.trim(),
      issuedDate: issuedDate,
      facilityName: _cleanOptional(facilityName),
      localFilePath: localFilePath,
      attachmentName: attachmentName,
      attachmentType: attachmentType,
      notes: _cleanOptional(notes),
      isSample: existing?.isSample ?? false,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    final previousPath = existing?.localFilePath;
    await _ref.read(medicalHistoryRepositoryProvider).savePrescription(record);
    if (previousPath != null && previousPath != localFilePath) {
      await _ref
          .read(documentStorageServiceProvider)
          .deleteManagedDocument(previousPath);
    }
    _ref.invalidate(prescriptionsForPatientProvider(patientId));
    return record;
  }

  Future<void> deletePrescription({
    required String patientId,
    required PrescriptionRecord record,
  }) async {
    await _ref
        .read(medicalHistoryRepositoryProvider)
        .deletePrescription(record.id);
    await _ref
        .read(documentStorageServiceProvider)
        .deleteManagedDocument(record.localFilePath);
    _ref.invalidate(prescriptionsForPatientProvider(patientId));
  }

  Future<DiagnosticReport> saveDiagnosticReport({
    required String patientId,
    DiagnosticReport? existing,
    required String title,
    required String category,
    required DateTime reportDate,
    required String facilityName,
    String? localFilePath,
    String? attachmentName,
    String? attachmentType,
    String? notes,
  }) async {
    final now = DateTime.now();
    final record = DiagnosticReport(
      id: existing?.id ?? IdGenerator.generateRecordKey('rep'),
      patientId: patientId,
      title: title.trim(),
      category: category.trim(),
      reportDate: reportDate,
      facilityName: facilityName.trim(),
      localFilePath: localFilePath,
      attachmentName: attachmentName,
      attachmentType: attachmentType,
      notes: _cleanOptional(notes),
      isSample: existing?.isSample ?? false,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    final previousPath = existing?.localFilePath;
    await _ref
        .read(medicalHistoryRepositoryProvider)
        .saveDiagnosticReport(record);
    if (previousPath != null && previousPath != localFilePath) {
      await _ref
          .read(documentStorageServiceProvider)
          .deleteManagedDocument(previousPath);
    }
    _ref.invalidate(diagnosticReportsForPatientProvider(patientId));
    return record;
  }

  Future<void> deleteDiagnosticReport({
    required String patientId,
    required DiagnosticReport record,
  }) async {
    await _ref
        .read(medicalHistoryRepositoryProvider)
        .deleteDiagnosticReport(record.id);
    await _ref
        .read(documentStorageServiceProvider)
        .deleteManagedDocument(record.localFilePath);
    _ref.invalidate(diagnosticReportsForPatientProvider(patientId));
  }

  String? _cleanOptional(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}

final medicalHistoryActionsProvider = Provider<MedicalHistoryActions>((ref) {
  return MedicalHistoryActions(ref);
});
