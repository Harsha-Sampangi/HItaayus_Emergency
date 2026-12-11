# Hitaayus Architecture

## 1. Architectural Pattern

Hitaayus uses a **feature-first modular architecture** layered cleanly into presentation (`features/`), state & navigation (`app/`, `core/services/`), reusable UI (`shared/`), and persistence (`data/`).

```text
UI (Screens & Shared Widgets)
        │ watches / invokes
        ▼
Riverpod Providers (app_providers.dart)
        │ depends on abstractions
        ▼
Repository Interfaces (data/repositories/)
        │ implemented by
        ▼
Hive CE Local Storage (data/local/ & data/models/)
```

### Key Principles

1. **Repository Abstraction:** UI widgets and Riverpod providers interact with abstract classes (`PatientRepository`, `MedicalHistoryRepository`, `EmergencyRepository`, `ResponderRepository`, `AuditLogRepository`, `PreferencesRepository`). Hive CE implementations (`HivePatientRepository`, etc.) can be swapped for a remote API or encrypted backend in the future without modifying screens.
2. **Thin UI Widgets:** Business logic, persistence coordination, and state transitions reside in repositories and Riverpod notifiers rather than inside widget `build` methods.
3. **Zero Sensitive Data in QR Codes:** `PatientProfile.emergencyTokenId` serves as an opaque lookup key. Medical details remain exclusively inside local Hive boxes and are filtered by `EmergencyPermission` at read time.

## 2. Local Data Strategy (Hive CE)

`HiveDatabaseService` initializes Hive CE under the `hitaayus_db` application documents subdirectory via `Hive.initFlutter(AppConstants.hiveSubDirectory)` (with `customPath` injection for isolated tests).

### Opened Hive Boxes

| Box Name | Contents |
| :--- | :--- |
| `app_preferences` | Seed completion flag, last selected `UserRole`, active `patientId`, onboarding state |
| `patients` | `PatientProfile` records keyed by `id` |
| `medical_conditions` | `MedicalCondition` records |
| `allergies` | `Allergy` records with `AllergySeverity` |
| `medications` | `Medication` records |
| `surgeries` | `SurgeryRecord` records |
| `prescriptions` | `PrescriptionRecord` metadata & local file paths |
| `diagnostic_reports` | `DiagnosticReport` metadata & local file paths |
| `emergency_contacts` | `EmergencyContact` records |
| `emergency_permissions` | `EmergencyPermission` consent flags keyed by `patientId` |
| `responders` | `ResponderProfile` demo responder records |
| `audit_logs` | `EmergencyAccessLog` entries |

### Persistence Across Restarts

- Models serialize cleanly to `Map<String, dynamic>` via `toMap()` and `fromMap()`, avoiding brittle code-generation dependencies while supporting straightforward schema evolution.
- First-launch seeding (`_seedIfNeeded`) runs only when `PreferenceKeys.hasSeededDemoData` is `false`. Subsequent app restarts preserve all user-created patient profiles and edits.

## 3. Navigation Architecture (GoRouter)

All 12 routes are registered in `lib/app/router/app_router.dart`:

| Route | Screen | Milestone Status |
| :--- | :--- | :--- |
| `/` | `SplashScreen` | Implemented |
| `/onboarding` | `OnboardingScreen` | Placeholder Overview |
| `/role-selection` | `RoleSelectionScreen` | Implemented |
| `/auth/patient` | `PatientAuthScreen` | Placeholder |
| `/patient` | `PatientDashboardScreen` | Placeholder Dashboard (Live Hive summary) |
| `/patient/profile` | `PatientProfileScreen` | Placeholder |
| `/patient/medical-history` | `MedicalHistoryScreen` | Placeholder |
| `/patient/emergency-profile` | `EmergencyProfileScreen` | Placeholder |
| `/responder` | `ResponderDashboardScreen` | Placeholder Dashboard |
| `/responder/scanner` | `QrScannerScreen` | Placeholder |
| `/responder/access-result` | `EmergencyAccessResultScreen` | Placeholder |
| `/admin` | `AdminDashboardScreen` | Placeholder Dashboard (Live audit count) |

## 4. Design System

Defined centrally in `lib/app/theme/`:
- **Surface Hierarchy:** Off-white canvas (`#F8FAFC`), crisp white cards (`#FFFFFF`), muted slate borders (`#E2E8F0`).
- **Clinical Accents:** Primary Teal (`#0D9488`) and Medical Blue (`#0284C7`), paired with restrained semantic indicators for success, warning, and critical emergency alerts.
- **Reusable Primitives:** `SurfaceCard`, `StatusPill`, `SectionHeader`, `PrototypeBanner`, `AppLoadingState`, `AppEmptyState`, `AppErrorState`, and `ResponsiveScaffoldBody`.
