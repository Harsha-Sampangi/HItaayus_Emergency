import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:hitaayus/core/constants/app_constants.dart';
import 'package:hitaayus/data/local/hive_boxes.dart';
import 'package:hitaayus/data/local/sample_seed_data.dart';

/// Coordinates Hive CE initialization, box lifecycle, and first-launch seeding.
class HiveDatabaseService {
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  /// Initializes Hive CE and opens all application boxes.
  ///
  /// Provide [customPath] in unit tests to isolate local storage without
  /// touching platform path plugins.
  Future<void> initialize({String? customPath}) async {
    if (_isInitialized) return;

    if (customPath != null) {
      Hive.init(customPath);
    } else {
      await Hive.initFlutter(AppConstants.hiveSubDirectory);
    }

    await Hive.openBox<dynamic>(HiveBoxes.appPreferences);
    for (final boxName in HiveBoxes.recordBoxNames) {
      await Hive.openBox<Map<dynamic, dynamic>>(boxName);
    }

    await _seedIfNeeded();
    _isInitialized = true;
  }

  Box<dynamic> get preferencesBox =>
      Hive.box<dynamic>(HiveBoxes.appPreferences);

  Box<Map<dynamic, dynamic>> recordBox(String name) =>
      Hive.box<Map<dynamic, dynamic>>(name);

  Future<void> _seedIfNeeded() async {
    final prefs = preferencesBox;
    final alreadySeeded =
        prefs.get(PreferenceKeys.hasSeededDemoData) as bool? ?? false;
    if (alreadySeeded) return;

    await recordBox(HiveBoxes.patients)
        .put(SampleSeedData.patient.id, SampleSeedData.patient.toMap());

    for (final item in SampleSeedData.conditions) {
      await recordBox(HiveBoxes.medicalConditions).put(item.id, item.toMap());
    }
    for (final item in SampleSeedData.allergies) {
      await recordBox(HiveBoxes.allergies).put(item.id, item.toMap());
    }
    for (final item in SampleSeedData.medications) {
      await recordBox(HiveBoxes.medications).put(item.id, item.toMap());
    }
    for (final item in SampleSeedData.surgeries) {
      await recordBox(HiveBoxes.surgeries).put(item.id, item.toMap());
    }
    for (final item in SampleSeedData.prescriptions) {
      await recordBox(HiveBoxes.prescriptions).put(item.id, item.toMap());
    }
    for (final item in SampleSeedData.diagnosticReports) {
      await recordBox(HiveBoxes.diagnosticReports).put(item.id, item.toMap());
    }
    for (final item in SampleSeedData.emergencyContacts) {
      await recordBox(HiveBoxes.emergencyContacts).put(item.id, item.toMap());
    }

    await recordBox(HiveBoxes.emergencyPermissions).put(
      SampleSeedData.emergencyPermission.patientId,
      SampleSeedData.emergencyPermission.toMap(),
    );

    await recordBox(HiveBoxes.responders)
        .put(SampleSeedData.responder.id, SampleSeedData.responder.toMap());

    for (final log in SampleSeedData.auditLogs) {
      await recordBox(HiveBoxes.auditLogs).put(log.id, log.toMap());
    }

    await prefs.put(
      PreferenceKeys.activePatientId,
      SampleSeedData.samplePatientId,
    );
    await prefs.put(PreferenceKeys.hasSeededDemoData, true);
  }

  Future<void> close() async {
    if (!_isInitialized) return;
    await Hive.close();
    _isInitialized = false;
  }
}
