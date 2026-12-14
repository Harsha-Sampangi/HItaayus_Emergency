# Hitaayus Architecture

## 1. Architectural Pattern

Hitaayus uses a **feature-first modular architecture** layered cleanly into presentation (`features/`), domain services (`EmergencyAccessService`), state & navigation (`app/`, `core/services/`), reusable UI (`shared/`), and persistence (`data/`).

```text
UI (Patient / Responder / Admin Screens)
        │ watches / invokes
        ▼
Riverpod Controllers & Services (app_providers.dart, emergency_providers.dart)
        │ enforces policy via
        ▼
EmergencyAccessService (lib/features/emergency/application/emergency_access_service.dart)
        │ depends on patient-scoped abstractions
        ▼
Repository & Storage Interfaces (data/repositories/, core/services/)
        │ implemented by
        ▼
Hive CE & App Documents Storage (data/local/, path_provider)
```

### Key Security & Privacy Principles

1. **Opaque Token-Only QR Payloads:** `IdGenerator.generateEmergencyTokenId` creates cryptographically random tokens (`HTY-EMG-XXXX-XXXX-XXXX`) checked against both active and historical `EmergencyTokenRecord` entries. QR payloads never store patient names, blood groups, allergies, conditions, medications, or contacts, and tokens are never treated as authentication credentials.
2. **Centralized Access Enforcement (`EmergencyAccessService`):** All QR scans and manual token lookups route through `EmergencyAccessService.evaluateAndLogAccess`, which enforces in sequence:
   - Responder profile exists and has `ResponderVerificationStatus.approved`
   - Token matches `^HTY-EMG-[A-Z0-9-]{6,32}$`
   - `EmergencyTokenRecord` exists and `isActive == true` (not revoked)
   - `PatientProfile` exists and matches `tokenRecord.patientId`
   - `EmergencyPermission.isQrAccessEnabled == true` and at least one requested category is permitted
   - Constructs a `PermittedEmergencySnapshot` containing **only** permitted categories—restricted fields are never fetched or passed to the UI.
3. **Token Revocation & Regeneration:** Revoking a token marks its `EmergencyTokenRecord` inactive (`isActive = false`, `revokedAt = now`) and clears `PatientProfile.emergencyTokenId`. Regeneration creates a new token only after explicit user confirmation while preserving historical audit logs and medical history. Deleting a patient revokes all associated tokens and deletes active permissions while keeping audit history.
4. **Mandatory Audit Logging:** Both granted and denied attempts write an `EmergencyAccessLog` (`id`, `patientId`, `responderId`, `responderName`, `tokenReference`, `accessMethod`, `wasGranted`, `denialReason`, `categoriesRequested`, `categoriesGranted`, `accessedAt`) without copying patient medical records into the log. `QrScannerScreen` enforces a 2-second duplicate-scan cooldown so consecutive camera frames do not create duplicate log rows.
5. **Simulated Responder Verification:** Demo responders (`Approved`, `Pending Verification`, `Rejected`, plus newly created pending demo accounts) are stored in `responders` and reviewed in `AdminDashboardScreen`. Verification is explicitly labeled as a local prototype simulation.

## 2. Local Data Strategy (Hive CE)

`HiveDatabaseService` initializes Hive CE under `hitaayus_db` via `Hive.initFlutter(AppConstants.hiveSubDirectory)` and opens 13 boxes (`app_preferences`, `patients`, `medical_conditions`, `allergies`, `medications`, `surgeries`, `prescriptions`, `diagnostic_reports`, `emergency_contacts`, `emergency_permissions`, `emergency_tokens`, `responders`, `audit_logs`).

On startup, idempotent non-destructive helpers (`_ensureDemoRespondersSeeded`, `_ensureExistingTokensIndexed`) upgrade existing local Milestone 01–03 databases cleanly without resetting user-created profiles, revocations, or permissions.

## 3. Navigation Architecture (GoRouter)

| Route | Screen | Milestone Status |
| :--- | :--- | :--- |
| `/` | `SplashScreen` | Implemented |
| `/onboarding` | `OnboardingScreen` | Implemented |
| `/role-selection` | `RoleSelectionScreen` | Implemented |
| `/auth/patient` | `PatientAuthScreen` | Implemented |
| `/patient` | `PatientDashboardScreen` | Implemented |
| `/patient/register` | `PatientRegistrationScreen` | Implemented |
| `/patient/profile` | `PatientProfileScreen` | Implemented |
| `/patient/medical-history` (+ 6 category sub-routes) | Medical History module | Implemented |
| `/patient/emergency-profile` | `EmergencyProfileScreen` | Implemented |
| `/patient/emergency-profile/permissions` | `EmergencyPermissionsScreen` | Implemented |
| `/patient/emergency-profile/history` | `PatientAccessHistoryScreen` | Implemented |
| `/responder/auth` | `ResponderAuthScreen` | Implemented |
| `/responder` | `ResponderDashboardScreen` | Implemented |
| `/responder/scanner` | `QrScannerScreen` | Implemented |
| `/responder/access-result` | `EmergencyAccessResultScreen` | Implemented |
| `/admin` | `AdminDashboardScreen` | Implemented |
