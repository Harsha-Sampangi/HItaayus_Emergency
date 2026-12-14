import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hitaayus/app/app.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/data/local/sample_seed_data.dart';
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
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hitaayus_m5_audit_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets(
    'Cross-module integration: Onboarding -> Patient Reg -> Medical History -> Permissions -> QR -> Responder -> Admin -> Cleanup',
    (WidgetTester tester) async {
      final patientRepo = InMemoryPatientRepository(seed: true);
      final emergencyRepo = InMemoryEmergencyRepository(seed: true);
      final medicalRepo = InMemoryMedicalHistoryRepository(seed: true);
      final responderRepo = InMemoryResponderRepository(seed: true);
      final auditRepo = InMemoryAuditLogRepository();
      final prefsRepo = InMemoryPreferencesRepository(onboarding: false);
      final docService = FakeDocumentStorageService(tempDir);

      String? activeScanTarget;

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
            documentStorageServiceProvider.overrideWithValue(docService),
            splashNavigationDelayProvider.overrideWithValue(Duration.zero),
            scannerCameraWidgetBuilderProvider.overrideWithValue((
              context,
              onDetected,
            ) {
              return Container(
                color: Colors.black12,
                alignment: Alignment.center,
                child: ElevatedButton(
                  key: const Key('audit_fake_scan_btn'),
                  onPressed: () {
                    final target = activeScanTarget;
                    if (target != null) {
                      onDetected(target);
                      // Second rapid frame of identical QR must be suppressed
                      onDetected(target);
                    }
                  },
                  child: const Text('Simulate Scan'),
                ),
              );
            }),
          ],
          child: const HitaayusApp(),
        ),
      );

      // 1. Onboarding -> Role Selection -> Patient Auth -> Register Kavita Joshi
      await _pumpTransition(tester);
      expect(find.text('Welcome to Hitaayus'), findsOneWidget);
      await tester.ensureVisible(find.text('Get Started'));
      await tester.tap(find.text('Get Started'));
      await _pumpTransition(tester);

      await tester.tap(find.text('Patient'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Register'));
      await _pumpTransition(tester);

      await tester.enterText(
        find.byKey(const Key('reg_full_name')),
        'Kavita Joshi',
      );
      await tester.tap(find.byKey(const Key('reg_dob_picker')));
      await _pumpTransition(tester);
      await tester.tap(find.text('OK'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Next'));
      await tester.tap(find.text('Next'));
      await _pumpTransition(tester);

      await tester.enterText(
        find.byKey(const Key('reg_phone')),
        '+91 98111 22334',
      );
      await tester.enterText(
        find.byKey(const Key('reg_address')),
        '10 MG Road, Bengaluru',
      );
      await tester.ensureVisible(find.text('Next'));
      await tester.tap(find.text('Next'));
      await _pumpTransition(tester);

      await tester.enterText(
        find.byKey(const Key('reg_ec_name')),
        'Suresh Joshi',
      );
      await tester.enterText(
        find.byKey(const Key('reg_ec_phone')),
        '+91 98111 99887',
      );
      await tester.ensureVisible(find.text('Save & Register'));
      await tester.tap(find.text('Save & Register'));
      await _pumpTransition(tester);

      await tester.tap(find.text('Go to Patient Dashboard'));
      await _pumpTransition(tester);
      expect(find.text('Kavita Joshi'), findsWidgets);

      final kavita = (await patientRepo.getAllPatients()).firstWhere(
        (p) => p.fullName == 'Kavita Joshi',
      );
      activeScanTarget = kavita.emergencyTokenId;

      // 2. Add Severe Allergy and Active Medication to Kavita Joshi
      await tester.tap(find.text('Medical History').last);
      await _pumpTransition(tester);

      await tester.ensureVisible(find.text('Open Allergies'));
      await tester.tap(find.text('Open Allergies'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Add Allergy').first);
      await _pumpTransition(tester);
      await tester.enterText(
        find.byKey(const Key('allg_name_field')),
        'Sulfa Drugs',
      );
      await tester.enterText(
        find.byKey(const Key('allg_reaction_field')),
        'Severe Rash',
      );
      await tester.tap(find.byKey(const Key('allg_severity_dropdown')));
      await _pumpTransition(tester);
      await tester.tap(find.text('Severe').last);
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Save Allergy'));
      await tester.tap(find.text('Save Allergy'));
      await _pumpTransition(tester);
      await tester.pageBack();
      await _pumpTransition(tester);

      await tester.ensureVisible(find.text('Open Medications'));
      await tester.tap(find.text('Open Medications'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Add Medication').first);
      await _pumpTransition(tester);
      await tester.enterText(
        find.byKey(const Key('med_name_field')),
        'Levothyroxine',
      );
      await tester.enterText(
        find.byKey(const Key('med_strength_field')),
        '50 mcg',
      );
      await tester.enterText(
        find.byKey(const Key('med_dosage_field')),
        '1 tablet',
      );
      await tester.enterText(
        find.byKey(const Key('med_frequency_field')),
        'Daily morning',
      );
      final medStartInk = find.descendant(
        of: find.byKey(const Key('med_start_date_picker')),
        matching: find.byType(InkWell),
      );
      await tester.ensureVisible(medStartInk);
      await tester.tap(medStartInk);
      await _pumpTransition(tester);
      await tester.tap(find.text('OK'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Save Medication'));
      await tester.tap(find.text('Save Medication'));
      await _pumpTransition(tester);
      await tester.pageBack();
      await _pumpTransition(tester);

      // Back to Patient Dashboard -> Home -> Emergency Profile & QR -> disable Medications
      await tester.tap(find.text('Home').last);
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('View Emergency QR'));
      await tester.tap(find.text('View Emergency QR'));
      await _pumpTransition(tester);
      expect(find.byType(QrImageView), findsOneWidget);

      await tester.ensureVisible(find.text('Permissions'));
      await tester.tap(find.text('Permissions'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.byKey(const Key('perm_medications')));
      await tester.tap(find.byKey(const Key('perm_medications')));
      await _pumpTransition(tester);

      // 3. Switch Role -> Responder -> Approved Dr. Kavya Nair scans Kavita's QR
      await tester.pageBack();
      await _pumpTransition(tester);
      await tester.pageBack();
      await _pumpTransition(tester);
      await tester.tap(find.text('Switch Role'));
      await _pumpTransition(tester);

      await tester.ensureVisible(find.text('Emergency Responder'));
      await tester.tap(find.text('Emergency Responder'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Dr. Kavya Nair'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Scan Emergency QR / Token Lookup'));
      await tester.tap(find.text('Scan Emergency QR / Token Lookup'));
      await _pumpTransition(tester);

      final logCountBeforeScan = (await auditRepo.getAuditLogs()).length;
      await tester.tap(find.byKey(const Key('audit_fake_scan_btn')));
      await _pumpTransition(tester);

      // Verify duplicate rapid frame created only ONE audit log
      expect((await auditRepo.getAuditLogs()).length, logCountBeforeScan + 1);
      expect(find.text('Kavita Joshi'), findsOneWidget);
      expect(find.textContaining('Sulfa Drugs'), findsOneWidget);
      expect(find.textContaining('Suresh Joshi'), findsOneWidget);
      expect(find.textContaining('Levothyroxine'), findsNothing);
      expect(
        find.text('Current Medications — Restricted by patient permissions'),
        findsOneWidget,
      );

      // 4. Switch to Pending Responder Arjun Rao -> must NOT see stale Kavita snapshot
      await tester.tap(find.text('Done'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Accounts'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Arjun Rao'));
      await _pumpTransition(tester);
      expect(find.text('Emergency Access Restricted'), findsOneWidget);
      expect(find.text('View Latest Access Result'), findsNothing);

      // 5. Open Admin Review -> verify role sync & audit log -> approve Arjun Rao
      await tester.ensureVisible(find.text('Open Admin Review'));
      await tester.tap(find.text('Open Admin Review'));
      await _pumpTransition(tester);
      expect(find.text('Administrator Dashboard'), findsOneWidget);
      expect(
        find.textContaining('Kavita Joshi (${kavita.hitaayusId})'),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.byKey(const Key('approve_resp-demo-002')),
      );
      await tester.tap(find.byKey(const Key('approve_resp-demo-002')));
      await _pumpTransition(tester);

      // 6. Switch Role -> Patient -> delete Kavita Joshi -> verify cleanup & fallback to Aarav Mehta
      await tester.tap(find.text('Switch Role'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Patient'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Kavita Joshi'));
      await tester.tap(find.text('Kavita Joshi'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Profile').last);
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Delete Profile'));
      await tester.tap(find.text('Delete Profile'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Delete Profile').last);
      await _pumpTransition(tester);

      // Falls back to remaining Aarav Mehta, Kavita's data & token revoked, audit preserved
      expect(find.text('Aarav Mehta'), findsWidgets);
      expect(await medicalRepo.getAllergiesForPatient(kavita.id), isEmpty);
      expect(
        (await emergencyRepo.getTokenRecord(kavita.emergencyTokenId))?.isActive,
        isFalse,
      );
      expect(await auditRepo.getAuditLogsForPatient(kavita.id), isNotEmpty);
      expect(
        (await medicalRepo.getAllergiesForPatient(
          SampleSeedData.samplePatientId,
        )),
        isNotEmpty,
      );
    },
    timeout: const Timeout(Duration(seconds: 45)),
  );
}
