import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hitaayus/app/app.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/services/document_storage_service.dart';
import 'package:hitaayus/data/local/sample_seed_data.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/data/repositories/medical_history_repository.dart';
import 'package:hitaayus/features/onboarding/presentation/splash_screen.dart';

import 'widget_test.dart';

class InMemoryMedicalHistoryRepository implements MedicalHistoryRepository {
  InMemoryMedicalHistoryRepository({bool seed = true}) {
    if (seed) {
      for (final c in SampleSeedData.conditions) {
        _conditions[c.id] = c;
      }
      for (final a in SampleSeedData.allergies) {
        _allergies[a.id] = a;
      }
      for (final m in SampleSeedData.medications) {
        _medications[m.id] = m;
      }
      for (final s in SampleSeedData.surgeries) {
        _surgeries[s.id] = s;
      }
      for (final p in SampleSeedData.prescriptions) {
        _prescriptions[p.id] = p;
      }
      for (final r in SampleSeedData.diagnosticReports) {
        _reports[r.id] = r;
      }
    }
  }

  final Map<String, MedicalCondition> _conditions = {};
  final Map<String, Allergy> _allergies = {};
  final Map<String, Medication> _medications = {};
  final Map<String, SurgeryRecord> _surgeries = {};
  final Map<String, PrescriptionRecord> _prescriptions = {};
  final Map<String, DiagnosticReport> _reports = {};

  @override
  Future<List<Allergy>> getAllergiesForPatient(String patientId) async {
    final items = _allergies.values
        .where((e) => e.patientId == patientId)
        .toList();
    items.sort((a, b) => b.severity.index.compareTo(a.severity.index));
    return items;
  }

  @override
  Future<void> saveAllergy(Allergy allergy) async =>
      _allergies[allergy.id] = allergy;

  @override
  Future<void> deleteAllergy(String id) async => _allergies.remove(id);

  @override
  Future<List<MedicalCondition>> getConditionsForPatient(
    String patientId,
  ) async {
    final items = _conditions.values
        .where((e) => e.patientId == patientId)
        .toList();
    items.sort((a, b) => b.diagnosedDate.compareTo(a.diagnosedDate));
    return items;
  }

  @override
  Future<void> saveCondition(MedicalCondition condition) async =>
      _conditions[condition.id] = condition;

  @override
  Future<void> deleteCondition(String id) async => _conditions.remove(id);

  @override
  Future<List<Medication>> getMedicationsForPatient(String patientId) async {
    final items = _medications.values
        .where((e) => e.patientId == patientId)
        .toList();
    items.sort((a, b) => b.startDate.compareTo(a.startDate));
    return items;
  }

  @override
  Future<void> saveMedication(Medication medication) async =>
      _medications[medication.id] = medication;

  @override
  Future<void> deleteMedication(String id) async => _medications.remove(id);

  @override
  Future<List<SurgeryRecord>> getSurgeriesForPatient(String patientId) async {
    final items = _surgeries.values
        .where((e) => e.patientId == patientId)
        .toList();
    items.sort((a, b) => b.performedDate.compareTo(a.performedDate));
    return items;
  }

  @override
  Future<void> saveSurgery(SurgeryRecord surgery) async =>
      _surgeries[surgery.id] = surgery;

  @override
  Future<void> deleteSurgery(String id) async => _surgeries.remove(id);

  @override
  Future<List<PrescriptionRecord>> getPrescriptionsForPatient(
    String patientId,
  ) async {
    final items = _prescriptions.values
        .where((e) => e.patientId == patientId)
        .toList();
    items.sort((a, b) => b.issuedDate.compareTo(a.issuedDate));
    return items;
  }

  @override
  Future<PrescriptionRecord?> getPrescriptionById(String id) async =>
      _prescriptions[id];

  @override
  Future<void> savePrescription(PrescriptionRecord prescription) async =>
      _prescriptions[prescription.id] = prescription;

  @override
  Future<void> deletePrescription(String id) async => _prescriptions.remove(id);

  @override
  Future<List<DiagnosticReport>> getDiagnosticReportsForPatient(
    String patientId,
  ) async {
    final items = _reports.values
        .where((e) => e.patientId == patientId)
        .toList();
    items.sort((a, b) => b.reportDate.compareTo(a.reportDate));
    return items;
  }

  @override
  Future<DiagnosticReport?> getDiagnosticReportById(String id) async =>
      _reports[id];

  @override
  Future<void> saveDiagnosticReport(DiagnosticReport report) async =>
      _reports[report.id] = report;

  @override
  Future<void> deleteDiagnosticReport(String id) async => _reports.remove(id);

  @override
  Future<List<String>> deleteAllRecordsForPatient(String patientId) async {
    final paths = <String>[];
    for (final rx in _prescriptions.values.where(
      (r) => r.patientId == patientId,
    )) {
      if (rx.localFilePath != null) paths.add(rx.localFilePath!);
    }
    for (final rep in _reports.values.where((r) => r.patientId == patientId)) {
      if (rep.localFilePath != null) paths.add(rep.localFilePath!);
    }
    _conditions.removeWhere((_, v) => v.patientId == patientId);
    _allergies.removeWhere((_, v) => v.patientId == patientId);
    _medications.removeWhere((_, v) => v.patientId == patientId);
    _surgeries.removeWhere((_, v) => v.patientId == patientId);
    _prescriptions.removeWhere((_, v) => v.patientId == patientId);
    _reports.removeWhere((_, v) => v.patientId == patientId);
    return paths;
  }
}

class FakeDocumentStorageService implements DocumentStorageService {
  FakeDocumentStorageService(this.tempDir);

  final Directory tempDir;
  final List<String> deletedPaths = [];
  int _counter = 0;

  @override
  Future<StoredDocumentResult?> pickDocumentFile({
    required String patientId,
    required String category,
  }) async {
    _counter++;
    final file = File('${tempDir.path}/${category}_$_counter.pdf');
    file.writeAsStringSync('%PDF-1.4 fake document $_counter');
    return StoredDocumentResult(
      localFilePath: file.path,
      fileName: '${category}_$_counter.pdf',
      fileType: 'pdf',
    );
  }

  @override
  Future<StoredDocumentResult?> pickImageFromGallery({
    required String patientId,
    required String category,
  }) async {
    _counter++;
    final file = File('${tempDir.path}/${category}_$_counter.png');
    file.writeAsBytesSync([137, 80, 78, 71, 13, 10, 26, 10]);
    return StoredDocumentResult(
      localFilePath: file.path,
      fileName: '${category}_$_counter.png',
      fileType: 'image',
    );
  }

  @override
  Future<void> deleteManagedDocument(String? filePath) async {
    if (filePath == null) return;
    deletedPaths.add(filePath);
    final f = File(filePath);
    if (f.existsSync()) f.deleteSync();
  }

  @override
  bool documentExists(String? filePath) =>
      filePath != null && File(filePath).existsSync();

  @override
  int? documentSizeBytes(String? filePath) =>
      documentExists(filePath) ? File(filePath!).lengthSync() : null;
}

Future<void> _pumpTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _pickDefaultDate(WidgetTester tester, Key fieldKey) async {
  final target = find.descendant(
    of: find.byKey(fieldKey),
    matching: find.byType(InkWell),
  );
  await tester.ensureVisible(target);
  await tester.tap(target);
  await _pumpTransition(tester);
  await tester.tap(find.text('OK'));
  await _pumpTransition(tester);
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hitaayus_m3_widget_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets(
    'Medical History Dashboard, 6 categories CRUD, filtering, document cleanup, and patient isolation',
    (WidgetTester tester) async {
      final patientRepo = InMemoryPatientRepository(seed: true);
      final secondPatient = PatientProfile(
        id: 'pat-002',
        hitaayusId: 'HTY-2222-TEST',
        fullName: 'Meera Nair',
        dateOfBirth: DateTime(1995, 4, 10),
        bloodGroup: 'B+',
        gender: 'Female',
        phoneNumber: '+91 98000 11111',
        emergencyTokenId: 'HTY-EMG-2222-TEST',
        createdAt: DateTime(2026, 2, 1),
        updatedAt: DateTime(2026, 2, 1),
      );
      await patientRepo.savePatient(secondPatient);

      final medicalRepo = InMemoryMedicalHistoryRepository(seed: true);
      final prefsRepo = InMemoryPreferencesRepository(onboarding: true);
      final docService = FakeDocumentStorageService(tempDir);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appBootstrapProvider.overrideWith((ref) async {}),
            patientRepositoryProvider.overrideWithValue(patientRepo),
            medicalHistoryRepositoryProvider.overrideWithValue(medicalRepo),
            preferencesRepositoryProvider.overrideWithValue(prefsRepo),
            auditLogRepositoryProvider.overrideWithValue(
              InMemoryAuditLogRepository(),
            ),
            profilePhotoServiceProvider.overrideWithValue(
              FakeProfilePhotoService(),
            ),
            documentStorageServiceProvider.overrideWithValue(docService),
            splashNavigationDelayProvider.overrideWithValue(Duration.zero),
          ],
          child: const HitaayusApp(),
        ),
      );

      // Navigate Role Selection -> Patient Auth -> Aarav Mehta -> Dashboard -> Medical History
      await _pumpTransition(tester);
      await tester.tap(find.text('Patient'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Aarav Mehta'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Medical History').last);
      await _pumpTransition(tester);

      expect(find.text('Medical History'), findsWidgets);
      expect(find.text('Aarav Mehta'), findsOneWidget);
      expect(find.text('1 Severe'), findsOneWidget);
      await tester.ensureVisible(find.text('Mild Persistent Asthma'));
      expect(find.text('Mild Persistent Asthma'), findsOneWidget);

      // Switch patient to Meera Nair -> must show empty states (patient isolation)
      await tester.tap(find.text('Switch'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Meera Nair'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Medical History').last);
      await _pumpTransition(tester);

      expect(find.text('Meera Nair'), findsOneWidget);
      expect(
        find.text('No medical conditions recorded for this patient yet.'),
        findsOneWidget,
      );

      // 1 & 2. Conditions CRUD + Form validation
      await tester.ensureVisible(find.text('Open Conditions'));
      await tester.tap(find.text('Open Conditions'));
      await _pumpTransition(tester);
      expect(find.text('No Conditions Recorded'), findsOneWidget);

      await tester.tap(find.text('Add Condition').first);
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Save Condition'));
      await tester.tap(find.text('Save Condition'));
      await tester.pump();
      expect(find.text('Condition name is required.'), findsOneWidget);
      expect(find.text('Diagnosis date is required.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('cond_name_field')),
        'Seasonal Migraine',
      );
      await _pickDefaultDate(tester, const Key('cond_date_picker'));
      await tester.ensureVisible(find.text('Save Condition'));
      await tester.tap(find.text('Save Condition'));
      await _pumpTransition(tester);
      expect(find.text('Seasonal Migraine'), findsOneWidget);

      // Edit Condition
      await tester.tap(find.byTooltip('Edit Condition'));
      await _pumpTransition(tester);
      await tester.enterText(
        find.byKey(const Key('cond_name_field')),
        'Chronic Migraine',
      );
      await tester.ensureVisible(find.text('Save Condition'));
      await tester.tap(find.text('Save Condition'));
      await _pumpTransition(tester);
      expect(find.text('Chronic Migraine'), findsOneWidget);

      // Delete Condition
      await tester.tap(find.byTooltip('Delete Condition'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Delete'));
      await _pumpTransition(tester);
      expect(find.text('No Conditions Recorded'), findsOneWidget);

      await tester.pageBack();
      await _pumpTransition(tester);

      // 3. Allergies CRUD & Severe Highlight
      await tester.ensureVisible(find.text('Open Allergies'));
      await tester.tap(find.text('Open Allergies'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Add Allergy').first);
      await _pumpTransition(tester);
      await tester.enterText(
        find.byKey(const Key('allg_name_field')),
        'Shellfish',
      );
      await tester.enterText(
        find.byKey(const Key('allg_reaction_field')),
        'Anaphylaxis',
      );
      await tester.tap(find.byKey(const Key('allg_severity_dropdown')));
      await _pumpTransition(tester);
      await tester.tap(find.text('Severe').last);
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Save Allergy'));
      await tester.tap(find.text('Save Allergy'));
      await _pumpTransition(tester);
      expect(find.text('Shellfish'), findsOneWidget);
      expect(find.text('Severe'), findsOneWidget);

      await tester.pageBack();
      await _pumpTransition(tester);

      // 4. Medications CRUD + Filter
      await tester.ensureVisible(find.text('Open Medications'));
      await tester.tap(find.text('Open Medications'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Add Medication').first);
      await _pumpTransition(tester);
      await tester.enterText(
        find.byKey(const Key('med_name_field')),
        'Sumatriptan',
      );
      await tester.enterText(
        find.byKey(const Key('med_strength_field')),
        '50 mg',
      );
      await tester.enterText(
        find.byKey(const Key('med_dosage_field')),
        '1 tablet',
      );
      await tester.enterText(
        find.byKey(const Key('med_frequency_field')),
        'As needed',
      );
      await _pickDefaultDate(tester, const Key('med_start_date_picker'));
      await tester.ensureVisible(find.text('Save Medication'));
      await tester.tap(find.text('Save Medication'));
      await _pumpTransition(tester);
      expect(find.text('Sumatriptan • 50 mg'), findsOneWidget);

      await tester.tap(find.text('Discontinued'));
      await _pumpTransition(tester);
      expect(find.text('No Discontinued Medications'), findsOneWidget);

      await tester.tap(find.text('Active'));
      await _pumpTransition(tester);
      expect(find.text('Sumatriptan • 50 mg'), findsOneWidget);

      await tester.pageBack();
      await _pumpTransition(tester);

      // 5. Surgical History CRUD
      await tester.ensureVisible(find.text('Open Surgeries'));
      await tester.tap(find.text('Open Surgeries'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Add Surgery').first);
      await _pumpTransition(tester);
      await tester.enterText(
        find.byKey(const Key('surg_procedure_field')),
        'Wisdom Tooth Extraction',
      );
      await _pickDefaultDate(tester, const Key('surg_date_picker'));
      await tester.enterText(
        find.byKey(const Key('surg_facility_field')),
        'Dental Care Center',
      );
      await tester.ensureVisible(find.text('Save Surgery'));
      await tester.tap(find.text('Save Surgery'));
      await _pumpTransition(tester);
      expect(find.text('Wisdom Tooth Extraction'), findsOneWidget);

      await tester.pageBack();
      await _pumpTransition(tester);

      // 6. Prescriptions + Attachment + Detail Preview + Deletion Cleanup
      await tester.ensureVisible(find.text('Open Prescriptions'));
      await tester.tap(find.text('Open Prescriptions'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Add Prescription').first);
      await _pumpTransition(tester);
      await tester.enterText(
        find.byKey(const Key('rx_title_field')),
        'Neurology Rx',
      );
      await tester.enterText(
        find.byKey(const Key('rx_prescriber_field')),
        'Dr. Verma',
      );
      await _pickDefaultDate(tester, const Key('rx_date_picker'));
      await tester.ensureVisible(find.text('Select PDF / File'));
      await tester.tap(find.text('Select PDF / File'));
      await _pumpTransition(tester);
      expect(find.text('prescriptions_1.pdf'), findsOneWidget);

      await tester.ensureVisible(find.text('Save Prescription'));
      await tester.tap(find.text('Save Prescription'));
      await _pumpTransition(tester);
      expect(find.text('Neurology Rx'), findsOneWidget);

      // Open Detail view & verify PDF fallback preview
      await tester.tap(find.text('Neurology Rx'));
      await _pumpTransition(tester);
      expect(find.text('Prescription Detail'), findsOneWidget);
      expect(find.text('prescriptions_1.pdf'), findsOneWidget);

      // Delete from Detail view and verify document file deleted
      await tester.tap(find.byTooltip('Delete Prescription'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Delete'));
      await _pumpTransition(tester);
      expect(docService.deletedPaths.length, 1);
      expect(find.text('No Prescriptions Stored'), findsOneWidget);

      await tester.pageBack();
      await _pumpTransition(tester);

      // 7. Diagnostic Reports + Attachment + Detail + Deletion
      await tester.ensureVisible(find.text('Open Diagnostic Reports'));
      await tester.tap(find.text('Open Diagnostic Reports'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Add Report').first);
      await _pumpTransition(tester);
      await tester.enterText(
        find.byKey(const Key('rep_title_field')),
        'Brain MRI Scan',
      );
      await _pickDefaultDate(tester, const Key('rep_date_picker'));
      await tester.enterText(
        find.byKey(const Key('rep_facility_field')),
        'Apex Imaging',
      );
      await tester.ensureVisible(find.text('Select PDF / File'));
      await tester.tap(find.text('Select PDF / File'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Save Report'));
      await tester.tap(find.text('Save Report'));
      await _pumpTransition(tester);
      expect(find.text('Brain MRI Scan'), findsOneWidget);

      await tester.tap(find.text('Brain MRI Scan'));
      await _pumpTransition(tester);
      expect(find.text('Report Detail'), findsOneWidget);
      expect(find.text('diagnostic_reports_2.pdf'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete Report'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Delete'));
      await _pumpTransition(tester);
      expect(docService.deletedPaths.length, 2);
      expect(find.text('No Diagnostic Reports Stored'), findsOneWidget);
    },
    timeout: const Timeout(Duration(seconds: 40)),
  );
}
