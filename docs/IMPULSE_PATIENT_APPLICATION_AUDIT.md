# Hitaayus – IMPULSE National Finals Patient Application Audit (Milestone 00)

> **Audit Scope & Boundary:** Read-only architectural, functional, data-persistence, UI/UX, security, build, test, and future-readiness audit of the existing Hitaayus Flutter codebase. Zero application source files, dependencies, Android build settings, or test suites were modified during this audit.

**Repository:** `/Users/harsha/HItaayus_Emergency`  
**Application Identity:** `com.hitaayus.hitaayus` (`v1.0.0+1`) — *"Hitaayus: Preserve Health. Continue Life."*  
**Prototype Posture:** Frontend-only interactive demonstration using local device storage (`Hive CE` + `path_provider`), simulated authentication, and fictional demonstration records (`SampleSeedData`). **No backend API, cloud synchronization, ABDM integration, or hospital integration exists.**

---

## Status Legend

Every evaluated feature in this report uses one of the following six classification statuses:

- **IMPLEMENTED** – Verified working against inspected source code and passing tests.
- **PARTIALLY IMPLEMENTED** – Exists in the codebase, but key sub-capabilities or edge behaviors are incomplete.
- **UI ONLY** – Screen or UI element exists without backing functionality.
- **SIMULATED** – Functional demonstration behavior representing a workflow that is non-production/mocked by design (e.g., local login/verification, audit without remote backend).
- **NOT IMPLEMENTED** – Missing from the codebase.
- **NEEDS VERIFICATION** – Present in code/config but requires physical-device or external runtime verification not executable inside static/widget tests.

---

## 1. Executive Summary

Hitaayus has completed **Milestones 01–04** plus an Apple Health / Liquid Glass UI/UX pass and Android mobile overflow/compileSdk fixes. The codebase comprises **83 Dart source files** under `lib/`, **9 automated test files** under `test/` (**18 passing test cases**), and compiles cleanly with **`flutter analyze` reporting 0 issues**.

### Key Strengths

1. **Coherent Feature-First Architecture & Repository Abstractions:** Clear interface boundaries (`PatientRepository`, `MedicalHistoryRepository`, `EmergencyRepository`, `ResponderRepository`, `AuditLogRepository`, `PreferencesRepository`) decouple Riverpod/UI layers from `Hive CE`, enabling an eventual phased storage migration without rewriting presentation screens.
2. **Strict Patient-Level Isolation & Cascade Cleanup:** Every medical history entity stores a mandatory `patientId`, filtered inside repository queries (`_readByPatient`) rather than UI-only filtering. Deleting a patient cascades to all 6 medical categories, managed local attachments, emergency contacts, permissions, active QR tokens, avatars, and stale in-memory emergency state, while preserving anonymized historical audit logs.
3. **Strong Client-Side Emergency Policy Gate (`EmergencyAccessService`):** Emergency payloads never encode medical or PII fields inside QR codes (opaque `HTY-EMG-XXXX-XXXX-XXXX` tokens generated with `Random.secure()`). Lookups pass through a 7-step service gate verifying responder existence, approval status, token validity/revocation, patient existence, master QR toggle, and category-level permissions before building a sanitized `PermittedEmergencySnapshot`.
4. **Adaptive Apple-Inspired UI & Verified Build Pipeline:** Clean design token system (`AppColorTokens` light/dark, `AppTypography`, `AppSpacing`, `LiquidGlassContainer`), verified `compileSdk = 36` Android configuration, and physical-device layout overflow fixes already applied prior to this audit.

### Highest-Priority Audit Findings

| Priority | Category | Verified Finding |
| :--- | :--- | :--- |
| **P0** | Security / Local Data Protection | All PHI and medical history records in 12 `Hive CE` boxes and attached files in `hitaayus_documents/` / `hitaayus_avatars/` are stored **unencrypted at rest** without `HiveAesCipher` or SQLCipher, and have **zero OS biometric/PIN lock** before entering the patient workspace. |
| **P0** | Data Architecture Readiness | `Hive CE` is configured with **untyped `Map<dynamic, dynamic>` boxes (zero `TypeAdapter`s, zero secondary indices, zero multi-box atomic transactions)**. Every query performs $O(N)$ linear full-box scans. This will block relational IMPULSE features (unified timeline queries, appointments, consultation-linked recovery plans, reminder logs, and offline sync queues). |
| **P1** | Storage / Resource Hygiene | `PatientRegistrationScreen` calls `pickAndSaveAvatar('reg_temp')` during photo selection; cancelling registration leaves orphan `reg_temp_<ts>.<ext>` files on disk in `hitaayus_avatars/`, and saving retains the `reg_temp_` filename prefix instead of binding to the generated patient ID (`lib/features/patient/presentation/patient_registration_screen.dart:77-100`). |
| **P1** | Medical History Completeness | PDF attachments (`DiagnosticReport`, `PrescriptionRecord`) only render a metadata fallback card ("PDF Document Attached") in `DocumentPreviewCard` (`lib/features/medical_history/presentation/widgets/document_preview_card.dart`) — there is no inline PDF viewer or OS intent launcher. Additionally, 5 of 6 categories lack any filtering, and none support keyword search. |
| **P1** | Navigation & Route Guard Consistency | Root screens use `GoRouter` (`app_router.dart`), whereas all 6 medical forms and prescription/report detail screens push imperatively via `Navigator.of(context).push(MaterialPageRoute(...))`. `GoRouter` also defines zero role/authentication route guards (`redirect` is unset). |
| **P2** | Maintainability / Error Observability | Several UI files exceed 600–800 lines (`patient_profile_screen.dart` 800L, `patient_home_tab.dart` 760L, `emergency_profile_screen.dart` 696L, `patient_registration_screen.dart` 675L, `admin_dashboard_screen.dart` 645L). Multiple `catch (_)` blocks silently swallow storage, camera, and image errors without structured logging or user telemetry. |
| **P2** | IMPULSE Target Scope Gap | Core upcoming IMPULSE patient modules (**Unified Chronological Timeline**, **Appointments**, **Consultation Records**, **Post-Consultation Recovery Plan/Checklists**, **Notifications/Reminders**, and **Offline-First Sync Engine**) are completely **`NOT IMPLEMENTED`**. |

---

## 2. Verified Existing Architecture

Hitaayus implements a 4-layer **feature-first modular architecture** across `83` Dart files under `lib/`:

```text
Presentation Layer (lib/features/*/presentation/, lib/shared/)
        │ watches / mutates
        ▼
Application / State Layer (lib/core/services/app_providers.dart,
                           lib/features/*/application/*)
        │ orchestrates policy & CRUD
        ▼
Domain / Data Abstractions (lib/data/models/, lib/data/repositories/)
        │ implemented by
        ▼
Local Storage Layer (lib/data/local/hive_database_service.dart,
                     lib/core/services/document_storage_service.dart,
                     lib/core/services/profile_photo_service.dart)
```

### Directory Breakdown (`lib/`)

- **`lib/main.dart` & `lib/app/` (`8` files):** Entry point (`ProviderScope` -> `HitaayusApp`), centralized theme (`AppTheme`, `AppColorTokens`, `AppTypography`, `AppSpacing`), and `GoRouter` configuration (`app_routes.dart`, `app_router.dart`). Hive initialization is triggered lazily by `appBootstrapProvider` on splash rather than blocking `main()`.
- **`lib/core/` (`10` files):** Application constants (`AppConstants`, `ClinicalOptions`, `UserRole`), global Riverpod providers (`app_providers.dart`), file storage services (`DocumentStorageService`, `ProfilePhotoService`), validators/formatters/ID generator (`InputValidators`, `DateFormatter`, `IdGenerator`, `Responsive`), and shared layout helpers (`ResponsiveScaffoldBody`, legacy `PlaceholderFeatureScreen`).
- **`lib/data/` (`21` files):** `HiveDatabaseService`, `HiveBoxes`, `SampleSeedData`, `13` data model files (`models.dart` barrel + `12` entities), and `5` repository interface/Hive implementation files.
- **`lib/features/` (`36` files):** Feature modules for `onboarding/`, `authentication/`, `patient/`, `medical_history/`, `emergency/`, `responder/`, and `admin/`.
- **`lib/shared/` (`8` files):** Design-system components (`LiquidGlassContainer`, `LiquidGlassButton`, `PrototypeBanner`, `SectionHeader`, `StatusPill`, `SurfaceCard`) and domain widgets (`AppLoadingState`, `AppEmptyState`, `HitaayusFullLogo`, `PatientAvatar`).

### Architectural Observations

- **Dependency Injection:** Riverpod providers in `app_providers.dart`, `medical_history_providers.dart`, and `emergency_providers.dart` wire the single `HiveDatabaseService` instance into concrete repository classes (`HivePatientRepository`, etc.). Because providers expose abstract interfaces (e.g., `Provider<PatientRepository>`), repositories can be swapped cleanly in tests and future Drift migrations.
- **Mixed Navigation Pattern:** Top-level flows use `GoRouter` (`22` named path constants in `AppRoutes`), while medical history category forms (`ConditionFormScreen`, etc.) and detail views (`PrescriptionDetailScreen`, `DiagnosticReportDetailScreen`) bypass `GoRouter` via `Navigator.of(context).push(MaterialPageRoute(...))`. Deep-linking directly to a specific medical record or form is therefore not possible.
- **Missing Route Guards:** `GoRouter` in `lib/app/router/app_router.dart` does not define a `redirect` callback enforcing onboarding completion, selected role, active patient presence, or responder approval status; individual screens render defensive empty/denied states instead.
- **Unused Legacy File:** `lib/core/widgets/placeholder_feature_screen.dart` (150 lines) remains in the tree from Milestone 01 even though all 22 routes now point to active screens.

---

## 3. Complete Screen Inventory

All screens below were verified from `lib/app/router/app_router.dart` and `lib/features/`.

### Top-Level & GoRouter-Registered Screens (22 Routes)

| Route Path (`AppRoutes`) | Screen Widget | Source File | Functional Role | Status |
| :--- | :--- | :--- | :--- | :--- |
| `/` (`splash`) | `SplashScreen` | `lib/features/onboarding/presentation/splash_screen.dart` | Branded launch screen, lazy `appBootstrapProvider` init, routes to onboarding or role selection | **IMPLEMENTED** |
| `/onboarding` | `OnboardingScreen` | `lib/features/onboarding/presentation/onboarding_screen.dart` | Welcome overview, module intro, persists `onboardingCompleted` | **IMPLEMENTED** |
| `/role-selection` | `RoleSelectionScreen` | `lib/features/onboarding/presentation/role_selection_screen.dart` | Role gateway (`Patient`, `Emergency Responder`, `Administrator`) + theme switcher | **IMPLEMENTED** |
| `/auth/patient` | `PatientAuthScreen` | `lib/features/authentication/presentation/patient_auth_screen.dart` | Local profile switcher & entry screen for patients with demo disclaimer | **SIMULATED** |
| `/patient` | `PatientDashboardScreen` (+ `PatientHomeTab`) | `lib/features/patient/presentation/patient_dashboard_screen.dart`, `widgets/patient_home_tab.dart` | Adaptive 3-tab patient workspace (Home, Medical History, Profile); bottom Liquid Glass bar on mobile, navigation rail on >=680dp | **IMPLEMENTED** |
| `/patient/register` | `PatientRegistrationScreen` | `lib/features/patient/presentation/patient_registration_screen.dart` | 3-step patient + emergency contact + optional photo registration form | **IMPLEMENTED** |
| `/patient/profile` | `PatientProfileScreen` (+ `PatientProfileBody`) | `lib/features/patient/presentation/patient_profile_screen.dart` | Patient demographics edit, avatar management, contacts CRUD, permissions/history shortcuts, appearance mode, profile deletion | **IMPLEMENTED** |
| `/patient/medical-history` | `MedicalHistoryScreen` (+ `MedicalHistoryBody`) | `lib/features/medical_history/presentation/medical_history_screen.dart` | 6-category medical history dashboard with live patient summary counts and previews | **IMPLEMENTED** |
| `/patient/medical-history/conditions` | `ConditionsListScreen` | `lib/features/medical_history/presentation/screens/conditions_list_screen.dart` | Patient-isolated conditions list, detail bottom sheet, delete, add/edit launch | **IMPLEMENTED** |
| `/patient/medical-history/allergies` | `AllergiesListScreen` | `lib/features/medical_history/presentation/screens/allergies_list_screen.dart` | Patient-isolated allergies list with severe-allergy highlighting | **IMPLEMENTED** |
| `/patient/medical-history/medications` | `MedicationsListScreen` | `lib/features/medical_history/presentation/screens/medications_list_screen.dart` | Medications list with `All` / `Active` / `Discontinued` filter, detail sheet, CRUD | **IMPLEMENTED** |
| `/patient/medical-history/surgeries` | `SurgeriesListScreen` | `lib/features/medical_history/presentation/screens/surgeries_list_screen.dart` | Chronologically sorted (newest first) surgical history list and CRUD | **IMPLEMENTED** |
| `/patient/medical-history/prescriptions` | `PrescriptionsListScreen` | `lib/features/medical_history/presentation/screens/prescriptions_list_screen.dart` | Prescriptions list linking to detail/attachment view and CRUD | **IMPLEMENTED** |
| `/patient/medical-history/reports` | `DiagnosticReportsListScreen` | `lib/features/medical_history/presentation/screens/diagnostic_reports_list_screen.dart` | Chronologically organized diagnostic reports list linking to detail/attachment view and CRUD | **IMPLEMENTED** |
| `/patient/emergency-profile` | `EmergencyProfileScreen` | `lib/features/emergency/presentation/emergency_profile_screen.dart` | Patient Medical ID summary, opaque QR display (`qr_flutter`), token revocation & regeneration, summary counts | **IMPLEMENTED** |
| `/patient/emergency-profile/permissions` | `EmergencyPermissionsScreen` | `lib/features/emergency/presentation/emergency_permissions_screen.dart` | Master QR toggle + field-level category toggles (`emergency_permissions` box) | **IMPLEMENTED** |
| `/patient/emergency-profile/history` | `PatientAccessHistoryScreen` | `lib/features/emergency/presentation/patient_access_history_screen.dart` | Patient-scoped granted & denied emergency access audit log viewer | **IMPLEMENTED** |
| `/responder/auth` | `ResponderAuthScreen` | `lib/features/responder/presentation/responder_auth_screen.dart` | Simulated responder account switcher & new pending responder registration | **SIMULATED** |
| `/responder` | `ResponderDashboardScreen` | `lib/features/responder/presentation/responder_dashboard_screen.dart` | Clinical high-contrast responder workspace showing verification status, QR scan entry, and recent audit activity | **SIMULATED** |
| `/responder/scanner` | `QrScannerScreen` | `lib/features/responder/presentation/qr_scanner_screen.dart` | `mobile_scanner` live camera viewfinder + torch control + 2s duplicate-scan cooldown + manual token lookup | **PARTIALLY IMPLEMENTED** *(manual tested; camera requires real hardware)* |
| `/responder/access-result` | `EmergencyAccessResultScreen` | `lib/features/responder/presentation/emergency_access_result_screen.dart` | Critical-first sanitized Medical ID display + distinct denied/revoked/pending/rejected states + clipboard-only contact dialog | **IMPLEMENTED** |
| `/admin` | `AdminDashboardScreen` | `lib/features/admin/presentation/admin_dashboard_screen.dart` | Responder verification queue (Approve/Reject demo responders) + searchable/filterable access audit logs | **SIMULATED** |

### Imperatively Pushed Sub-Screens & Modals (Non-GoRouter)

| Widget Class | Source File | Purpose | Status |
| :--- | :--- | :--- | :--- |
| `ConditionFormScreen` | `lib/features/medical_history/presentation/forms/condition_form_screen.dart` | Create/edit `MedicalCondition` | **IMPLEMENTED** |
| `AllergyFormScreen` | `lib/features/medical_history/presentation/forms/allergy_form_screen.dart` | Create/edit `Allergy` | **IMPLEMENTED** |
| `MedicationFormScreen` | `lib/features/medical_history/presentation/forms/medication_form_screen.dart` | Create/edit `Medication` | **IMPLEMENTED** |
| `SurgeryFormScreen` | `lib/features/medical_history/presentation/forms/surgery_form_screen.dart` | Create/edit `SurgeryRecord` | **IMPLEMENTED** |
| `PrescriptionFormScreen` | `lib/features/medical_history/presentation/forms/prescription_form_screen.dart` | Create/edit `PrescriptionRecord` + attach PDF/image | **IMPLEMENTED** |
| `DiagnosticReportFormScreen` | `lib/features/medical_history/presentation/forms/diagnostic_report_form_screen.dart` | Create/edit `DiagnosticReport` + attach PDF/image | **IMPLEMENTED** |
| `PrescriptionDetailScreen` | `lib/features/medical_history/presentation/screens/prescription_detail_screen.dart` | Detail metadata + `DocumentPreviewCard` + Edit/Delete | **PARTIALLY IMPLEMENTED** *(PDF preview fallback only)* |
| `DiagnosticReportDetailScreen` | `lib/features/medical_history/presentation/screens/diagnostic_report_detail_screen.dart` | Detail metadata + `DocumentPreviewCard` + Edit/Delete | **PARTIALLY IMPLEMENTED** *(PDF preview fallback only)* |
| `EmergencyContactDialog` | `lib/features/patient/presentation/widgets/emergency_contact_dialog.dart` | Modal dialog to add/edit `EmergencyContact` | **IMPLEMENTED** |

---

## 4. Existing Functionality Inventory

### Patient Identity, Onboarding & Profile Management
- **Onboarding & Role Persistence:** Stores `onboardingCompleted` and `selectedRole` in `app_preferences` via `PreferencesRepository`.
- **Unique Non-Sequential IDs (`IdGenerator`):** Uses `Random.secure()` over a 32-character non-ambiguous Crockford-like alphabet (`ABCDEFGHJKLMNPQRSTUVWXYZ23456789`) to generate `HTY-XXXX-XXXX` patient IDs (`~40`-bit ID space) checked for collision against stored patients, plus `HTY-EMG-XXXX-XXXX-XXXX` emergency tokens (`~60`-bit token space) checked against both active and historical `EmergencyTokenRecord` entries.
- **Multi-Profile Management (`PatientsNotifier`):** Create, edit in-place (`PatientProfileEditCard` without duplicating records), switch active profile (`activePatientProvider`), and delete with cascade cleanup. Reassigns `activePatientId` automatically if the active patient is deleted.
- **Profile Photos (`ProfilePhotoService`):** Uses `image_picker` (max 800×800, JPEG quality 85) and copies photos into `<appDocs>/hitaayus_avatars/`. Supports explicit removal and graceful fallback to initials avatar if a file is missing on disk. *(Gap: cancelled registration leaves `reg_temp_*` orphan files.)*
- **Emergency Contacts (`EmergencyContactsActions`):** Full CRUD for multiple contacts per patient, sorted with `isPrimary` contacts first.

### Patient Home Dashboard (`PatientHomeTab`)
- **Live Data Verification:** Audited against `lib/features/patient/presentation/widgets/patient_home_tab.dart` and `medical_history_providers.dart`. **Patient Home renders 100% live locally stored Hive data — zero static/hardcoded medical figures.**
  1. **Personalised Greeting:** Time-of-day salutation + `patient.fullName` + active profile count pill.
  2. **Medical ID Card:** Active patient avatar, full name, `hitaayusId`, blood group badge, and direct entry to `/patient/emergency-profile`.
  3. **Health Summary:** Live counts (`conditions.length`, `allergies.length`, `medications.length`, `reports.length`) fetched from `medicalHistorySummaryForPatientProvider(patient.id)`.
  4. **Quick Actions:** Exact 3 actions (`View Emergency QR`, `View Prescriptions`, `View Complete Medical History`).
  5. **Recent Activity:** Chronological top recent updates computed across all 6 medical categories for `patient.id` with real empty states when a new patient has zero records.

### Medical History Management (All 6 Categories)
- **CRUD & Validation:** All 6 categories support Add, Read (list + detail sheet/screen), Edit (updating existing record ID & `updatedAt`), and Delete (with confirmation dialog). Required text, dates, categories, and severities are validated in forms (`InputValidators` & form validators).
- **Patient Isolation:** Enforced at repository level (`_readByPatient(boxName, patientId, fromMap)` in `HiveMedicalHistoryRepository`). Sample data (`SampleSeedData`) is seeded strictly for `pat-demo-001` (`Aarav Mehta`); newly registered patients start completely empty.
- **Document Storage (`DocumentStorageService`):** Supports picking PDFs and images (`pdf`, `png`, `jpg`, `jpeg`, `webp`) via `file_picker` or camera/gallery via `image_picker` and copying bytes into `<appDocs>/hitaayus_documents/<patientId>/<category>/`. Deleting a prescription/report or deleting a patient removes the managed file.
- **Missing Capabilities:** No keyword search across any category; only Medications (`All`/`Active`/`Discontinued`) has status filtering; no PDF page rendering (`DocumentPreviewCard` displays an icon card for PDFs and `InteractiveViewer` dialog only for raster images).

### Emergency Medical ID, Responder & Admin Workflows
- **QR Generation & Lifecycle:** Generates opaque token-only QR payloads (`qr_flutter`). Supports explicit revocation (`revokeCurrentToken` clears `patient.emergencyTokenId` and marks `EmergencyTokenRecord.isActive = false` with `revokedAt`) and regeneration (invalidates old token before issuing a new one).
- **Permission Enforcement (`EmergencyAccessService`):** Strictly enforces: (1) responder exists, (2) responder status == `approved`, (3) token format matches `^HTY-EMG-[A-Z0-9-]{6,32}$`, (4) token exists and `isActive == true`, (5) patient exists, (6) `EmergencyPermission.isQrAccessEnabled == true`, (7) at least one requested category is permitted. Restricted categories are never populated into `PermittedEmergencySnapshot`.
- **Audit Logging:** Both granted and denied access attempts create an `EmergencyAccessLog` record (`wasGranted`, `denialReason`, `categoriesRequested`, `categoriesGranted`, `tokenReference`, `accessMethod`). Logs exclude patient medical content and are visible to both Patient (`/patient/emergency-profile/history`) and Admin (`/admin`).
- **Demo/Simulated Boundaries:** All patient login, responder registration/login, admin responder approval/rejection, and "contact action" (copy number to clipboard rather than placing a live call) are explicitly **simulated demonstration workflows**.

---

## 5. Feature-by-Feature Implementation Status

| Module / Feature | Status | Evidence & Notes |
| :--- | :--- | :--- |
| **Core & Appearance** | | |
| App bootstrap & Hive CE initialization | **IMPLEMENTED** | `lib/data/local/hive_database_service.dart`, `appBootstrapProvider` |
| Adaptive Light / Dark / System theme | **IMPLEMENTED** | `lib/app/theme/app_theme.dart`, persisted via `PreferencesRepository` |
| Liquid Glass UI & reduced-motion fallback | **IMPLEMENTED** | `lib/shared/components/liquid_glass.dart` (`MediaQuery.disableAnimationsOf`) |
| Responsive mobile / tablet / desktop shell | **IMPLEMENTED** | `lib/core/utils/responsive.dart`, bottom bar (<680dp) / rail (>=680dp) |
| Offline-only / ABDM integration | **NOT IMPLEMENTED** | Frontend prototype only; no network/cloud/ABDM client exists |
| **Patient Identity & Workspace** | | |
| Welcome onboarding & persistence | **IMPLEMENTED** | `OnboardingScreen`, `onboardingCompletedProvider` |
| Multi-role switcher | **IMPLEMENTED** | `RoleSelectionScreen`, `UserRole` persisted locally |
| Patient simulated authentication | **SIMULATED** | `PatientAuthScreen` profile selector; no OTP, password, or biometric lock |
| Multi-step patient registration + unique ID | **IMPLEMENTED** | `PatientRegistrationScreen`, `IdGenerator.generateHitaayusId` |
| Multi-profile switching & isolation | **IMPLEMENTED** | `PatientsNotifier`, `activePatientProvider` |
| Profile editing & cascade deletion | **IMPLEMENTED** | `PatientProfileEditCard`, `PatientsNotifier.deletePatient` |
| Profile photo storage & removal | **PARTIALLY IMPLEMENTED** | `ProfilePhotoService` works; `reg_temp` leak on cancel in registration (`L77-100`) |
| Emergency Contacts CRUD | **IMPLEMENTED** | `EmergencyContactsActions`, `EmergencyContactDialog` |
| Patient Home (Greeting, ID, Summary, Quick Actions, Activity) | **IMPLEMENTED** | `PatientHomeTab` bound to real Hive repositories |
| Patient notifications & reminders | **NOT IMPLEMENTED** | Explicitly deferred from Milestone 03 (`No medication/follow-up reminders`) |
| **Medical History Module** | | |
| Medical Conditions CRUD | **IMPLEMENTED** | `ConditionsListScreen`, `ConditionFormScreen`, `HiveMedicalHistoryRepository` |
| Allergies CRUD & severe-allergy UI highlight | **IMPLEMENTED** | `AllergiesListScreen`, `AllergyFormScreen` |
| Medications CRUD & status filtering | **IMPLEMENTED** | `MedicationsListScreen` (`All`/`Active`/`Discontinued`), `MedicationFormScreen` |
| Surgical History CRUD (chronological) | **IMPLEMENTED** | `SurgeriesListScreen`, `SurgeryFormScreen` |
| Prescriptions CRUD & file attachment | **PARTIALLY IMPLEMENTED** | Metadata & image preview work; PDF preview is fallback metadata card only |
| Diagnostic Reports CRUD & file attachment | **PARTIALLY IMPLEMENTED** | Metadata & image preview work; PDF preview is fallback metadata card only |
| Keyword search & cross-category filtering | **NOT IMPLEMENTED** | Only `MedicationsListScreen` has status chip filtering |
| Unified chronological health timeline | **NOT IMPLEMENTED** | Dashboard shows top-5 recent activity only; no dedicated unified timeline view |
| **Emergency Information Access** | | |
| Patient Emergency Medical ID & summary | **IMPLEMENTED** | `EmergencyProfileScreen` |
| Opaque token-only QR generation | **IMPLEMENTED** | `IdGenerator.generateEmergencyTokenId`, `QrImageView` |
| QR token revocation & regeneration | **IMPLEMENTED** | `EmergencyActions.revokeCurrentToken` / `regenerateToken` |
| Field-level emergency permissions | **IMPLEMENTED** | `EmergencyPermissionsScreen`, master toggle + category switches |
| Patient emergency access history | **IMPLEMENTED** | `PatientAccessHistoryScreen` |
| Responder simulated auth & verification workflow | **SIMULATED** | `ResponderAuthScreen`, `ResponderDashboardScreen`, `HiveResponderRepository` |
| Live camera QR scanning & torch control | **NEEDS VERIFICATION** | Implemented via `mobile_scanner` with 2s cooldown; requires physical device test |
| Manual emergency token lookup | **IMPLEMENTED** | `QrScannerScreen` fallback form routed through `EmergencyAccessService` |
| Sanitized responder Emergency Medical ID view | **IMPLEMENTED** | `EmergencyAccessResultScreen`, zero leakage on denied states |
| Admin responder governance & audit log filters | **SIMULATED** | `AdminDashboardScreen` (approve/reject + granted/denied + text search) |
| **IMPULSE Target Patient Features** | | |
| Appointment booking & management | **NOT IMPLEMENTED** | Zero appointment models, repositories, or screens |
| Consultation records | **NOT IMPLEMENTED** | Zero consultation models, repositories, or screens |
| Post-consultation recovery (plan, checklist, reminders, history) | **NOT IMPLEMENTED** | Zero recovery models, repositories, or screens |
| Offline-first sync engine & cloud sync | **NOT IMPLEMENTED** | Local Hive only; no connectivity queue, conflict strategy, or API layer |

---

## 6. Data Model and Persistence Assessment

### 6.1 Current Hive CE Architecture (`13` Boxes)

`HiveDatabaseService` (`lib/data/local/hive_database_service.dart`) initializes Hive CE inside `<appDocs>/hitaayus_db` and opens `13` boxes (`app_preferences` as `Box<dynamic>` plus `12` domain boxes as `Box<Map<dynamic, dynamic>>`):

| Box Constant (`HiveBoxes`) | Model / Keys | Storage Key | Isolation Mechanism |
| :--- | :--- | :--- | :--- |
| `app_preferences` | `selectedRole`, `activePatientId`, `activeResponderId`, `onboardingCompleted`, `themeMode`, seed flags | Preference string key | Device-global app preferences |
| `patients` | `PatientProfile` (`patient_profile.dart`) | `patient.id` | Root patient identity (`id`, `hitaayusId`, `emergencyTokenId`) |
| `medical_conditions` | `MedicalCondition` | `condition.id` | `patientId` field filtered in `_readByPatient` |
| `allergies` | `Allergy` | `allergy.id` | `patientId` field filtered in `_readByPatient` |
| `medications` | `Medication` | `medication.id` | `patientId` field filtered in `_readByPatient` |
| `surgeries` | `SurgeryRecord` | `surgery.id` | `patientId` field filtered in `_readByPatient` |
| `prescriptions` | `PrescriptionRecord` | `prescription.id` | `patientId` field + `localFilePath` |
| `diagnostic_reports` | `DiagnosticReport` | `report.id` | `patientId` field + `localFilePath` |
| `emergency_contacts` | `EmergencyContact` | `contact.id` | `patientId` field filtered in `getContactsForPatient` |
| `emergency_permissions` | `EmergencyPermission` | `permission.patientId` | 1:1 keyed by `patientId` |
| `emergency_tokens` | `EmergencyTokenRecord` | `token.tokenId` | Token-to-`patientId` index (`isActive`, `revokedAt`) |
| `responders` | `ResponderProfile` | `responder.id` | Role-global registry (`status`: pending/approved/rejected) |
| `audit_logs` | `EmergencyAccessLog` | `log.id` | Retains `patientId` + `responderId`; intentionally preserved after patient deletion |

### 6.2 Strengths & Critical Risks of Current Persistence

- **JSON/Map Serialization Instead of Binary `TypeAdapter`s:** Every domain model implements `toMap()` / `fromMap()` with defensive defaults (e.g., `_fallbackHitaayusId` on `PatientProfile`), avoiding brittle binary Hive field-ID drift across Milestones 01–04.
- **$O(N)$ Full-Box Scans:** `getPatientByHitaayusId`, `getPatientByEmergencyToken` (`patient_repository.dart`), `_readByPatient` (`medical_history_repository.dart`), `getContactsForPatient`, and `getTokensForPatient` iterate over `box.values` in Dart memory on every read. Performance degrades linearly as history, consultations, or audit logs accumulate.
- **No Multi-Entity Transactions:** `PatientsNotifier.registerPatient` (`app_providers.dart`) writes sequentially to `PatientRepository`, `EmergencyRepository.saveContact`, `EmergencyRepository.savePermission`, `EmergencyRepository.saveTokenRecord`, and `PreferencesRepository.setActivePatientId`. A crash mid-sequence leaves partial state.
- **Unencrypted PHI & Unverified File Paths:** No `HiveAesCipher` is configured; Hive files and attachments (`hitaayus_documents/`, `hitaayus_avatars/`) reside as plaintext on app-internal storage. Deletion cascades are imperative rather than enforced by database `FOREIGN KEY ... ON DELETE CASCADE`.

### 6.3 Database Strategy Evaluation: Hive CE vs. Drift (SQLite) + SQLCipher

| Dimension | Retain Hive CE (Current) | Direct Immediate Migration to Drift + SQLCipher | Recommended: **Phased Migration to Drift (SQLite) + SQLCipher** |
| :--- | :--- | :--- | :--- |
| **Relational Queries (Timeline, Appointments, Consultations, Recovery)** | Poor — requires loading multiple boxes into memory and manual Dart joins | Excellent — native SQL joins, `WHERE` + `ORDER BY` + pagination, reactive `.watch()` streams | Excellent once migrated; keep current screens untouched behind repository interfaces |
| **Transactions & Cascade Integrity** | None across 12 boxes | Native ACID transactions & `ON DELETE CASCADE` | Guarantees atomicity for new clinical + sync-outbox writes |
| **Encryption at Rest (PHI)** | Missing; `HiveAesCipher` possible per-box, still no relational SQL | Full-database AES-256 encryption via `sqlcipher_flutter_libs` / `sqlite3mc` + OS Keystore (`flutter_secure_storage`) | Adds real at-rest protection before storing longitudinal consultation/recovery data |
| **Offline-First Cloud Sync Readiness** | Weak — hard to query dirty rows, vector clocks, or conflict tombstones | Strong — indexed `sync_state`, `updated_at_utc`, `version`, outbox table in same transaction as domain write | Essential foundation for IMPULSE Feature F |
| **Migration Risk vs. Timeline** | Lowest short-term effort, highest scaling wall | Medium-high immediate churn across tests & Android NDK/SQLCipher packaging | Best balance: keep `PreferencesRepository` lightweight or migrate cleanly in a dedicated Milestone 01 data-layer foundation step with one-time Hive -> SQLite migrator |

**Concrete Recommendation:** **Execute a phased migration to Drift (SQLite) with SQLCipher encryption** as the structural foundation before building Unified Timeline, Appointments, Consultations, Recovery, and Cloud Sync:
1. Keep existing repository interfaces (`PatientRepository`, `MedicalHistoryRepository`, etc.) intact during the transition so zero Milestone 02–04 UI breaks.
2. Add Drift tables for existing entities plus upcoming IMPULSE entities (`appointments`, `consultations`, `recovery_plans`, `recovery_tasks`, `reminder_schedules`, `sync_outbox`) with proper foreign keys and composite indices `(patient_id, event_date DESC)`.
3. Implement an idempotent startup Hive-to-Drift migrator (preserving Aarav Mehta & user-created profiles), validate it with persistence tests, then retire the 12 domain Hive boxes (keeping or folding `app_preferences` into SharedPreferences/Drift).

---

## 7. UI/UX Audit

Inspected across `app_theme.dart`, `app_typography.dart`, `app_colors.dart`, `liquid_glass.dart`, `responsive.dart`, `responsive_scaffold_body.dart`, `patient_dashboard_screen.dart`, `patient_home_tab.dart`, `patient_profile_screen.dart`, `medical_history_screen.dart`, `emergency_profile_screen.dart`, `qr_scanner_screen.dart`, and `emergency_access_result_screen.dart`.

### Positive Findings
- **Consistent Design Tokens & High-Contrast Clinical Rules:** Solid high-contrast surfaces (`SurfaceCard`) are deliberately used for Medical ID, allergies, medications, and responder results, reserving `LiquidGlassContainer` (`blurSigma: 14`, reduced automatically to `0.0` when `MediaQuery.disableAnimationsOf(context)` is true) for navigation chrome and launch headers.
- **Responsive Breakpoints & Bottom-Nav Inset Handling:** `Responsive` adapts at `680dp` (tablet rail / dual-column grids) and `1024dp` (desktop `maxAdminContentWidth: 1120`). `PatientDashboardScreen` (`extendBody: true`) relies on `ResponsiveScaffoldBody` consuming Scaffold-injected bottom `MediaQuery` insets so scrollable cards clear the floating bottom nav bar cleanly.
- **Compact Mobile Header Hardening:** `ResponderDashboardScreen` (`width < 460`) and `PatientDashboardScreen` explicitly use `TextOverflow.ellipsis`, compact padding, and flexible constraints to prevent narrow-phone `RenderFlex` overflows.

### UI/UX Issues & Inconsistencies Identified

| Area | Severity | File / Observation | Impact |
| :--- | :--- | :--- | :--- |
| **Document Viewing Gap (PDFs)** | High | `lib/features/medical_history/presentation/widgets/document_preview_card.dart` | Image attachments zoom cleanly via `InteractiveViewer`, but PDFs cannot be opened or viewed inside the app or handed off to a system PDF viewer — patients uploading PDF lab reports only see a static metadata card. |
| **Imperative Navigation Inconsistency** | Medium | `lib/features/medical_history/presentation/medical_history_screen.dart:66-69`, `medications_list_screen.dart:38-45`, `prescription_detail_screen.dart` | Category lists open via `GoRouter`, while forms and prescription/report details push `MaterialPageRoute`, bypassing browser/deep-link URL state and back-stack uniformity. |
| **Form Architecture Asymmetry** | Medium | `PatientRegistrationScreen` vs. `PatientProfileEditCard` vs. Medical Forms | Registration uses a 3-step wizard; Profile edits inline (`PatientProfileEditCard`); Medical forms push full-screen forms (`Navigator.push`); Emergency contacts use modal `AlertDialog`. On small screens (`<360dp` or landscape), `AlertDialog` fields (`EmergencyContactDialog`) rely on `SingleChildScrollView` but lack dedicated keyboard-aware sheet ergonomics. |
| **Oversized Presentation Files** | Medium | `patient_profile_screen.dart` (800L), `patient_home_tab.dart` (760L), `emergency_profile_screen.dart` (696L), `patient_registration_screen.dart` (675L), `admin_dashboard_screen.dart` (645L), `emergency_access_result_screen.dart` (598L) | Large monolithic UI files mix multiple sub-sections, dialogs, and presentation formatting, increasing regression risk when adding timeline/recovery/appointment sections. |
| **Custom `material_ui` / `cupertino_ui` Packages** | Low/Medium | `pubspec.yaml` imports `material_ui: ^1.1.0` & `cupertino_ui: ^1.1.7` instead of `package:flutter/material.dart` / `cupertino.dart` | Adds non-standard SDK wrapper dependencies (`material_ui`/`cupertino_ui`) across UI imports; verify long-term upgrade compatibility before Flutter SDK bumps. |
| **Missing Global Empty-Search & Cross-Category Browse** | Low | `conditions_list_screen.dart`, `allergies_list_screen.dart`, `surgeries_list_screen.dart`, `prescriptions_list_screen.dart`, `diagnostic_reports_list_screen.dart` | No search bar or date-range filter exists for patients with large histories (unlike `AdminDashboardScreen`, which includes `_searchController`). |
| **Accessibility Audit Coverage** | Medium | Tested widgets vs. physical device | High contrast and `disableAnimationsOf` are implemented, but explicit `Semantics` labels, minimum `48×48dp` target verification across all icon buttons/chips, and `textScaler >= 1.5x` overflow tests exist only partially (`redesign_ui_test.dart`). |

---

## 8. Security & Healthcare Data Audit

| Security Domain | Current Implementation | Classification | Risk / Gap |
| :--- | :--- | :--- | :--- |
| **Authentication & App Access Control** | `PatientAuthScreen` & `ResponderAuthScreen` let any device user pick any profile or register freely. Zero PIN, passcode, OTP, password, or biometric gate exists. | **SIMULATED** | Anyone with physical access to an unlocked phone can view/edit/delete all patient profiles and toggle emergency permissions. Must never be presented as production authentication. |
| **Responder Credential Verification** | `ResponderProfile` seeded in `responders` (`SampleSeedData`); `AdminDashboardScreen` toggles `pending` / `approved` / `rejected` locally with zero license/NMC/ABDM verification. | **SIMULATED** | Explicitly a local prototype simulation; no cryptographic credential proof or registry check. |
| **QR Payload Privacy** | QR encodes strictly `HTY-EMG-XXXX-XXXX-XXXX` (`Random.secure()`). Zero PII or medical facts inside QR data. | **IMPLEMENTED** | Meets privacy-by-design goal for QR scanning. |
| **Emergency Permission Enforcement** | `EmergencyAccessService` enforces 7 checks outside UI widgets before producing `PermittedEmergencySnapshot`. Disabled QR or unchecked categories deny access and withhold medical payloads. | **IMPLEMENTED** | Strong prototype authorization logic, though local-only; client tampering cannot be prevented without a remote backend. |
| **Local Data Protection (At Rest)** | Plaintext `Hive CE` boxes (`hitaayus_db/*.hive`) + unencrypted files (`hitaayus_documents/`, `hitaayus_avatars/`). `AndroidManifest.xml` has default Android backup behavior unless overridden (`allowBackup` not explicitly `false`). | **PARTIALLY IMPLEMENTED / GAP** | Sensitive PHI and PDF/image reports are unencrypted on device storage and potentially eligible for ADB/cloud device backup unless `allowBackup="false"` and SQLCipher/file encryption are enabled. |
| **Audit Logging** | `AuditLogRepository` writes granted & denied `EmergencyAccessLog` entries without embedding PHI. Scanner enforces 2s duplicate cooldown. | **IMPLEMENTED (Local Demo)** | Only responder-QR events are logged; patient record mutations (edits/deletes/permission changes) and consultation views are not audit-logged. |
| **Data Deletion & Retention** | Deleting a patient removes all 6 medical categories, managed attachment files, contacts, permissions, active tokens, and avatar (`PatientsNotifier.deletePatient`), keeping historical audit rows. | **IMPLEMENTED** | Well-isolated cascade. One minor leak: cancelled registration leaves `reg_temp_*` avatar files in `hitaayus_avatars/`. |
| **ABDM / Hospital Integration** | None anywhere in `lib/`, `pubspec.yaml`, or `android/`. | **NOT IMPLEMENTED** | Zero ABHA/ABDM APIs, FHIR parsers, or hospital EHR integrations exist. |

---

## 9. Test Results

Verified directly during this audit by executing static analysis and the complete test suite on the clean, unmodified codebase:

```text
Command: flutter analyze
Result:  No issues found! (ran in 1.5s)

Command: NO_PROXY=127.0.0.1,localhost no_proxy=127.0.0.1,localhost flutter test
Result:  00:06 +18: All tests passed!
```

### Existing Test Inventory (`9` Files, `18` Passed, `0` Skipped, `0` Failed)

| Test File | Coverage Focus | Status |
| :--- | :--- | :--- |
| `test/widget_test.dart` | Splash/bootstrap initialization and basic app launch smoke check | **Passed** |
| `test/hive_database_service_test.dart` | Hive initialization, demo seed idempotency, persistence across restarts | **Passed** |
| `test/patient_flow_widget_test.dart` | Registration validation, multi-profile creation, switching, editing, contact CRUD, deletion | **Passed** |
| `test/medical_history_repository_test.dart` | Patient isolation, CRUD, chronological sorting, attachment cleanup, Hive restart persistence | **Passed** |
| `test/medical_history_widget_test.dart` | Medical History dashboard, 6-category CRUD UI, medication filters, isolation | **Passed** |
| `test/emergency_access_service_test.dart` | `IdGenerator` token uniqueness/format, permission validation, revoked/unknown token & unverified responder denial | **Passed** |
| `test/emergency_flow_widget_test.dart` | End-to-end Emergency QR display, permission restriction, fake scanner input, responder denial/grant, revocation, admin audit | **Passed** |
| `test/full_integration_audit_test.dart` | Cross-module Onboarding → Patient Reg → Medical History → Permissions → QR → Responder → Admin → Cleanup | **Passed** |
| `test/redesign_ui_test.dart` | Light/dark theme, adaptive layouts, overflow regression checks | **Passed** |

### Missing Test Coverage Gaps

1. **Physical Camera & Permission Flows (`mobile_scanner`):** Widget tests override `scannerCameraWidgetBuilderProvider` with a fake camera widget; live Android/iOS camera permissions, malformed physical QR lighting edge cases, and torch toggle are untested automatically (`NEEDS VERIFICATION`).
2. **Real `file_picker` / `image_picker` Platform Channels:** Tests inject synthetic files into temp paths rather than exercising native Android 14 scoped storage / SAF pickers (`NEEDS VERIFICATION`).
3. **Font / Accessibility Scaling Matrix (`1.3x`–`2.0x`) & Landscape/Foldable Sizes:** Limited coverage across multi-step registration and medical forms under large accessibility font scaling.
4. **Corrupted Storage / Partial-Write Recovery:** No unit tests simulate corrupt `Map` entries in Hive boxes or missing disk directories (`AppDocs` unavailable).
5. **Cancelled Registration File Cleanup:** No test verifies cleanup of `reg_temp_*` avatars when user exits registration without saving.

---

## 10. Build and Android Compatibility Assessment

Inspected directly from `pubspec.yaml`, `android/app/build.gradle.kts`, `android/build.gradle.kts`, `android/settings.gradle.kts`, `android/gradle/wrapper/gradle-wrapper.properties`, and `android/app/src/main/AndroidManifest.xml`:

| Configuration Item | Verified Value / State | Assessment |
| :--- | :--- | :--- |
| **Application ID & Version** | `com.hitaayus.hitaayus`, `versionCode = 1`, `versionName = 1.0.0` | Configured cleanly for prototype. |
| **Dart SDK Constraint** | `^3.14.0` (`pubspec.yaml`) | Modern SDK baseline. |
| **Gradle & AGP Toolchain** | Gradle `9.5.0`, AGP `9.3.1`, Kotlin `2.4.20` | Very recent toolchain; aligned cleanly across `settings.gradle.kts`. |
| **Android SDK Levels** | `compileSdk = 36`, `targetSdk = flutter.targetSdkVersion` (`36`), `minSdk = flutter.minSdkVersion` (`24`) | Meets Android 14+ & Play Store API 36 requirements. |
| **Subproject `compileSdk` Override** | `android/build.gradle.kts` forces `compileSdk = 36` on `com.android.library` subprojects (added to resolve `:file_picker` at android-34 vs `:flutter_plugin_android_lifecycle` requiring 36) | Effective workaround; monitor when upgrading `file_picker` past `8.3.7`. |
| **Permissions Declared** | `<uses-permission android:name="android.permission.CAMERA" />` (`AndroidManifest.xml`) | Minimal and appropriate for `mobile_scanner`. *(Note: Local notification / reminder features later will require `POST_NOTIFICATIONS` on Android 13+ and exact alarm decisions.)* |
| **Release Signing Status** | `signingConfig = signingConfigs.getByName("debug")` inside `buildTypes.release` | Suitable **only for local APK testing**; not distribution-signed (requires release keystore before store or external pilot distribution). |
| **Android Backup & ProGuard/R8** | Default manifest settings; no custom `allowBackup="false"` attribute inspected in `AndroidManifest.xml` | Should explicitly set `android:allowBackup="false"` and verify R8 keep rules if adding SQLCipher / WorkManager / Firebase later. |
| **Physical Device Status** | Prior session fixes targeted narrow mobile overflow & release APK on `OPPO CPH2455` (Android 14) | Physical camera QR scanning, runtime camera prompt, and document picker behavior on-device still require manual runtime sign-off (**NEEDS VERIFICATION**). |

---

## 11. Missing Functionality (Relative to IMPULSE Target Patient Application)

### Readiness Matrix for Planned IMPULSE Features (A–G)

| Feature | Existing Reusable Assets | Missing Models / Repos / Services / Screens | Integrations & Dependencies Needed | Risks & Complexity |
| :--- | :--- | :--- | :--- | :--- |
| **A. Personalised Patient Dashboard** | `PatientHomeTab` (5-section structure), `activePatientProvider`, `medicalHistorySummaryForPatientProvider`, `SurfaceCard`, `SectionHeader`, `StatusPill` | **Models:** Patient care/risk goal prefs, dismissed/unread alert state.<br>**Screens:** Today's Care / Upcoming Schedule card, Pending Recovery Tasks widget, Notification center drawer/route. | Links with Features B, C, E. Optional local notification badge provider. | **Low–Medium Complexity.** Main risk: overcrowding Apple-minimal Home if too many widgets are stacked without progressive disclosure. |
| **B. Unified Chronological Health Timeline** | All 6 `MedicalHistoryRepository` models (`createdAt`, `diagnosedDate`, `performedDate`, `prescribedDate`, `reportedDate`, `startDate`), `_RecentActivityCard` sorting pattern in `PatientHomeTab` | **Domain:** Unified `TimelineEvent` projection/union wrapper + filter spec (date range, category, search query).<br>**Repo/Service:** Cross-entity query/pagination.<br>**Screens:** `HealthTimelineScreen`, filter chips, detail router. | Aggregates Conditions, Allergies, Medications, Surgeries, Prescriptions, Reports + future Consultations (D) & Recovery milestones (E). | **Medium Complexity.** Hive's lack of SQL `UNION`/index queries will make multi-thousand-record timelines sluggish; benefits strongly from Drift/SQLite. |
| **C. Appointment Booking & Management** | `PatientProfile`, `ClinicalOptions`, `InputValidators`, `DateFormatter`, `ResponsiveScaffoldBody` | **Models:** `AppointmentRecord` (facility, clinician, specialty, slot/date, type, status, notes, `patientId`, sync fields).<br>**Repo:** `AppointmentRepository`.<br>**Screens:** `AppointmentsListScreen`, `BookAppointmentScreen`, `AppointmentDetailScreen`. | Optional local calendar/reminder scheduling (`flutter_local_notifications`); future backend clinic/slot sync API (Feature F). | **Medium Complexity.** Risk of implying live hospital slot booking—prototype/offline booking requests must clearly distinguish requested vs. confirmed status. |
| **D. Consultation Records** | `PrescriptionRecord`, `DiagnosticReport`, `DocumentStorageService`, `DocumentPreviewCard`, `MedicalHistoryRepository` | **Models:** `ConsultationRecord` (visit date, doctor, facility, chief complaint, clinical summary, vitals snapshot, linked prescription/report/appointment IDs).<br>**Repo:** `ConsultationRepository`.<br>**Screens:** `ConsultationsListScreen`, `ConsultationDetailScreen`, `ConsultationFormScreen`. | Bridges Appointments (C) → Medical History (Rx/Reports) → Post-Consultation Recovery (E). Requires relational FK or link arrays. | **Medium–High Complexity.** Needs clean PDF/document attachment viewer (`pdfrx` or `open_filex`) and relational linkage without duplicating prescriptions. |
| **E. Post-Consultation Recovery** *(Summary, Medication Support, Instructions, Checklist, Reminders, Recovery History)* | `Medication` model & `MedicationsListScreen`, `ConditionStatus` chips, `AppEmptyState`, `StatusPill`, `SurfaceCard` | **Models:** `RecoveryPlan` (linked `consultationId`), `RecoveryInstruction`, `RecoveryTask` / `ChecklistItem`, `MedicationAdherenceLog`, `FollowUpReminder`.<br>**Services:** `ReminderSchedulerService` (local OS notifications + snooze/mark-taken).<br>**Screens:** `RecoveryDashboardScreen`, daily interactive checklist, adherence log, `RecoveryHistoryScreen`. | `flutter_local_notifications`, `timezone` (+ Android 13+ `POST_NOTIFICATIONS` permission & Android exact/inexact alarm handling). Links `Medication` records to schedule slots. | **High Complexity.** Notification reliability across OEM battery savers (OPPO/ColorOS, MIUI), missed-dose semantics, and avoiding unintended clinical medical advice disclaimers. |
| **F. Full Offline-First Operation with Cloud Sync** | Clean repository abstractions (`PatientRepository`, `MedicalHistoryRepository`, `EmergencyRepository`), UUID-style string IDs, `createdAt`/`updatedAt` timestamps on records | **Data Layer:** Drift/SQLite + SQLCipher encrypted DB, `SyncOutboxItem` queue (`entityType`, `entityId`, `operation`, `payload`, `retryCount`, `syncedAt`), `SyncMetadata` (`version`, `isDeleted` tombstone).<br>**Services:** `ConnectivityMonitor`, `SyncEngine`, conflict resolver, real Auth/Token session service, secure remote REST/GraphQL API client. | `drift`, `sqlite3_flutter_libs` / `sqlcipher_flutter_libs`, `flutter_secure_storage`, `dio`/`http`, `connectivity_plus`, backend API (out of current scope). | **Very High Complexity.** Biggest architectural shift: requires key management, last-write-wins vs. field merge rules for clinical records, and secure file/attachment blob upload retry. |
| **G. Emergency Medical ID Refinement** | `EmergencyProfileScreen`, `EmergencyAccessService`, `EmergencyPermission`, `PermittedEmergencySnapshot`, `PatientAccessHistoryScreen`, `EmergencyAccessResultScreen` | **Enhancements:** In-place PDF/wallet card export, optional PIN/biometric gate to view/edit sensitive permissions, emergency ICE lock-screen widget / quick-share view, explicit "Never documented vs. None reported" allergy distinction UI, inclusion of critical active consultation recovery flags (if permitted). | Optional `local_auth` for permission edits, `share_plus` / `printing` for printable Medical ID card, updates to `EmergencyPermission` flags. | **Low–Medium Complexity.** Zero compromise on current opaque QR-token rule: QR must still contain only the token reference. |

---

## 12. Technical Debt

Verified exact locations and concrete debt items across the codebase:

1. **Untyped Hive Maps & Linear Scans (`lib/data/repositories/*.dart`):** Every query iterates `box.values` (`_readByPatient`, `getPatientByHitaayusId`, `getPatientByEmergencyToken`, `getContactsForPatient`, `getTokensForPatient`). No indexing or pagination exists.
2. **Oversized Presentation Files (`>500 LOC`):**
   - `lib/features/patient/presentation/patient_profile_screen.dart` (**800 lines**)
   - `lib/features/patient/presentation/widgets/patient_home_tab.dart` (**760 lines**)
   - `lib/features/emergency/presentation/emergency_profile_screen.dart` (**696 lines**)
   - `lib/features/patient/presentation/patient_registration_screen.dart` (**675 lines**)
   - `lib/features/admin/presentation/admin_dashboard_screen.dart` (**645 lines**)
   - `lib/features/responder/presentation/emergency_access_result_screen.dart` (**598 lines**)
   Decomposing these into focused section widgets and view-models/controllers will significantly improve testability before IMPULSE Milestones 01–04.
3. **Orphan `reg_temp` Avatar File Leak (`lib/features/patient/presentation/patient_registration_screen.dart:77-100`):** Selecting a photo during registration writes `reg_temp_<timestamp>.<ext>` before registration completes; cancelling/navigating back leaves orphan image files on disk.
4. **Silent Exception Swallowing (`catch (_)`):** Unlogged `catch (_)` blocks appear in `DocumentStorageService`, `ProfilePhotoService`, `PatientAvatar`, `DocumentPreviewCard`, and `QrScannerScreen`, obscuring real I/O, permission, or decoder failures.
5. **Dual Navigation Paradigm:** `GoRouter` handles top-level routes while `Navigator.of(context).push(MaterialPageRoute(...))` pushes all 6 medical forms and 2 document detail screens, preventing unified deep linking and centralized route transition logging.
6. **Non-Transactional Multi-Box Registration & Deletion:** `PatientsNotifier.registerPatient` (`lib/core/services/app_providers.dart`) performs 5 sequential async writes without rollback on partial failure.
7. **PDF Preview Fallback Gap (`DocumentPreviewCard`):** Prescription/Diagnostic PDFs display only filename/size badges without interactive preview or external open support.
8. **Missing `const`/Dead Code Cleanup & Directory Hygiene:** `lib/.DS_Store` exists in the source tree; legacy `lib/core/widgets/placeholder_feature_screen.dart` (`150` lines) is unused by any route.

---

## 13. Recommended Architecture (IMPULSE Patient Evolution)

To scale cleanly from a local competition prototype to an offline-first, recovery-capable healthcare platform while preserving working Milestones 01–04:

```text
┌─────────────────────────────────────────────────────────────────────────┐
│ Presentation Layer (GoRouter Unified + Focused Feature Views <300 LOC)  │
│  • Patient Tabs: Home (Personalized), Timeline, History, Care/Recovery  │
│  • Shared Modules: Consultations, Appointments, Medical ID, Profile     │
└───────────────────────────────┬─────────────────────────────────────────┘
                                │ watches AsyncNotifiers / Streams
┌───────────────────────────────▼─────────────────────────────────────────┐
│ Domain & Application Services                                           │
│  • EmergencyAccessService (opaque token + policy gate — unchanged)      │
│  • TimelineAggregatorService (unified chronological query + filters)    │
│  • RecoveryReminderService (checklists, adherence, OS notifications)    │
│  • SyncCoordinator (outbox flush, delta pull, clinical conflict rules)  │
└───────────────────────────────┬─────────────────────────────────────────┘
                                │ repository interfaces
┌───────────────────────────────▼─────────────────────────────────────────┐
│ Encrypted Local-First Persistence (Drift + SQLCipher + Secure Keystore) │
│  • Relational tables + foreign keys + composite indices (patient, date) │
│  • SyncOutbox & Tombstone metadata in same ACID write transaction       │
│  • Encrypted/scoped file store for PDFs, prescriptions & diagnostic scans│
└─────────────────────────────────────────────────────────────────────────┘
```

### Architectural Principles for Next Milestones
1. **Unify Navigation under `GoRouter`:** Convert medical forms and detail screens to typed sub-routes (`StatefulShellRoute` or nested patient sub-routes) and add lightweight role/session guard checks.
2. **Introduce Drift + SQLCipher Behind Existing Repository Contracts:** Keep `PatientRepository`, `MedicalHistoryRepository`, and `EmergencyRepository` method signatures compatible while introducing `.watch*()` streams and relational tables for Consultations, Appointments, and Recovery.
3. **Treat Sync as an Explicit Outbox Concern:** Every local mutation writes both the domain row and a `sync_outbox` record inside one Drift transaction, guaranteeing offline-first reliability without UI changes.

---

## 14. Feature Dependency Map

```text
[IMPULSE-M1: Storage, Security & Core Hygiene]
  ├─► Drift + SQLCipher + Keystore + reg_temp/catch-logging fixes + PDF viewer
  │
  ├──► [IMPULSE-M2: Unified Health Timeline (B) & Search/Filters]
  │       ▲ (aggregates records from existing 6 categories)
  │       │
  ├──► [IMPULSE-M3: Appointments (C) & Consultation Records (D)]
  │       ├──► Links to Prescriptions, Diagnostic Reports, Conditions
  │       └──► Feeds events into Unified Timeline (B)
  │
  │             │
  │             ▼ (consultation outputs generate recovery plans)
  ├──► [IMPULSE-M4: Post-Consultation Recovery & Medication Support (E)]
  │       ├──► Checklist, Instructions, Recovery History, Local Reminders
  │       └──► Feeds Daily Focus & Alerts into Personalized Patient Home (A)
  │
  ├──► [IMPULSE-M5: Emergency Medical ID Refinement (G) & Biometric Privacy Lock]
  │       └──► Uses Patient Lock / Improved Print-PDF Export / Clear "None vs Unrecorded" cues
  │
  └──► [IMPULSE-M6: Offline-First Sync Engine & Cloud Adapter (F)]
          └──► Depends on stable relational schema + outbox + tombstone IDs from M1–M4
```

---

## 15. Implementation Roadmap

*(Sequence proposed for post-audit approval; no implementation has started in Milestone 00.)*

### Phase 1 — Foundation Hardening & Data Upgrade (Recommended Milestone 01)
- Fix `reg_temp` avatar orphan leak, structured error logging, and route consistency under `GoRouter`.
- Add PDF preview/open capability (`DocumentPreviewCard`) and keyword search across medical history categories.
- Introduce **Drift + SQLCipher** behind existing repository interfaces with an idempotent Hive-to-Drift one-time migrator and full regression verification.

### Phase 2 — Unified Timeline, Appointments & Consultation Records
- Implement **Unified Chronological Health Timeline** (filterable by date range, category, and search query).
- Build **Appointments** (upcoming/past, clinic/doctor metadata, reschedule/cancel) and **Consultation Records** (visit notes, vitals snapshot, linked prescriptions/reports).

### Phase 3 — Post-Consultation Recovery & Personalized Patient Home
- Build **Recovery Plans** tied to consultations: care instructions, interactive daily **Recovery Checklist**, **Medication Support / Adherence Log**, **Recovery History**, and device-local **Follow-up Reminders**.
- Upgrade **Patient Home** with adaptive Today's Recovery & Next Appointment cards plus an explicit Notification/Reminder inbox.

### Phase 4 — Emergency Medical ID Refinements & Offline-First Sync Readiness
- Add optional local PIN/biometric gate (`local_auth`) before editing emergency permissions or viewing sensitive records.
- Refine Emergency Medical ID ("Known None" vs. "Not Recorded" clarity, printable emergency summary PDF).
- Build **Offline-First Sync Outbox & Conflict Resolution Service** with connectivity status indicators and pluggable cloud sync adapter.

---

## 16. Risks and Recommendations

| Risk | Likelihood | Impact | Mitigation Recommendation |
| :--- | :--- | :--- | :--- |
| **Plaintext PHI on Demo/Judge Devices** | High | High | Treat as demonstration-only until Drift + SQLCipher + `android:allowBackup="false"` + optional device lock are implemented in Phase 1. |
| **Data-Model Churn Before Sync Architecture** | Medium | High | Define UUID IDs, UTC `updatedAt`, `version`, and soft-delete (`deletedAt`) columns during the Drift schema design so Cloud Sync attaches cleanly later. |
| **Notification / Reminder Unreliability on OEM Android (ColorOS/OPPO)** | High | Medium | Clearly document OS battery-optimization constraints, provide an in-app Checklist & Today view as primary truth, and test scheduled reminders directly on the OPPO `CPH2455` device. |
| **Scope Creep Between Prototype & Production Claims** | Medium | High | Preserve explicit prototype disclaimers wherever auth, responder registry, clinic slots, or cloud sync remain simulated; **never claim live ABDM or hospital EHR connectivity** until real APIs are built and audited. |
| **Large Monolithic Screens Slowing Iteration** | Medium | Medium | Refactor `patient_profile_screen.dart` (800L) and `patient_home_tab.dart` (760L) incrementally when extending those views rather than adding more sections inline. |
| **Camera / File-Picker Regression Across Android Versions** | Low | High | Add a pre-demo physical-device QA checklist covering `mobile_scanner` QR decode, torch toggle, `file_picker` PDF import, and `image_picker` gallery/camera paths on `OPPO CPH2455`. |

---

*End of Milestone 00 Audit Report. Awaiting user review and approval before beginning Milestone 01.*
