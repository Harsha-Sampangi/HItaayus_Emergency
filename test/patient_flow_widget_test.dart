import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hitaayus/app/app.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/features/onboarding/presentation/splash_screen.dart';

import 'medical_history_widget_test.dart';
import 'widget_test.dart';

Future<void> _pumpTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _registerPatientViaUi(
  WidgetTester tester, {
  required String fullName,
  required String phone,
  required String address,
  required String emergencyName,
  required String emergencyPhone,
}) async {
  await tester.enterText(find.byKey(const Key('reg_full_name')), fullName);
  await tester.tap(find.byKey(const Key('reg_dob_picker')));
  await _pumpTransition(tester);
  // Confirm default initial date in Material DatePicker
  await tester.tap(find.text('OK'));
  await _pumpTransition(tester);

  await tester.ensureVisible(find.text('Next'));
  await tester.tap(find.text('Next'));
  await _pumpTransition(tester);

  await tester.enterText(find.byKey(const Key('reg_phone')), phone);
  await tester.enterText(find.byKey(const Key('reg_address')), address);
  await tester.ensureVisible(find.text('Next'));
  await tester.tap(find.text('Next'));
  await _pumpTransition(tester);

  await tester.enterText(find.byKey(const Key('reg_ec_name')), emergencyName);
  await tester.enterText(find.byKey(const Key('reg_ec_phone')), emergencyPhone);
  await tester.ensureVisible(find.text('Save & Register'));
  await tester.tap(find.text('Save & Register'));
  await _pumpTransition(tester);

  expect(find.text('Patient Registered'), findsOneWidget);
  await tester.tap(find.text('Go to Patient Dashboard'));
  await _pumpTransition(tester);
}

void main() {
  testWidgets(
    'Registration validation, multi-profile creation, switching, editing, contact CRUD, and deletion',
    (WidgetTester tester) async {
      final patientRepo = InMemoryPatientRepository(seed: true);
      final emergencyRepo = InMemoryEmergencyRepository(seed: true);
      final prefsRepo = InMemoryPreferencesRepository(onboarding: true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appBootstrapProvider.overrideWith((ref) async {}),
            patientRepositoryProvider.overrideWithValue(patientRepo),
            emergencyRepositoryProvider.overrideWithValue(emergencyRepo),
            medicalHistoryRepositoryProvider.overrideWithValue(
              InMemoryMedicalHistoryRepository(),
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

      // Splash -> Role Selection -> Patient Auth
      await _pumpTransition(tester);
      expect(find.text('Choose Your Workspace Role'), findsOneWidget);

      await tester.tap(find.text('Patient'));
      await _pumpTransition(tester);
      expect(find.text('Patient Access'), findsOneWidget);

      // Open Registration
      await tester.tap(find.text('Register'));
      await _pumpTransition(tester);
      expect(find.text('Register New Patient'), findsOneWidget);

      // Verify required-field validation on Step 1
      await tester.ensureVisible(find.text('Next'));
      await tester.tap(find.text('Next'));
      await tester.pump();
      expect(find.text('Full name is required.'), findsOneWidget);
      expect(find.text('Date of birth is required.'), findsOneWidget);

      // Register second profile (first is seeded Aarav Mehta)
      await _registerPatientViaUi(
        tester,
        fullName: 'Priya Kulkarni',
        phone: '+91 98765 43210',
        address: '22 Residency Road, Pune',
        emergencyName: 'Rohan Kulkarni',
        emergencyPhone: '+91 98765 00001',
      );

      expect(find.text('Health Summary'), findsOneWidget);
      expect(find.text('Priya Kulkarni'), findsWidgets);
      expect(find.text('2 Local Profiles'), findsOneWidget);

      // Open Profile tab and verify fields + Emergency Contact
      await tester.tap(find.text('Profile').last);
      await _pumpTransition(tester);
      expect(find.text('Priya Kulkarni'), findsWidgets);
      expect(find.text('Rohan Kulkarni'), findsOneWidget);

      // Edit profile without creating duplicate
      await tester.ensureVisible(find.text('Edit Profile'));
      await tester.tap(find.text('Edit Profile'));
      await _pumpTransition(tester);
      await tester.enterText(
        find.byKey(const Key('edit_full_name')),
        'Priya K. Deshmukh',
      );
      await tester.ensureVisible(find.text('Save Changes'));
      await tester.tap(find.text('Save Changes'));
      await _pumpTransition(tester);

      expect(find.text('Priya K. Deshmukh'), findsOneWidget);
      expect((await patientRepo.getAllPatients()).length, 2);

      // Add a second Emergency Contact
      await tester.ensureVisible(find.text('Add'));
      await tester.tap(find.text('Add'));
      await _pumpTransition(tester);
      await tester.enterText(
        find.byKey(const Key('ec_dialog_name')),
        'Anita Deshmukh',
      );
      await tester.enterText(
        find.byKey(const Key('ec_dialog_phone')),
        '+91 98765 00009',
      );
      await tester.tap(find.text('Add Contact'));
      await _pumpTransition(tester);

      expect(find.text('Anita Deshmukh'), findsOneWidget);

      // Delete the second contact
      await tester.ensureVisible(find.byTooltip('Delete Contact').last);
      await tester.tap(find.byTooltip('Delete Contact').last);
      await _pumpTransition(tester);
      expect(find.text('Anita Deshmukh'), findsNothing);

      // Switch profiles back to Aarav Mehta
      await tester.tap(find.text('Switch'));
      await _pumpTransition(tester);
      expect(find.text('Aarav Mehta'), findsOneWidget);
      expect(find.text('Priya K. Deshmukh'), findsOneWidget);

      await tester.tap(find.text('Aarav Mehta'));
      await _pumpTransition(tester);
      expect(find.text('Health Summary'), findsOneWidget);
      expect(find.text('Aarav Mehta'), findsWidgets);

      // Open Profile tab and delete Aarav Mehta -> switches to remaining Priya K. Deshmukh
      await tester.tap(find.text('Profile').last);
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Delete Profile'));
      await tester.tap(find.text('Delete Profile'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Delete Profile').last);
      await _pumpTransition(tester);

      expect((await patientRepo.getAllPatients()).length, 1);
      expect(find.text('Priya K. Deshmukh'), findsWidgets);

      // Open Profile tab and delete last remaining profile -> redirects to Register New Patient
      await tester.tap(find.text('Profile').last);
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Delete Profile'));
      await tester.tap(find.text('Delete Profile'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Delete Profile').last);
      await _pumpTransition(tester);

      expect((await patientRepo.getAllPatients()), isEmpty);
      expect(find.text('Register New Patient'), findsOneWidget);
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );
}
