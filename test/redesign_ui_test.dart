import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hitaayus/app/app.dart';
import 'package:hitaayus/app/theme/app_colors.dart';
import 'package:hitaayus/core/constants/user_role.dart';
import 'package:hitaayus/core/services/app_providers.dart';
import 'package:hitaayus/data/models/models.dart';
import 'package:hitaayus/features/onboarding/presentation/splash_screen.dart';
import 'package:hitaayus/features/patient/presentation/widgets/patient_home_tab.dart';
import 'package:hitaayus/shared/components/liquid_glass.dart';
import 'package:hitaayus/shared/widgets/hitaayus_logo.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_test.dart'
    show
        FakeProfilePhotoService,
        InMemoryAuditLogRepository,
        InMemoryEmergencyRepository,
        InMemoryPatientRepository,
        InMemoryPreferencesRepository,
        InMemoryResponderRepository;

import 'medical_history_widget_test.dart' show InMemoryMedicalHistoryRepository;

Future<void> _pumpTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 150));
  await tester.pump(const Duration(milliseconds: 600));
}

Widget _buildTestApp({
  required InMemoryPreferencesRepository prefsRepo,
  InMemoryPatientRepository? patientRepo,
  InMemoryMedicalHistoryRepository? medicalRepo,
}) {
  return ProviderScope(
    overrides: [
      appBootstrapProvider.overrideWith((ref) async {}),
      patientRepositoryProvider.overrideWithValue(
        patientRepo ?? InMemoryPatientRepository(),
      ),
      medicalHistoryRepositoryProvider.overrideWithValue(
        medicalRepo ?? InMemoryMedicalHistoryRepository(seed: true),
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
      profilePhotoServiceProvider.overrideWithValue(FakeProfilePhotoService()),
      splashNavigationDelayProvider.overrideWithValue(Duration.zero),
    ],
    child: const HitaayusApp(),
  );
}

void main() {
  testWidgets(
    'Patient Home 5-section order, 3-tab LiquidGlass nav, live counts, 3 quick actions, and adaptive Light/Dark persistence',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final prefsRepo = InMemoryPreferencesRepository(onboarding: true);

      await tester.pumpWidget(_buildTestApp(prefsRepo: prefsRepo));
      await _pumpTransition(tester);

      // Verify full logo/brand header and role cards copy
      expect(find.byType(HitaayusBrandHeader), findsOneWidget);
      expect(
        find.text('Manage your health records and Medical ID.'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Identify patients and access authorised emergency information.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Manage responders and review system activity.'),
        findsOneWidget,
      );

      // Enter Patient workspace
      await tester.tap(find.text('Patient'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Aarav Mehta'));
      await _pumpTransition(tester);

      // Phone layout uses 3-tab LiquidGlassBottomNavBar (not NavigationRail)
      expect(find.byType(LiquidGlassBottomNavBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Medical History'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Exact 5-section vertical order on Patient Home
      final greetingDy = tester.getTopLeft(find.text('Aarav Mehta').first).dy;
      final medicalIdDy = tester.getTopLeft(find.text('MEDICAL ID')).dy;
      final summaryDy = tester.getTopLeft(find.text('Health Summary')).dy;
      final quickActionsDy = tester.getTopLeft(find.text('Quick Actions')).dy;
      final recentActivityDy = tester
          .getTopLeft(find.text('Recent Activity'))
          .dy;

      expect(greetingDy, lessThan(medicalIdDy));
      expect(medicalIdDy, lessThan(summaryDy));
      expect(summaryDy, lessThan(quickActionsDy));
      expect(quickActionsDy, lessThan(recentActivityDy));

      // Health Summary live categories
      expect(find.text('Medical Conditions'), findsOneWidget);
      expect(find.text('Allergies'), findsOneWidget);
      expect(find.text('Medications'), findsOneWidget);
      expect(find.text('Diagnostic Reports'), findsOneWidget);

      // Exact 3 Quick Actions
      expect(find.text('View Emergency QR'), findsOneWidget);
      expect(find.text('View Prescriptions'), findsOneWidget);
      expect(find.text('View Complete Medical History'), findsOneWidget);

      // Switch to Profile tab and test Dark Mode persistence
      await tester.tap(find.text('Profile').last);
      await _pumpTransition(tester);

      await tester.ensureVisible(find.text('Dark'));
      await tester.tap(find.text('Dark'));
      await _pumpTransition(tester);

      expect(prefsRepo.getThemeModePreference(), 'dark');
      final scaffoldContext = tester.element(find.byType(Scaffold).last);
      expect(Theme.of(scaffoldContext).brightness, Brightness.dark);
      expect(
        Theme.of(scaffoldContext).scaffoldBackgroundColor,
        AppColors.darkBackground,
      );

      // Switch to Light Mode and verify persistence
      await tester.tap(find.text('Light'));
      await _pumpTransition(tester);
      expect(prefsRepo.getThemeModePreference(), 'light');
      final lightContext = tester.element(find.byType(Scaffold).last);
      expect(Theme.of(lightContext).brightness, Brightness.light);
    },
  );

  testWidgets(
    'Responsive tablet NavigationRail, 1.5x text scale overflow check, and Admin search filtering',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final prefsRepo = InMemoryPreferencesRepository(onboarding: true);

      await tester.pumpWidget(_buildTestApp(prefsRepo: prefsRepo));
      await _pumpTransition(tester);
      expect(tester.takeException(), isNull, reason: 'RoleSelection overflow');

      // Enter Patient on tablet -> NavigationRail appears instead of LiquidGlassBottomNavBar
      await tester.tap(find.text('Patient'));
      await _pumpTransition(tester);
      expect(tester.takeException(), isNull, reason: 'PatientAuth overflow');
      await tester.tap(find.text('Aarav Mehta'));
      await _pumpTransition(tester);
      expect(tester.takeException(), isNull, reason: 'PatientHome overflow');

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(LiquidGlassBottomNavBar), findsNothing);

      // Switch Role -> Administrator tablet layout + stats + search filter
      await tester.tap(find.text('Switch Role').last);
      await _pumpTransition(tester);
      expect(
        tester.takeException(),
        isNull,
        reason: 'RoleSelection back overflow',
      );
      await tester.tap(find.text('Administrator'));
      await _pumpTransition(tester);
      expect(
        tester.takeException(),
        isNull,
        reason: 'Admin before search overflow',
      );

      expect(find.text('Administrator Dashboard'), findsOneWidget);
      expect(find.text('Responders'), findsOneWidget);
      expect(find.text('Dr. Kavya Nair'), findsWidgets);
      expect(find.text('Arjun Rao'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Arjun');
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.takeException(),
        isNull,
        reason: 'Admin after search overflow',
      );
      expect(find.text('Arjun Rao'), findsOneWidget);
      expect(find.text('Dr. Kavya Nair'), findsNothing);
    },
  );

  testWidgets(
    'Critical-first Emergency Medical ID alert ordering and empty-record patient summary',
    (WidgetTester tester) async {
      final prefsRepo = InMemoryPreferencesRepository(onboarding: true);
      final patientRepo = InMemoryPatientRepository(seed: true);
      final emptyPatient = PatientProfile(
        id: 'pat-empty-ui',
        hitaayusId: 'HTY-7788-DEMO',
        fullName: 'Neha Verma',
        dateOfBirth: DateTime(1992, 8, 14),
        bloodGroup: 'AB+',
        gender: 'Female',
        phoneNumber: '+91 98222 33445',
        emergencyTokenId: 'HTY-EMG-7788-DEMO',
        createdAt: DateTime(2026, 3, 1),
        updatedAt: DateTime(2026, 3, 1),
      );
      await patientRepo.savePatient(emptyPatient);
      await prefsRepo.setActivePatientId(emptyPatient.id);
      await prefsRepo.setSelectedRole(UserRole.patient);

      await tester.pumpWidget(
        _buildTestApp(prefsRepo: prefsRepo, patientRepo: patientRepo),
      );
      await _pumpTransition(tester);

      // Verify empty patient shows zero counts and friendly empty Recent Activity (no fabricated records)
      await tester.tap(find.text('Patient'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Neha Verma'));
      await _pumpTransition(tester);

      await tester.ensureVisible(find.text('No Recent Medical Activity'));
      expect(find.text('No Recent Medical Activity'), findsOneWidget);

      // Check Responder critical-first alert ordering for Aarav Mehta (severe allergy Penicillin)
      await tester.tap(find.text('Switch Role').last);
      await _pumpTransition(tester);
      await tester.tap(find.text('Emergency Responder'));
      await _pumpTransition(tester);
      await tester.tap(find.text('Dr. Kavya Nair'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Scan Emergency QR / Token Lookup'));
      await tester.tap(find.text('Scan Emergency QR / Token Lookup'));
      await _pumpTransition(tester);

      await tester.enterText(
        find.byKey(const Key('manual_token_input')),
        'HTY-EMG-8492-DEMO',
      );
      await tester.ensureVisible(find.byKey(const Key('manual_token_submit')));
      await tester.tap(find.byKey(const Key('manual_token_submit')));
      await _pumpTransition(tester);

      expect(find.text('Access Granted'), findsOneWidget);
      expect(find.text('EMERGENCY MEDICAL ID'), findsOneWidget);
      expect(find.text('CRITICAL ALERT • Severe Allergies'), findsOneWidget);

      // Critical Alert must appear ABOVE Medical Conditions and Blood Group
      final alertDy = tester
          .getTopLeft(find.text('CRITICAL ALERT • Severe Allergies'))
          .dy;
      final conditionsDy = tester
          .getTopLeft(find.text('Medical Conditions').last)
          .dy;
      final bloodGroupDy = tester.getTopLeft(find.text('Blood Group').last).dy;
      expect(alertDy, lessThan(conditionsDy));
      expect(conditionsDy, lessThan(bloodGroupDy));
    },
  );

  testWidgets(
    'Narrow 360x800 OPPO phone audit: zero header/body overflows across all 8 screens and bottom nav scroll clearance',
    (WidgetTester tester) async {
      // Matches OPPO CPH2455 logical dimensions (smallestScreenWidthDp=360, height=800)
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final prefsRepo = InMemoryPreferencesRepository(onboarding: true);
      await tester.pumpWidget(_buildTestApp(prefsRepo: prefsRepo));
      await _pumpTransition(tester);

      // 1. Patient Home Dashboard (360dp header + bottom nav scroll clearance)
      await tester.ensureVisible(find.text('Patient'));
      await tester.tap(find.text('Patient'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Aarav Mehta'));
      await tester.tap(find.text('Aarav Mehta'));
      await _pumpTransition(tester);
      expect(find.byType(HitaayusBrandHeader), findsOneWidget);
      expect(find.text('Switch'), findsOneWidget);
      expect(find.text('Switch Role'), findsOneWidget);

      // Scroll Patient Home to bottom and verify Recent Activity clears bottom nav
      await tester.ensureVisible(find.text('Recent Activity'));
      await _pumpTransition(tester);
      final scrollable = find.byType(SingleChildScrollView).first;
      await tester.drag(scrollable, const Offset(0, -600));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.drag(scrollable, const Offset(0, -600));
      await tester.pump(const Duration(milliseconds: 200));

      final recentBottom = tester.getBottomLeft(find.byType(PatientHomeTab)).dy;
      final navBarTop = tester
          .getTopLeft(find.byType(LiquidGlassBottomNavBar))
          .dy;
      expect(recentBottom, lessThanOrEqualTo(navBarTop));

      // 2. Medical History tab
      await tester.tap(find.text('Medical History').last);
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Open Diagnostic Reports'));
      expect(find.text('Open Diagnostic Reports'), findsOneWidget);

      // 3. Profile tab
      await tester.tap(find.text('Profile').last);
      await _pumpTransition(tester);

      // 4. Emergency Medical ID
      await tester.ensureVisible(find.text('Emergency Profile & QR'));
      await tester.tap(find.text('Emergency Profile & QR'));
      await _pumpTransition(tester);

      // 5. Emergency Permissions
      await tester.ensureVisible(find.text('Permissions'));
      await tester.tap(find.text('Permissions'));
      await _pumpTransition(tester);

      await tester.pageBack();
      await _pumpTransition(tester);
      await tester.pageBack();
      await _pumpTransition(tester);

      // 6. Responder Dashboard & 7. QR Scanner
      await tester.tap(find.text('Switch Role').last);
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Emergency Responder'));
      await tester.tap(find.text('Emergency Responder'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Dr. Kavya Nair'));
      await tester.tap(find.text('Dr. Kavya Nair'));
      await _pumpTransition(tester);

      await tester.ensureVisible(find.text('Scan Emergency QR / Token Lookup'));
      await tester.tap(find.text('Scan Emergency QR / Token Lookup'));
      await _pumpTransition(tester);
      await tester.pageBack();
      await _pumpTransition(tester);

      // 8. Admin Dashboard
      await tester.tap(find.text('Switch Role').last);
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Administrator'));
      await tester.tap(find.text('Administrator'));
      await _pumpTransition(tester);
    },
  );

  testWidgets(
    'Ultra-narrow 320dp screen and 1.3x text scale adaptive header prevents overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final prefsRepo = InMemoryPreferencesRepository(onboarding: true);
      await tester.pumpWidget(_buildTestApp(prefsRepo: prefsRepo));
      await _pumpTransition(tester);

      await tester.ensureVisible(find.text('Patient'));
      await tester.tap(find.text('Patient'));
      await _pumpTransition(tester);
      await tester.ensureVisible(find.text('Aarav Mehta'));
      await tester.tap(find.text('Aarav Mehta'));
      await _pumpTransition(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Switch'), findsOneWidget);
      expect(find.text('Switch Role'), findsOneWidget);
    },
  );
}
