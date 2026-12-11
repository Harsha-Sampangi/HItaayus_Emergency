import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hitaayus/app/app.dart';
import 'package:hitaayus/core/constants/user_role.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/data/local/sample_seed_data.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/data/repositories/patient_repository.dart';
import 'package:hitaayus/data/repositories/preferences_repository.dart';
import 'package:hitaayus/data/repositories/responder_audit_repository.dart';
import 'package:hitaayus/features/onboarding/presentation/splash_screen.dart';

class _InMemoryPatientRepository implements PatientRepository {
  final Map<String, PatientProfile> _store = {
    SampleSeedData.patient.id: SampleSeedData.patient,
  };

  @override
  Future<void> deletePatient(String id) async => _store.remove(id);

  @override
  Future<List<PatientProfile>> getAllPatients() async => _store.values.toList();

  @override
  Future<PatientProfile?> getPatientByEmergencyToken(String tokenId) async {
    for (final p in _store.values) {
      if (p.emergencyTokenId == tokenId) return p;
    }
    return null;
  }

  @override
  Future<PatientProfile?> getPatientById(String id) async => _store[id];

  @override
  Future<void> savePatient(PatientProfile patient) async {
    _store[patient.id] = patient;
  }
}

class _InMemoryPreferencesRepository implements PreferencesRepository {
  UserRole? _role;
  String? _patientId = SampleSeedData.samplePatientId;
  bool _onboarding = false;

  @override
  String? getActivePatientId() => _patientId;

  @override
  UserRole? getSelectedRole() => _role;

  @override
  bool isOnboardingCompleted() => _onboarding;

  @override
  Future<void> setActivePatientId(String? patientId) async {
    _patientId = patientId;
  }

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    _onboarding = completed;
  }

  @override
  Future<void> setSelectedRole(UserRole? role) async {
    _role = role;
  }
}

class _InMemoryAuditLogRepository implements AuditLogRepository {
  final List<EmergencyAccessLog> _logs = List.of(SampleSeedData.auditLogs);

  @override
  Future<void> addAuditLog(EmergencyAccessLog log) async => _logs.add(log);

  @override
  Future<List<EmergencyAccessLog>> getAuditLogs() async => List.of(_logs);
}

void main() {
  testWidgets(
    'Splash transitions to Role Selection and placeholder dashboards',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appBootstrapProvider.overrideWith((ref) async {}),
            patientRepositoryProvider.overrideWithValue(
              _InMemoryPatientRepository(),
            ),
            preferencesRepositoryProvider.overrideWithValue(
              _InMemoryPreferencesRepository(),
            ),
            auditLogRepositoryProvider.overrideWithValue(
              _InMemoryAuditLogRepository(),
            ),
            splashNavigationDelayProvider.overrideWithValue(Duration.zero),
          ],
          child: const HitaayusApp(),
        ),
      );

      // Initial splash frame
      expect(find.text('Hitaayus'), findsOneWidget);

      // Allow bootstrap future, post-frame callback, and timer to navigate
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();

      // Role Selection screen should now be visible
      expect(find.text('Choose Your Workspace Role'), findsOneWidget);
      expect(find.text('Patient'), findsOneWidget);
      expect(find.text('Emergency Responder'), findsOneWidget);
      expect(find.text('Administrator'), findsOneWidget);

      // Navigate to Patient Dashboard
      await tester.ensureVisible(find.text('Patient'));
      await tester.tap(find.text('Patient'));
      await tester.pumpAndSettle();
      expect(find.text('Patient Dashboard'), findsOneWidget);
      expect(find.text('Aarav Mehta'), findsOneWidget);

      // Switch back to Role Selection and open Responder Dashboard
      await tester.tap(find.text('Switch Role'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Emergency Responder'));
      await tester.tap(find.text('Emergency Responder'));
      await tester.pumpAndSettle();
      expect(find.text('Responder Dashboard'), findsOneWidget);
      expect(find.text('Scan Emergency QR'), findsOneWidget);

      // Switch back to Role Selection and open Admin Dashboard
      await tester.tap(find.text('Switch Role'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Administrator'));
      await tester.tap(find.text('Administrator'));
      await tester.pumpAndSettle();
      expect(find.text('Administrator Dashboard'), findsOneWidget);
      expect(find.text('1 Recorded Event'), findsOneWidget);
    },
    timeout: const Timeout(Duration(seconds: 20)),
  );
}
