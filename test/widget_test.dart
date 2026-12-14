import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hitaayus/app/app.dart';
import 'package:hitaayus/shared/widgets/hitaayus_logo.dart';
import 'package:hitaayus/core/constants/user_role.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/core/services/profile_photo_service.dart';
import 'package:hitaayus/data/local/sample_seed_data.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/data/repositories/emergency_repository.dart';
import 'package:hitaayus/data/repositories/patient_repository.dart';
import 'package:hitaayus/data/repositories/preferences_repository.dart';
import 'package:hitaayus/data/repositories/responder_audit_repository.dart';
import 'package:hitaayus/features/onboarding/presentation/splash_screen.dart';

class InMemoryPatientRepository implements PatientRepository {
  InMemoryPatientRepository({bool seed = true}) {
    if (seed) {
      _store[SampleSeedData.patient.id] = SampleSeedData.patient;
    }
  }

  final Map<String, PatientProfile> _store = {};

  @override
  Future<void> deletePatient(String id) async => _store.remove(id);

  @override
  Future<List<PatientProfile>> getAllPatients() async {
    final list = _store.values.toList();
    list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return list;
  }

  @override
  Future<PatientProfile?> getPatientByHitaayusId(String hitaayusId) async {
    for (final p in _store.values) {
      if (p.hitaayusId == hitaayusId) return p;
    }
    return null;
  }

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

class InMemoryEmergencyRepository implements EmergencyRepository {
  InMemoryEmergencyRepository({bool seed = true}) {
    if (seed) {
      for (final c in SampleSeedData.emergencyContacts) {
        _contacts[c.id] = c;
      }
      _permissions[SampleSeedData.emergencyPermission.patientId] =
          SampleSeedData.emergencyPermission;
      _tokens[SampleSeedData.emergencyToken.tokenId] =
          SampleSeedData.emergencyToken;
    }
  }

  final Map<String, EmergencyContact> _contacts = {};
  final Map<String, EmergencyPermission> _permissions = {};
  final Map<String, EmergencyTokenRecord> _tokens = {};

  @override
  Future<void> deleteContact(String contactId) async =>
      _contacts.remove(contactId);

  @override
  Future<void> deleteContactsForPatient(String patientId) async {
    _contacts.removeWhere((_, c) => c.patientId == patientId);
  }

  @override
  Future<void> deletePermission(String patientId) async =>
      _permissions.remove(patientId);

  @override
  Future<List<EmergencyContact>> getContacts(String patientId) async {
    final list = _contacts.values
        .where((c) => c.patientId == patientId)
        .toList();
    list.sort(
      (a, b) => a.isPrimary == b.isPrimary ? 0 : (a.isPrimary ? -1 : 1),
    );
    return list;
  }

  @override
  Future<EmergencyPermission?> getPermission(String patientId) async =>
      _permissions[patientId];

  @override
  Future<void> saveContact(EmergencyContact contact) async {
    _contacts[contact.id] = contact;
  }

  @override
  Future<void> savePermission(EmergencyPermission permission) async {
    _permissions[permission.patientId] = permission;
  }

  @override
  Future<List<EmergencyTokenRecord>> getAllTokenRecords() async =>
      _tokens.values.toList();

  @override
  Future<EmergencyTokenRecord?> getTokenRecord(String tokenId) async =>
      _tokens[tokenId];

  @override
  Future<List<EmergencyTokenRecord>> getTokensForPatient(
    String patientId,
  ) async {
    final list = _tokens.values.where((t) => t.patientId == patientId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> revokeAllTokensForPatient(String patientId) async {
    final now = DateTime.now();
    for (final key in _tokens.keys.toList()) {
      final token = _tokens[key]!;
      if (token.patientId == patientId && token.isActive) {
        _tokens[key] = token.copyWith(isActive: false, revokedAt: now);
      }
    }
  }

  @override
  Future<void> revokeToken(String tokenId) async {
    final existing = _tokens[tokenId];
    if (existing != null && existing.isActive) {
      _tokens[tokenId] = existing.copyWith(
        isActive: false,
        revokedAt: DateTime.now(),
      );
    }
  }

  @override
  Future<void> saveTokenRecord(EmergencyTokenRecord tokenRecord) async {
    _tokens[tokenRecord.tokenId] = tokenRecord;
  }
}

class InMemoryPreferencesRepository implements PreferencesRepository {
  InMemoryPreferencesRepository({
    this.onboarding = false,
    this.activePatientId = SampleSeedData.samplePatientId,
    this.activeResponderId = SampleSeedData.sampleResponderId,
  });

  UserRole? _role;
  String? activePatientId;
  String? activeResponderId;
  bool onboarding;
  String _themeMode = 'system';

  @override
  String? getActivePatientId() => activePatientId;

  @override
  String? getActiveResponderId() => activeResponderId;

  @override
  UserRole? getSelectedRole() => _role;

  @override
  String getThemeModePreference() => _themeMode;

  @override
  bool isOnboardingCompleted() => onboarding;

  @override
  Future<void> setActivePatientId(String? patientId) async {
    activePatientId = patientId;
  }

  @override
  Future<void> setActiveResponderId(String? responderId) async {
    activeResponderId = responderId;
  }

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    onboarding = completed;
  }

  @override
  Future<void> setSelectedRole(UserRole? role) async {
    _role = role;
  }

  @override
  Future<void> setThemeModePreference(String mode) async {
    _themeMode = mode;
  }
}

class InMemoryResponderRepository implements ResponderRepository {
  InMemoryResponderRepository({bool seed = true}) {
    if (seed) {
      for (final r in SampleSeedData.responders) {
        _responders[r.id] = r;
      }
    }
  }

  final Map<String, ResponderProfile> _responders = {};

  @override
  Future<ResponderProfile?> getResponderById(String id) async =>
      _responders[id];

  @override
  Future<List<ResponderProfile>> getResponders() async {
    final list = _responders.values.toList();
    list.sort((a, b) => a.fullName.compareTo(b.fullName));
    return list;
  }

  @override
  Future<void> saveResponder(ResponderProfile responder) async {
    _responders[responder.id] = responder;
  }

  @override
  Future<void> updateVerificationStatus(
    String responderId,
    ResponderVerificationStatus status,
  ) async {
    final existing = _responders[responderId];
    if (existing != null) {
      _responders[responderId] = existing.copyWith(verificationStatus: status);
    }
  }
}

class InMemoryAuditLogRepository implements AuditLogRepository {
  final List<EmergencyAccessLog> _logs = List.of(SampleSeedData.auditLogs);

  @override
  Future<void> addAuditLog(EmergencyAccessLog log) async =>
      _logs.insert(0, log);

  @override
  Future<List<EmergencyAccessLog>> getAuditLogs() async => List.of(_logs);

  @override
  Future<List<EmergencyAccessLog>> getAuditLogsForPatient(
    String patientId,
  ) async => _logs.where((l) => l.patientId == patientId).toList();
}

class FakeProfilePhotoService implements ProfilePhotoService {
  @override
  bool avatarExists(String? filePath) => false;

  @override
  Future<void> deleteManagedAvatar(String? filePath) async {}

  @override
  Future<String?> pickAndSaveAvatar(String patientId) async => null;
}

void main() {
  testWidgets(
    'Splash -> Onboarding -> Role Selection -> Patient & Responder Auth -> Dashboards navigation',
    (WidgetTester tester) async {
      final prefsRepo = InMemoryPreferencesRepository(onboarding: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appBootstrapProvider.overrideWith((ref) async {}),
            patientRepositoryProvider.overrideWithValue(
              InMemoryPatientRepository(),
            ),
            emergencyRepositoryProvider.overrideWithValue(
              InMemoryEmergencyRepository(),
            ),
            responderRepositoryProvider.overrideWithValue(
              InMemoryResponderRepository(),
            ),
            preferencesRepositoryProvider.overrideWithValue(prefsRepo),
            auditLogRepositoryProvider.overrideWithValue(
              InMemoryAuditLogRepository(),
            ),
            profilePhotoServiceProvider.overrideWithValue(
              FakeProfilePhotoService(),
            ),
            splashNavigationDelayProvider.overrideWithValue(Duration.zero),
          ],
          child: const HitaayusApp(),
        ),
      );

      expect(find.byType(HitaayusFullLogo), findsOneWidget);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Welcome to Hitaayus'), findsOneWidget);
      await tester.ensureVisible(find.text('Get Started'));
      await tester.tap(find.text('Get Started'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));

      expect(prefsRepo.isOnboardingCompleted(), isTrue);
      expect(find.text('Choose Your Workspace Role'), findsOneWidget);

      // Patient role -> Patient Auth -> Patient Dashboard
      await tester.ensureVisible(find.text('Patient'));
      await tester.tap(find.text('Patient'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));

      await tester.tap(find.text('Aarav Mehta'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Health Summary'), findsOneWidget);
      expect(find.text('MEDICAL ID'), findsOneWidget);

      // Switch back to Role Selection and open Responder Auth -> Responder Dashboard
      await tester.tap(find.text('Switch Role').last);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 600));

      await tester.ensureVisible(find.text('Emergency Responder'));
      await tester.tap(find.text('Emergency Responder'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Responder Access'), findsOneWidget);

      await tester.tap(find.text('Dr. Kavya Nair'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Responder Dashboard'), findsOneWidget);

      // Switch back to Role Selection and open Admin Dashboard
      await tester.tap(find.text('Switch Role').last);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 600));

      await tester.ensureVisible(find.text('Administrator'));
      await tester.tap(find.text('Administrator'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Administrator Dashboard'), findsOneWidget);
      expect(find.text('Responder Registry'), findsOneWidget);
    },
    timeout: const Timeout(Duration(seconds: 25)),
  );
}
