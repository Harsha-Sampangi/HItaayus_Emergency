import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hitaayus/app/app.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/data/local/sample_seed_data.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/features/onboarding/presentation/splash_screen.dart';
import 'package:hitaayus/features/responder/presentation/qr_scanner_screen.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'medical_history_widget_test.dart';
import 'widget_test.dart';

Future<void> _pumpTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets(
    'End-to-end Emergency QR, permission restriction, responder verification, revocation, and admin audit flow',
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

      final emergencyRepo = InMemoryEmergencyRepository(seed: true);
      await emergencyRepo.saveTokenRecord(
        EmergencyTokenRecord(
          tokenId: 'HTY-EMG-2222-TEST',
          patientId: 'pat-002',
          isActive: true,
          createdAt: DateTime(2026, 2, 1),
        ),
      );
      await emergencyRepo.savePermission(
        EmergencyPermission(
          patientId: 'pat-002',
          isQrAccessEnabled: true,
          shareBloodGroup: true,
          shareAllergies: true,
          shareConditions: true,
          shareMedications: true,
          shareSurgeries: true,
          shareEmergencyContacts: true,
          updatedAt: DateTime(2026, 2, 1),
        ),
      );

      final medicalRepo = InMemoryMedicalHistoryRepository(seed: true);
      final responderRepo = InMemoryResponderRepository(seed: true);
      final auditRepo = InMemoryAuditLogRepository();
      final prefsRepo = InMemoryPreferencesRepository(onboarding: true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appBootstrapProvider.overrideWith((ref) async {}),
            patientRepositoryProvider.overrideWithValue(patientRepo),
            emergencyRepositoryProvider.overrideWithValue(emergencyRepo),
            medicalHistoryRepositoryProvider.overrideWithValue(medicalRepo),
            responderRepositoryProvider.overrideWithValue(responderRepo),
            auditLogRepositoryProvider.overrideWithValue(auditRepo),
            preferencesRepositoryProvider.overrideWithValue(prefsRepo),
            profilePhotoServiceProvider.overrideWithValue(
              FakeProfilePhotoService(),
            ),
            splashNavigationDelayProvider.overrideWithValue(Duration.zero),
            // Fake camera widget emitting controlled QR token payloads on button tap
            scannerCameraWidgetBuilderProvider.overrideWithValue((
              context,
              onDetected,
            ) {
              return Container(
                color: Colors.black12,
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ElevatedButton(
                      key: const Key('fake_scan_demo_btn'),
                      onPressed: () =>
                          onDetected(SampleSeedData.emergencyToken.tokenId),
                      child: const Text('Simulate Scan Aarav QR'),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      key: const Key('fake_scan_bad_btn'),
                      onPressed: () => onDetected('NOT-A-VALID-PAYLOAD'),
                      child: const Text('Simulate Bad QR'),
                    ),
                  ],
                ),
              );
            }),
          ],
          child: const HitaayusApp(),
        ),
      );

      // 1. Role Selection -> Patient -> Patient Dashboard -> Emergency Profile & QR
      await _pumpTransition(tester);
      await tester.tap(find.text('Patient'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Aarav Mehta'));
      await _pumpTransition(tester);

      await tester.ensureVisible(find.text('Open Medical ID'));
      await tester.tap(find.text('Open Medical ID'));
      await _pumpTransition(tester);

      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('HTY-4829-DEMO'), findsOneWidget);
      expect(find.text('HTY-EMG-8492-DEMO'), findsOneWidget);

      // 2. Configure Permissions: disable Allergies and Emergency Contacts
      await tester.ensureVisible(find.text('Permissions'));
      await tester.tap(find.text('Permissions'));
      await _pumpTransition(tester);

      await tester.ensureVisible(find.byKey(const Key('perm_allergies')));
      await tester.tap(find.byKey(const Key('perm_allergies')));
      await _pumpTransition(tester);

      await tester.ensureVisible(find.byKey(const Key('perm_contacts')));
      await tester.tap(find.byKey(const Key('perm_contacts')));
      await _pumpTransition(tester);

      await tester.pageBack();
      await _pumpTransition(tester);

      // Switch patient to Meera Nair -> verifies isolation & immediate refresh
      await tester.tap(find.text('Switch'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Meera Nair'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Open Medical ID'));
      await tester.tap(find.text('Open Medical ID'));
      await _pumpTransition(tester);
      expect(find.text('HTY-2222-TEST'), findsOneWidget);
      expect(find.text('HTY-EMG-2222-TEST'), findsOneWidget);

      // Return to Role Selection -> Responder -> Pending responder is blocked
      await tester.pageBack();
      await _pumpTransition(tester);
      await tester.tap(find.text('Switch Role'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Emergency Responder'));
      await tester.tap(find.text('Emergency Responder'));
      await _pumpTransition(tester);

      await tester.tap(find.text('Arjun Rao'));
      await _pumpTransition(tester);
      expect(find.text('Emergency Access Restricted'), findsOneWidget);
      expect(find.text('Scan Emergency QR / Token Lookup'), findsNothing);

      // Switch to Admin and Approve Arjun Rao
      await tester.ensureVisible(find.text('Open Admin Review'));
      await tester.tap(find.text('Open Admin Review'));
      await _pumpTransition(tester);
      expect(find.text('Administrator Dashboard'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('approve_resp-demo-002')),
      );
      await tester.tap(find.byKey(const Key('approve_resp-demo-002')));
      await _pumpTransition(tester);

      // Back to Responder Dashboard -> Arjun Rao is now Approved -> Scan Aarav QR
      await tester.tap(find.text('Switch Role'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Emergency Responder'));
      await tester.tap(find.text('Emergency Responder'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Arjun Rao'));
      await _pumpTransition(tester);

      expect(find.text('Scan Emergency QR / Token Lookup'), findsOneWidget);
      await tester.ensureVisible(find.text('Scan Emergency QR / Token Lookup'));
      await tester.tap(find.text('Scan Emergency QR / Token Lookup'));
      await _pumpTransition(tester);

      // Simulate fake camera QR scan for Aarav Mehta
      await tester.tap(find.byKey(const Key('fake_scan_demo_btn')));
      await _pumpTransition(tester);

      // Verify Access Result shows permitted blood group & conditions,
      // and DOES NOT leak restricted Allergies ('Penicillin') or Contacts ('Meera Mehta')!
      expect(find.text('Emergency Access Result'), findsOneWidget);
      expect(find.text('Access Granted'), findsOneWidget);
      expect(find.text('Aarav Mehta'), findsOneWidget);
      expect(find.text('O+'), findsOneWidget);
      expect(find.text('Penicillin'), findsNothing);
      expect(find.text('Meera Mehta'), findsNothing);
      expect(
        find.text('Allergies — Restricted by patient permissions'),
        findsOneWidget,
      );
      expect(
        find.text('Emergency Contacts — Restricted by patient permissions'),
        findsOneWidget,
      );

      // Done -> Scan again with manual bad/unknown token -> Access Denied
      await tester.tap(find.text('Done'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Scan Emergency QR / Token Lookup'));
      await tester.tap(find.text('Scan Emergency QR / Token Lookup'));
      await _pumpTransition(tester);

      await tester.enterText(
        find.byKey(const Key('manual_token_input')),
        'HTY-EMG-NOPE-0000-XXXX',
      );
      await tester.ensureVisible(find.byKey(const Key('manual_token_submit')));
      await tester.tap(find.byKey(const Key('manual_token_submit')));
      await _pumpTransition(tester);

      expect(find.text('Access Denied'), findsWidgets);
      expect(
        find.text('Emergency token does not match any registered record.'),
        findsOneWidget,
      );
      expect(find.text('Aarav Mehta'), findsNothing);

      // Patient revokes & regenerates QR, then verify Admin Audit Log records both
      await tester.tap(find.text('Done'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Switch Role'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Patient'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Aarav Mehta'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Open Medical ID'));
      await tester.tap(find.text('Open Medical ID'));
      await _pumpTransition(tester);

      await tester.ensureVisible(find.text('Revoke QR'));
      await tester.tap(find.text('Revoke QR'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Revoke Token'));
      await _pumpTransition(tester);
      expect(find.text('Current Emergency Token Revoked'), findsOneWidget);

      await tester.ensureVisible(find.text('Generate New QR Token'));
      await tester.tap(find.text('Generate New QR Token'));
      await _pumpTransition(tester);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('HTY-EMG-8492-DEMO'), findsNothing);

      // Verify Admin Dashboard audit log filters (Granted / Denied)
      await tester.pageBack();
      await _pumpTransition(tester);
      await tester.tap(find.text('Switch Role'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Administrator'));
      await tester.tap(find.text('Administrator'));
      await _pumpTransition(tester);

      await tester.ensureVisible(find.text('Denied').first);
      await tester.tap(find.text('Denied').first);
      await _pumpTransition(tester);
      expect(
        find.textContaining('Emergency token does not match'),
        findsOneWidget,
      );
    },
    timeout: const Timeout(Duration(seconds: 40)),
  );
}
