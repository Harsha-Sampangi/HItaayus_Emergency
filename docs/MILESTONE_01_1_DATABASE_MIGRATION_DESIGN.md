# Hitaayus — Milestone 01.1: Database Migration Design & Security Architecture

> **Milestone Nature:** Strictly READ-ONLY Architecture & Security Design Specification for the IMPULSE National Finals preparation. Zero source files, packages, tests, build configs, or Hive boxes were modified during Milestone 01.1.

**Repository:** `/Users/harsha/HItaayus_Emergency`  
**Preceding Audit:** `docs/IMPULSE_PATIENT_APPLICATION_AUDIT.md` (Milestone 00)  
**Verified Toolchain Snapshot:** Flutter `3.50.1` • Dart `3.14.0` • macOS Apple Silicon (`macos_arm64`) • AGP `9.3.1` • Gradle `9.5.0` • Kotlin `2.4.20` • Android `compileSdk = 36`, `targetSdk = 36`, `minSdk = 24` • Local NDK `28.2.13676358`, CMake `3.22.1` • Target Device `OPPO CPH2455` (Android 14)

---

## 1. Executive Recommendation

### 1.1 Comparative Technical Decision: Drift + SQLite + `sqlite3mc` vs. Encrypted Hive CE

| Evaluation Criterion | Option A (Recommended): **Drift + SQLite (`sqlite3` + `sqlite3mc` hook) + AES-GCM File Store** | Option B (Short-Term Alternative): **Retain Hive CE + `HiveAesCipher` + AES-GCM File Store** |
| :--- | :--- | :--- |
| **Encryption Strength (DB)** | Full-file page-level authenticated encryption via `SQLite3MultipleCiphers` (ChaCha20-Poly1305 default or SQLCipher AES-256-CBC+HMAC-SHA512), encrypting schemas, indices, table names, and row values. | `HiveAesCipher` uses AES-256-CBC with PKCS7 padding (**values only**; box keys and structural framing remain unencrypted and unauthenticated against ciphertext tampering). |
| **Relational Integrity & Indexing** | Native `PRAGMA foreign_keys = ON`, `UNIQUE` constraints, composite indices `(patient_id, event_date DESC)`, ACID transactions across all entities. | Zero foreign keys, zero secondary indices (`$O(N)$` full-box scans on every read in `HivePatientRepository` and `HiveMedicalHistoryRepository`), zero multi-box transactions. |
| **IMPULSE Finals Feature Readiness** | Directly unlocks Unified Chronological Timeline (`UNION`/indexed sorts), Appointments, Consultation-to-Recovery plans, Adherence tracking, and later sync outboxes without another rewrite. | Forces bespoke in-memory joins across 15+ boxes in Dart; unsustainable once consultations, checklists, and timelines scale. |
| **Toolchain & Compatibility** | Modern `drift ^2.36.0` + `sqlite3 ^3.9.2` use Dart Build Hooks (`source: sqlite3mc`), replacing deprecated `sqlcipher_flutter_libs (0.7.0+eol)`. Requires **M01.2 build spike verification** under AGP `9.3.1` / `android.newDsl=false` / NDK `28.2.13676358`. | Pure Dart/Flutter FFI-free binary storage (`hive_ce ^2.19.3` already installed); zero C/NDK build risk. |
| **Time & Delivery Risk** | Moderate (requires codegen, Drift schema, and Hive-to-Drift migrator across ~5 small checkpoints). | Low short-term risk, high technical-debt cost immediately after M01. |

### 1.2 Primary Recommendation & Contingency Gate

1. **Adopt Option A (Drift + `sqlite3` `sqlite3mc` + Android Keystore via `flutter_secure_storage` + `cryptography` AES-256-GCM file encryption)** as the local data foundation for Milestone 01.
2. **Enforce a Fail-Fast M01.2 Toolchain Gate (Day 1 Checkpoint):** Because `sqlite3 ^3.9.2` with `source: sqlite3mc` relies on Dart Native Assets Build Hooks (compiling C via local NDK `28.2.13676358` for Android and host Clang for macOS `flutter test`), M01.2 must compile and pass a smoke test **both on `flutter test` (`macos_arm64`) and release APK on `OPPO CPH2455`** before implementing repository rewrites.
3. **Contingency Fallback:** Only if M01.2 proves an upstream native-assets build blocker in Flutter `3.50.1` + AGP `9.3.1` (`android.newDsl=false`) that cannot be resolved cleanly within 1–2 days before the IMPULSE National Finals freeze, fall back cleanly behind the existing repository abstractions to **Drift (standard `sqlite3` unencrypted + field-level application encryption on sensitive columns)** OR **Option B (`HiveAesCipher` + `flutter_secure_storage` + AES-256-GCM attachments)** while keeping attachment encryption mandatory.

---

## 2. Existing Architecture Assessment

### 2.1 Current Data Flow (Verified from `lib/`)

1. **Startup & Lazy Initialization (`lib/main.dart`, `lib/core/services/app_providers.dart`):**
   - `main()` calls `ProviderScope(child: HitaayusApp())` without awaiting DB startup.
   - `SplashScreen` watches `appBootstrapProvider`, which calls `HiveDatabaseService.initialize()`.
   - `HiveDatabaseService.initialize()` opens `app_preferences` (`Box<dynamic>`) and all 12 domain boxes (`Box<Map<dynamic, dynamic>>`), then executes idempotent seeders (`_seedIfNeeded`, `_ensureDemoRespondersSeeded`, `_ensureExistingTokensIndexed`).
2. **State & Mutation Pipeline:**
   - Presentation widgets watch Riverpod providers (`patientsProvider`, `activePatientProvider`, `conditionsForPatientProvider`, `emergencyPermissionForPatientProvider`, etc.).
   - Mutations invoke notifiers/actions (`PatientsNotifier`, `MedicalHistoryActions`, `EmergencyActions`, `EmergencyContactsActions`), which write sequentially to Hive repositories and invalidate family providers.
3. **Emergency Policy Gate (`lib/features/emergency/application/emergency_access_service.dart`):**
   - `QrScannerScreen` (`mobile_scanner` or manual token field) passes `rawPayload` -> `EmergencyActions.submitAccessAttempt` -> `EmergencyAccessService.evaluateAndLogAccess`.
   - Service validates responder existence, `ResponderVerificationStatus.approved`, token regex `^HTY-EMG-[A-Z0-9-]{6,32}$`, active non-revoked token record, patient existence, `EmergencyPermission.isQrAccessEnabled`, and category permissions, writing an `EmergencyAccessLog` on both grant and denial.

### 2.2 Current Database Structure (`HiveBoxes` — 13 Boxes)

Verified in `lib/data/local/hive_boxes.dart` and `lib/data/local/hive_database_service.dart`:

- **Storage Engine:** `hive_ce` (`^2.19.3`) initialized under `<ApplicationDocumentsDirectory>/hitaayus_db`. **Zero `TypeAdapter`s** are registered; every record is serialized via `.toMap()` into `Map<dynamic, dynamic>` and parsed via `.fromMap()`. **Zero `HiveAesCipher`** encryption is applied.
- **Boxes (`1` Preferences + `12` Record Boxes):**
  1. `app_preferences`: `has_seeded_demo_data`, `has_seeded_responders_v2`, `selected_role_id`, `active_patient_id`, `active_responder_id`, `onboarding_completed`, `theme_mode`.
  2. `patients`: keyed by `patient.id`.
  3. `medical_conditions`: keyed by `condition.id`.
  4. `allergies`: keyed by `allergy.id`.
  5. `medications`: keyed by `medication.id`.
  6. `surgeries`: keyed by `surgery.id`.
  7. `prescriptions`: keyed by `prescription.id` (stores plaintext `localFilePath`, `attachmentName`, `attachmentType`).
  8. `diagnostic_reports`: keyed by `report.id` (stores plaintext `localFilePath`, `attachmentName`, `attachmentType`).
  9. `emergency_contacts`: keyed by `contact.id`.
  10. `emergency_permissions`: keyed by `patientId` (1:1 per patient).
  11. `emergency_tokens`: keyed by `tokenId` (`HTY-EMG-...`).
  12. `responders`: keyed by `responder.id`.
  13. `audit_logs`: keyed by `log.id` (retains `patientId` even after patient deletion).

### 2.3 Entity Relationships

```text
Responders (responders.id)
   └──── 1:N (responderId) ────► EmergencyAccessLogs (audit_logs.id)
                                      ▲
                                      │ N:1 logical ref (preserved after patient delete)
Patients (patients.id) ───────────────┘
   ├── 1:N ──► MedicalConditions, Allergies, Medications, Surgeries
   ├── 1:N ──► Prescriptions ──(0..1 file)──► hitaayus_documents/<patient>/prescriptions/
   ├── 1:N ──► DiagnosticReports ──(0..1 file)──► hitaayus_documents/<patient>/reports/
   ├── 1:N ──► EmergencyContacts
   ├── 1:1 ──► EmergencyPermissions (PK = patientId)
   ├── 1:N ──► EmergencyTokens (1 active, N revoked)
   └── 0..1 file ──► hitaayus_avatars/<patientId>_<ts>.<ext>
```

### 2.4 Existing Repository Boundaries & Workflows Verified

- **Interfaces (`lib/data/repositories/`):** `PatientRepository`, `MedicalHistoryRepository`, `EmergencyRepository`, `ResponderRepository`, `AuditLogRepository`, `PreferencesRepository`.
- **Registration Workflow (`PatientsNotifier.registerPatient` in `app_providers.dart:200-283`):** Writes across `patientRepo.savePatient`, `emergencyRepo.saveContact`, `emergencyRepo.savePermission`, `emergencyRepo.saveTokenRecord`, and `activePatientIdProvider` sequentially with **no transaction rollback**.
- **Deletion Workflow (`PatientsNotifier.deletePatient` in `app_providers.dart:310-346`):** Fetches `target`, runs `medicalRepo.deleteAllRecordsForPatient` (collecting `localFilePath`s), deletes managed document files, deletes `patient`, contacts, permission, revokes tokens, deletes avatar, clears `latestEmergencyDecisionProvider` if matching, and reassigns `activePatientId`. Preserves `audit_logs` intentionally.
- **Attachment & Avatar Storage:** `LocalDocumentStorageService` (`hitaayus_documents/<safePatient>/<category>/`) and `LocalProfilePhotoService` (`hitaayus_avatars/<patientId>_<ts>.<ext>`) write unencrypted files. `PatientRegistrationScreen` picks avatars with temporary prefix `'reg_temp'` (`L82`), leaking files on cancel.

### 2.5 Data-Integrity Risks & Backward-Compatibility Requirements

- **Integrity Risks:** Full-box scans (`$O(N)$`), non-atomic multi-box registration/deletion, partial disk cleanup if deletion aborts mid-way, silent `catch (_)` blocks hiding I/O errors, plaintext PHI in Hive boxes and attachment directories, and no DB constraint preventing duplicate `hitaayusId` or multiple active QR tokens on crash.
- **Must Remain Backward-Compatible:**
  - Exact signatures of all 6 repository abstract classes (`PatientRepository`, `MedicalHistoryRepository`, `EmergencyRepository`, `ResponderRepository`, `AuditLogRepository`, `PreferencesRepository`).
  - Existing 12 domain model classes in `lib/data/models/` (including `toMap`/`fromMap` and enum string values), `PermittedEmergencySnapshot`, `EmergencyAccessService`, and `IdGenerator` formats (`HTY-XXXX-XXXX`, `HTY-EMG-XXXX-XXXX-XXXX`).
  - Existing `InMemory*Repository` widget tests (`test/patient_flow_widget_test.dart`, `test/medical_history_widget_test.dart`, `test/emergency_flow_widget_test.dart`, `test/full_integration_audit_test.dart`).

---

## 3. Proposed Relational Schema (Drift / SQLite)

**Global Schema Conventions:**
- **Foreign keys:** `PRAGMA foreign_keys = ON` executed in `NativeDatabase` `setup` callback on every connection open.
- **Timestamps:** Stored as UTC **integer Unix epoch milliseconds (`IntColumn`)** (e.g. `created_at_utc_ms`) with `DateTime.fromMillisecondsSinceEpoch(..., isUtc: true).toLocal()` conversion in Drift mappers, ensuring exact chronological indexing, timezone invariance, and future sync compatibility.
- **IDs:** Existing string record keys (`pat_...`, `cond_...`, etc.) preserved as `TEXT PRIMARY KEY` so migrated Hive IDs never break.

### 3.1 Tables Specification

#### 1. `patients`
| Column | Drift Type | Nullable / Default | Constraints / Notes |
| :--- | :--- | :--- | :--- |
| `id` | `TextColumn` | `NOT NULL` | **PK** (`pat-...`) |
| `hitaayus_id` | `TextColumn` | `NOT NULL` | **UNIQUE** (`HTY-XXXX-XXXX`), indexed |
| `full_name` | `TextColumn` | `NOT NULL` | |
| `date_of_birth_utc_ms` | `IntColumn` | `NOT NULL` | |
| `blood_group` | `TextColumn` | `NOT NULL` | |
| `gender` | `TextColumn` | `NOT NULL` | |
| `phone_number` | `TextColumn` | `NOT NULL` | |
| `email` | `TextColumn` | `NULL` | |
| `address` | `TextColumn` | `NULL` | Matches `PatientProfile.address` (`String?`) |
| `emergency_token_id` | `TextColumn` | `NOT NULL DEFAULT ''` | Active QR token cache synced atomically with `emergency_tokens` |
| `avatar_attachment_id` | `TextColumn` | `NULL` | **FK** -> `attachments.id` (`ON DELETE SET NULL`) |
| `legacy_avatar_path` | `TextColumn` | `NULL` | Retained temporarily during transition/fallback; migrated to `attachments` |
| `created_at_utc_ms` | `IntColumn` | `NOT NULL` | Indexed for consistent ordering |
| `updated_at_utc_ms` | `IntColumn` | `NOT NULL` | |

- **Indexes:** `UNIQUE INDEX idx_patients_hitaayus_id ON patients(hitaayus_id)`, `INDEX idx_patients_active_token ON patients(emergency_token_id)`.

#### 2. `attachments` (New Supporting Metadata Table — Justified by Encryption & Orphan Hygiene)
Why justified: File encryption introduces per-file cryptographic metadata (`nonce`, wrapped DEK/salt, SHA-256 integrity hash, `is_encrypted`, pending deletion/cleanup status) that should never clutter clinical record models and guarantees crash-safe deletion even if OS file unlink fails momentarily.

| Column | Drift Type | Nullable / Default | Constraints / Notes |
| :--- | :--- | :--- | :--- |
| `id` | `TextColumn` | `NOT NULL` | **PK** (`att_...`) |
| `patient_id` | `TextColumn` | `NULL` | **FK** -> `patients.id` (`ON DELETE SET NULL` during delete transaction so background file wipe reads `relative_path` safely, or `CASCADE` only after disk unlink queue captures paths) |
| `owner_type` | `TextColumn` | `NOT NULL` | `'avatar' | 'prescription' | 'diagnostic_report'` |
| `owner_record_id` | `TextColumn` | `NULL` | Record ID or `'reg_temp'` pre-save |
| `original_file_name` | `TextColumn` | `NOT NULL` | |
| `mime_or_type` | `TextColumn` | `NOT NULL` | `'image' | 'pdf' | 'other'` |
| `relative_path` | `TextColumn` | `NOT NULL` | Relative to app secure vault root (`vault/...`) so OS container path changes on iOS/Android do not break DB paths! |
| `size_bytes` | `IntColumn` | `NOT NULL DEFAULT 0` | Plaintext size |
| `sha256_plaintext` | `TextColumn` | `NULL` | Integrity check on decrypt |
| `is_encrypted` | `BoolColumn` | `NOT NULL DEFAULT 0` | `true` once encrypted with AES-256-GCM |
| `cipher_alg` | `TextColumn` | `NULL` | `'AES-256-GCM-v1'` |
| `key_version` | `IntColumn` | `NOT NULL DEFAULT 1` | Supports file master key rotation |
| `wrapped_dek_b64` | `TextColumn` | `NULL` | Per-file 256-bit DEK encrypted with `file_master_key_vN` (GCM nonce+tag+ct) |
| `deletion_pending` | `BoolColumn` | `NOT NULL DEFAULT 0` | Tombstone flag for crash-safe disk cleanup |
| `created_at_utc_ms` | `IntColumn` | `NOT NULL` | |
| `updated_at_utc_ms` | `IntColumn` | `NOT NULL` | |

- **Indexes:** `INDEX idx_attachments_patient ON attachments(patient_id)`, `INDEX idx_attachments_pending_del ON attachments(deletion_pending) WHERE deletion_pending = 1`.

#### 3. `medical_conditions`
| Column | Drift Type | Nullable | Constraints / Notes |
| :--- | :--- | :--- | :--- |
| `id` | `TextColumn` | `NOT NULL` | **PK** |
| `patient_id` | `TextColumn` | `NOT NULL` | **FK** -> `patients.id` (`ON DELETE CASCADE`) |
| `name` | `TextColumn` | `NOT NULL` | |
| `status` | `TextColumn` | `NOT NULL` | `'active' | 'resolved'` |
| `severity` | `TextColumn` | `NOT NULL` | `'mild' | 'moderate' | 'severe'` |
| `diagnosed_date_utc_ms` | `IntColumn` | `NOT NULL` | |
| `diagnosing_doctor` | `TextColumn` | `NULL` | |
| `notes` | `TextColumn` | `NULL` | |
| `is_sample` | `BoolColumn` | `NOT NULL DEFAULT 0` | |
| `created_at_utc_ms` | `IntColumn` | `NOT NULL` | |
| `updated_at_utc_ms` | `IntColumn` | `NOT NULL` | |

- **Index:** `INDEX idx_conditions_patient_date ON medical_conditions(patient_id, diagnosed_date_utc_ms DESC)`.

#### 4. `allergies`
| Column | Drift Type | Nullable | Constraints / Notes |
| :--- | :--- | :--- | :--- |
| `id` | `TextColumn` | `NOT NULL` | **PK** |
| `patient_id` | `TextColumn` | `NOT NULL` | **FK** -> `patients.id` (`ON DELETE CASCADE`) |
| `allergen` | `TextColumn` | `NOT NULL` | |
| `category` | `TextColumn` | `NOT NULL` | `'food' | 'medication' | 'environmental' | 'other'` |
| `reaction` | `TextColumn` | `NOT NULL` | |
| `severity` | `TextColumn` | `NOT NULL` | `'mild' | 'moderate' | 'severe'` |
| `notes` | `TextColumn` | `NULL` | |
| `is_sample` | `BoolColumn` | `NOT NULL DEFAULT 0` | |
| `created_at_utc_ms` | `IntColumn` | `NOT NULL` | |
| `updated_at_utc_ms` | `IntColumn` | `NOT NULL` | |

- **Index:** `INDEX idx_allergies_patient_sev ON allergies(patient_id, severity, updated_at_utc_ms DESC)`.

#### 5. `medications`
| Column | Drift Type | Nullable | Constraints / Notes |
| :--- | :--- | :--- | :--- |
| `id` | `TextColumn` | `NOT NULL` | **PK** |
| `patient_id` | `TextColumn` | `NOT NULL` | **FK** -> `patients.id` (`ON DELETE CASCADE`) |
| `name` | `TextColumn` | `NOT NULL` | |
| `strength` | `TextColumn` | `NOT NULL` | |
| `dosage` | `TextColumn` | `NOT NULL` | |
| `frequency` | `TextColumn` | `NOT NULL` | |
| `start_date_utc_ms` | `IntColumn` | `NOT NULL` | |
| `end_date_utc_ms` | `IntColumn` | `NULL` | |
| `is_active` | `BoolColumn` | `NOT NULL DEFAULT 1` | |
| `prescribed_by` | `TextColumn` | `NULL` | |
| `notes` | `TextColumn` | `NULL` | |
| `is_sample` | `BoolColumn` | `NOT NULL DEFAULT 0` | |
| `created_at_utc_ms` | `IntColumn` | `NOT NULL` | |
| `updated_at_utc_ms` | `IntColumn` | `NOT NULL` | |

- **Index:** `INDEX idx_medications_patient_active ON medications(patient_id, is_active, start_date_utc_ms DESC)`.

#### 6. `surgeries`
| Column | Drift Type | Nullable | Constraints / Notes |
| :--- | :--- | :--- | :--- |
| `id` | `TextColumn` | `NOT NULL` | **PK** |
| `patient_id` | `TextColumn` | `NOT NULL` | **FK** -> `patients.id` (`ON DELETE CASCADE`) |
| `procedure_name` | `TextColumn` | `NOT NULL` | |
| `performed_date_utc_ms` | `IntColumn` | `NOT NULL` | |
| `facility_name` | `TextColumn` | `NOT NULL` | |
| `surgeon_name` | `TextColumn` | `NULL` | |
| `notes` | `TextColumn` | `NULL` | |
| `is_sample` | `BoolColumn` | `NOT NULL DEFAULT 0` | |
| `created_at_utc_ms` | `IntColumn` | `NOT NULL` | |
| `updated_at_utc_ms` | `IntColumn` | `NOT NULL` | |

- **Index:** `INDEX idx_surgeries_patient_date ON surgeries(patient_id, performed_date_utc_ms DESC)`.

#### 7. `prescriptions` & 8. `diagnostic_reports`
- **`prescriptions`:** `id` (PK), `patient_id` (`FK -> patients.id ON DELETE CASCADE`), `title`, `prescriber_name`, `issued_date_utc_ms`, `facility_name` (`NULL`), `attachment_id` (`NULL`, `FK -> attachments.id ON DELETE SET NULL`), `legacy_file_path` (`NULL`), `attachment_name` (`NULL`), `attachment_type` (`NULL`), `notes` (`NULL`), `is_sample`, `created_at_utc_ms`, `updated_at_utc_ms`. Index: `(patient_id, issued_date_utc_ms DESC)`.
- **`diagnostic_reports`:** `id` (PK), `patient_id` (`FK -> patients.id ON DELETE CASCADE`), `title`, `category`, `report_date_utc_ms`, `facility_name`, `attachment_id` (`NULL`, `FK -> attachments.id ON DELETE SET NULL`), `legacy_file_path` (`NULL`), `attachment_name` (`NULL`), `attachment_type` (`NULL`), `notes` (`NULL`), `is_sample`, `created_at_utc_ms`, `updated_at_utc_ms`. Index: `(patient_id, report_date_utc_ms DESC)`.

#### 9. `emergency_contacts`
| Column | Drift Type | Nullable | Constraints / Notes |
| :--- | :--- | :--- | :--- |
| `id` | `TextColumn` | `NOT NULL` | **PK** |
| `patient_id` | `TextColumn` | `NOT NULL` | **FK** -> `patients.id` (`ON DELETE CASCADE`) |
| `name` | `TextColumn` | `NOT NULL` | |
| `relationship` | `TextColumn` | `NOT NULL` | |
| `phone_number` | `TextColumn` | `NOT NULL` | |
| `is_primary` | `BoolColumn` | `NOT NULL DEFAULT 0` | |
| `created_at_utc_ms` | `IntColumn` | `NOT NULL` | Added during schema unification (migration defaults to import time / patient `createdAt`) |
| `updated_at_utc_ms` | `IntColumn` | `NOT NULL` | |

- **Index:** `INDEX idx_contacts_patient_primary ON emergency_contacts(patient_id, is_primary DESC, name ASC)`.

#### 10. `emergency_permissions`
| Column | Drift Type | Nullable | Constraints / Notes |
| :--- | :--- | :--- | :--- |
| `patient_id` | `TextColumn` | `NOT NULL` | **PK & FK** -> `patients.id` (`ON DELETE CASCADE`) |
| `is_qr_access_enabled` | `BoolColumn` | `NOT NULL DEFAULT 1` | |
| `share_blood_group` | `BoolColumn` | `NOT NULL DEFAULT 1` | |
| `share_allergies` | `BoolColumn` | `NOT NULL DEFAULT 1` | |
| `share_conditions` | `BoolColumn` | `NOT NULL DEFAULT 1` | |
| `share_medications` | `BoolColumn` | `NOT NULL DEFAULT 1` | |
| `share_surgeries` | `BoolColumn` | `NOT NULL DEFAULT 1` | |
| `share_emergency_contacts` | `BoolColumn` | `NOT NULL DEFAULT 1` | |
| `created_at_utc_ms` | `IntColumn` | `NOT NULL` | Backfilled from `updated_at_utc_ms` on migration |
| `updated_at_utc_ms` | `IntColumn` | `NOT NULL` | |

#### 11. `emergency_tokens`
| Column | Drift Type | Nullable | Constraints / Notes |
| :--- | :--- | :--- | :--- |
| `token_id` | `TextColumn` | `NOT NULL` | **PK** (`HTY-EMG-...`) |
| `patient_id` | `TextColumn` | `NOT NULL` | **FK** -> `patients.id` (`ON DELETE CASCADE`, or preserved revoked if audit retention needs token lookup—however on patient delete `revokeAllTokensForPatient` runs; using `CASCADE` or retaining revoked metadata: **Design choice:** use `ON DELETE CASCADE` on `patients` because `EmergencyAccessLog.token_reference` stores the string token snapshot cleanly!) |
| `is_active` | `BoolColumn` | `NOT NULL DEFAULT 1` | |
| `created_at_utc_ms` | `IntColumn` | `NOT NULL` | |
| `revoked_at_utc_ms` | `IntColumn` | `NULL` | |

- **Unique Active-Token Partial Index:** `CREATE UNIQUE INDEX uq_one_active_token_per_patient ON emergency_tokens(patient_id) WHERE is_active = 1;` — prevents accidental duplicate active tokens at the database layer!

#### 12. `responders`
| Column | Drift Type | Nullable | Constraints / Notes |
| :--- | :--- | :--- | :--- |
| `id` | `TextColumn` | `NOT NULL` | **PK** |
| `full_name` | `TextColumn` | `NOT NULL` | |
| `badge_code` | `TextColumn` | `NOT NULL` | |
| `organization` | `TextColumn` | `NOT NULL` | |
| `role_title` | `TextColumn` | `NOT NULL` | |
| `verification_status` | `TextColumn` | `NOT NULL` | `'pending' | 'approved' | 'rejected'` |
| `created_at_utc_ms` | `IntColumn` | `NOT NULL` | |
| `updated_at_utc_ms` | `IntColumn` | `NOT NULL` | |

- **Index:** `INDEX idx_responders_status ON responders(verification_status, full_name ASC)`.

#### 13. `emergency_access_logs`
| Column | Drift Type | Nullable | Constraints / Notes |
| :--- | :--- | :--- | :--- |
| `id` | `TextColumn` | `NOT NULL` | **PK** |
| `patient_id` | `TextColumn` | `NOT NULL DEFAULT ''` | **NO cascading FK** (may be `''` on unknown/malformed token attempts, and audit logs **must survive patient deletion** as verified in `PatientsNotifier.deletePatient` and `full_integration_audit_test.dart`) |
| `responder_id` | `TextColumn` | `NOT NULL` | Soft reference / optional `FK -> responders.id ON DELETE RESTRICT` |
| `responder_name` | `TextColumn` | `NOT NULL` | Denormalized point-in-time snapshot |
| `token_reference` | `TextColumn` | `NOT NULL DEFAULT ''` | Opaque token string only (no PHI) |
| `access_method` | `TextColumn` | `NOT NULL` | |
| `was_granted` | `BoolColumn` | `NOT NULL` | |
| `denial_reason` | `TextColumn` | `NULL` | |
| `categories_requested_json` | `TextColumn` | `NOT NULL DEFAULT '[]'` | JSON array string |
| `categories_granted_json` | `TextColumn` | `NOT NULL DEFAULT '[]'` | JSON array string |
| `accessed_at_utc_ms` | `IntColumn` | `NOT NULL` | |
| `notes` | `TextColumn` | `NULL` | |

- **Indexes:** `INDEX idx_logs_patient_time ON emergency_access_logs(patient_id, accessed_at_utc_ms DESC)`, `INDEX idx_logs_time ON emergency_access_logs(accessed_at_utc_ms DESC)`.

#### 14. `patient_preferences` & `app_state_kv`
- **Separation Rationale:**
  - `patient_preferences` (scoped per `patient_id` **FK -> `patients.id ON DELETE CASCADE`**): stores per-patient UI/clinical preferences needed by IMPULSE (e.g., `patient_id PK`, `default_emergency_notes`, future care goals/timeline filter defaults, `updated_at_utc_ms`).
  - `app_state_kv` (inside Drift, `key PK`, `value`, `updated_at_utc_ms`): replaces `HiveBoxes.appPreferences` for device-global settings (`selected_role_id`, `active_patient_id`, `active_responder_id`, `onboarding_completed`, `theme_mode`, `migration_status_json`, `seed_version`). *Note:* Moving `app_preferences` into encrypted Drift also protects `active_patient_id` / `selected_role_id` from plaintext inspection, leaving **zero** sensitive metadata in unencrypted Hive boxes once migration finishes.

### 3.2 Domain Model Preservation Evaluation

Existing immutable domain classes (`PatientProfile`, `MedicalCondition`, `Allergy`, `Medication`, `SurgeryRecord`, `PrescriptionRecord`, `DiagnosticReport`, `EmergencyContact`, `EmergencyPermission`, `EmergencyTokenRecord`, `ResponderProfile`, `EmergencyAccessLog`) **should be retained unchanged in `lib/data/models/`**. Drift generates separate internal row classes (e.g., `PatientRow`, `AllergyRow`), and each `Drift*Repository` translates cleanly between Drift rows and domain models. Preserving existing domain models avoids churn across 36 feature UI files, providers, and all 18 passing tests.

---

## 4. SQLCipher Compatibility Investigation (Evidence-Based)

### 4.1 Critical Finding: Deprecation of `sqlcipher_flutter_libs`

Search verification against `pub.dev` and Drift maintainer (`simonbinder.eu`) documentation confirms:
- **`sqlcipher_flutter_libs` is End-of-Life (`0.7.0+eol`) and deprecated.** Version `0.7.0+eol` is an empty placeholder preventing resolution against obsolete pre-3.0 `sqlite3` build scripts.
- **Current Supported Mechanism (`sqlite3` `^3.9.2` + `drift` `^2.36.0`):** Starting in `package:sqlite3` `3.x` (required by `drift >= 2.32.0`), native SQLite and encryption support moved from legacy Gradle/CocoaPods wrapper plugins (`sqlite3_flutter_libs`, `sqlcipher_flutter_libs`) to **Dart Native Assets Build Hooks** (stable since Dart `3.10`, well below our verified Dart `3.14.0`).

### 4.2 Target Environment Compatibility Matrix

| Dimension | Hitaayus Verified Environment | Package / Toolchain Requirement | Compatibility Assessment |
| :--- | :--- | :--- | :--- |
| **Flutter & Dart** | Flutter `3.50.1`, Dart `3.14.0` | `drift: ^2.36.0`, `sqlite3: ^3.9.2` (`>=3.10` Dart), `drift_dev: ^2.36.0`, `build_runner: ^2.16.2` | **Compatible.** Dart 3.14 includes stable Native Assets Build Hooks & Link Hooks. |
| **Encryption Source** | Native `hooks.user_defines.sqlite3.source: sqlite3mc` in `pubspec.yaml` | Compiles **SQLite3MultipleCiphers (`sqlite3mc`)** C amalgamation directly from source via `native_toolchain_c`. | **Compatible (Verify in M01.2 Spike).** Must test offline/sandbox caching and C compilation cleanly. |
| **Android AGP / Gradle / Kotlin** | AGP `9.3.1`, Gradle `9.5.0`, Kotlin `2.4.20`, `android.newDsl=false`, `android.builtInKotlin=false` | Build hooks bypass legacy plugin Android `build.gradle` namespace conflicts; outputs `.so` libs into APK `jniLibs`. | **Needs M01.2 Verification.** Verify AGP `9.3.1` with `android.newDsl=false` picks up Flutter Native Assets `.so` libraries in both `debug` and `release` APKs. |
| **Android NDK / ABI / 16KB Alignment** | `ndk/28.2.13676358`, `cmake/3.22.1`, `minSdk = 24`, `compileSdk = 36`, `OPPO CPH2455` (`arm64-v8a`) | NDK r28 defaults to 16KB-aligned ELF binaries for `arm64-v8a`; `minSdk 24` satisfies `sqlite3mc` & `flutter_secure_storage` (`>=23`). | **Compatible.** Verify `flutter build apk --release` packages `libsqlite3.so` cleanly and `dlopen` succeeds on `CPH2455`. |
| **macOS Apple Silicon (`flutter test`)** | `macos_arm64` | Host tests compile desktop `sqlite3mc` dylib via Apple Clang. Note documented `minos` deployment-target edge case in some Xcode SDK bumps. | **Needs M01.2 Verification.** Run `flutter test` on macOS Apple Silicon host in M01.2 before writing repositories. |
| **Dependency Conflicts (`analyzer` / `source_gen`)** | `flutter_riverpod ^3.5.0`, `go_router ^18.1.5`, `hive_ce ^2.19.3` (no `build_runner` currently in `pubspec.yaml`) | Adding `drift_dev` + `build_runner` only uses codegen if generated files are committed/run locally. | **Low Risk.** No runtime `hive_ce_generator` is currently in `pubspec.yaml` to conflict with `drift_dev`. |

### 4.3 `sqlite3mc` Cipher Configuration Precision

- By default, `sqlite3mc` uses **ChaCha20-Poly1305** (authenticated encryption, strong performance on ARM64 mobile CPUs without AES hardware dependency issues), **not** legacy SQLCipher AES-256-CBC unless requested.
- To ensure explicit, deterministic cipher behavior across builds and avoid cross-version defaults changing unexpectedly:
  1. Either explicitly pin `PRAGMA cipher = 'chacha20';` (fast, built-in Poly1305 page authentication) **OR** `PRAGMA cipher = 'sqlcipher'; PRAGMA legacy = 4;` (standard AES-256-CBC + HMAC-SHA512 if external SQLCipher tooling inspection is desired).
  2. Pass the 256-bit raw key directly in hex (`PRAGMA key = "x'<64-hex-chars>'";`) instead of a short passphrase so SQLite skips slow software PBKDF2 loops while keeping full 256-bit cryptographic entropy.
  3. Assert cipher activation in `setup`: verify `rawDb.select('PRAGMA cipher;').isNotEmpty` in debug/test runs so the app **fails loudly** if unencrypted SQLite was accidentally linked.

---

## 5. Encryption and Key-Management Design

### 5.1 Key-Storage Mechanism (`flutter_secure_storage`)

- **Candidate Package:** `flutter_secure_storage: ^11.2.0` (verified `v10.0.0+` / `v11.x` family).
- **Why `v10+` / `v11+` Matters for Our Environment:**
  - Older `flutter_secure_storage <= 9.x` used deprecated Jetpack Security `EncryptedSharedPreferences`. Versions `10.x` and `11.x` removed that dependency, implement custom **Android Keystore (`RSA-OAEP` key wrapping + `AES-GCM` storage cipher)** natively, include Android Gradle `namespace` support for AGP 8+/9+, and require `minSdk >= 23` (satisfied by our `minSdk = 24`).
  - On macOS/iOS, `flutter_secure_storage` uses **Apple Keychain Services**. (For macOS host `flutter test`, repository/DB unit tests inject an `InMemoryKeyProvider` implementing our `EncryptionKeyManager` interface so tests do not hit macOS Keychain prompts.)

### 5.2 Key Hierarchy (Never Store Keys in Code, Prefs, or DB)

```text
OS Hardware-Backed Root (Android Keystore RSA-OAEP / Apple Keychain)
   └─ wraps via flutter_secure_storage (AES-GCM):
        ├── Key 1: `hitaayus_db_mek_v1`   (32 random bytes, 256-bit raw SQLite key)
        ├── Key 2: `hitaayus_file_mek_v1` (32 random bytes, 256-bit Master File KEK)
        └── Meta : `hitaayus_key_meta`    (JSON: active versions, creation timestamp — non-secret metadata only)

Inside Encrypted Drift DB (`attachments` table):
   └── Per-File 256-bit DEK (`wrapped_dek_b64`) = AES-256-GCM(key: file_mek_v1, plaintext: file_dek_256)
```

### 5.3 Key Lifecycle Policies

| Lifecycle Event | Engineering Design |
| :--- | :--- |
| **Generation** | `Random.secure()` generates 32 cryptographically random bytes (`256` bits) independently for `db_mek_v1` and `file_mek_v1`. Never use `Hitaayus ID`, `patientId`, timestamps, or `emergencyTokenId` as key material. |
| **Retrieval & Unlock** | `DatabaseKeyManager` reads `db_mek_v1` from `flutter_secure_storage` during bootstrap **into memory only** inside the Drift background isolate `setup` closure; zeroes/clears temporary byte buffers after `NativeDatabase` opens. |
| **DB Key Rotation** | Generate `db_mek_v(N+1)` -> create verified encrypted backup snapshot -> acquire exclusive write lock -> execute `PRAGMA rekey = "x'<newHex>'";` -> atomically write `db_mek_v(N+1)` to `flutter_secure_storage` & update `active_db_key_version` -> verify re-open with new key -> delete temporary backup. |
| **Reinstall Behavior** | Combined with `android:allowBackup="false"`, uninstalling wipes both the Android Keystore entries and app-private SQLite/vault files cleanly (preventing orphaned undecryptable backups). |
| **Device Migration** | Because hardware-backed Keystore keys do not transfer across Android devices without explicit cloud/user-passphrase escrow, device-to-device migration is **unsupported offline without an encrypted export archive** (to be designed explicitly if sync/export is added later). |
| **Missing or Corrupted Key Recovery (Fail-Closed)** | **CRITICAL RULE:** On startup, differentiate *"Fresh Install (no DB file exists yet AND no key exists)"* from *"DB file exists on disk, but `db_mek` is missing or fails decryption (`SqliteException` / SQLITE_NOTADB)"*. **Never overwrite an existing encrypted DB with a newly generated key or blank DB.** Present a non-destructive `DatabaseLockedOrRecoveryScreen` allowing diagnostic status inspection or explicit user-confirmed vault reset. |
| **Auth / Session Access Boundary** | Until biometric/PIN lock (`local_auth` / PIN KDF) is added in Security Hardening, the Keystore unlocks on app launch for prototype continuity; the architecture places an `AppLockGate` hook cleanly ahead of opening/exposing patient screens without changing DB key APIs. |

---

## 6. Sensitive File Encryption Strategy

Database encryption alone protects metadata (`DiagnosticReport.title`), **not** PDF/image bytes in `hitaayus_documents/` or photos in `hitaayus_avatars/`.

### 6.1 Package & Algorithm Selection
- **Package:** `cryptography: ^2.9.0` (optionally paired with `cryptography_flutter` if profiling shows large PDFs need native hardware acceleration on low-end Android; Dart `AesGcm.with256bits()` is pure, audited, works identically in `flutter test`, Android, iOS, and macOS with zero extra NDK risk).
- **Cipher:** **AES-256-GCM** (`AesGcm.with256bits()`), authenticated encryption with 96-bit unique random nonce per encrypted object (`SecretBox`: `12-byte nonce || ciphertext || 16-byte GCM MAC tag`).
- **Associated Authenticated Data (AAD):** Bind `attachmentId || patientId || keyVersion` as GCM AAD so encrypted files cannot be swapped between patient directories or records without failing authentication!

### 6.2 Vault Layout, Key Wrapping & Rotation
- **Vault Directory:** Replace plaintext folders with `<AppDocs>/hitaayus_vault/<attachment_id>.enc` (flat UUID filenames eliminate leaking `patientId`, `category`, or `"prescription"` in filesystem directory names!).
- **Key Wrapping:** Each file gets its own random 256-bit `file_dek`. `file_dek` is encrypted by `file_mek_v1` (from Android Keystore) using AES-256-GCM and stored in `attachments.wrapped_dek_b64` inside the encrypted Drift database.
- **File Master Key Rotation (Zero Re-encryption of Files):** Rotating `file_mek_v1 -> file_mek_v2` only requires re-wrapping the 32-byte `wrapped_dek_b64` rows inside a single fast Drift transaction — zero multi-megabyte media rewrites!
- **Secure Creation & Viewing Flow:**
  1. Picker (`file_picker` / `image_picker`) returns temp file -> compute `sha256`, encrypt in memory / chunked stream directly into `<attachment_id>.enc.tmp` -> flush & atomic rename to `<attachment_id>.enc` -> **immediately delete source picker temp file** inside `try/finally`.
  2. **Viewing (`DocumentPreviewCard` / `PatientAvatar`):** Decrypt bytes in memory and render via `Image.memory(decryptedBytes)` (and for future PDF viewer, feed decrypted `Uint8List` directly to an in-memory PDF renderer — **never write decrypted copies back to public or unencrypted cache directories**). Clear large byte buffers when widget disposes.
  3. **Pending Registration Avatars (`reg_temp` fix):** Encrypt temp avatar using `owner_record_id = 'reg_temp'` linked to a staging `attachment_id`. On `PatientRegistrationScreen` `dispose()` without save (or on startup garbage collection of stale `reg_temp` rows older than 1 hour), delete both the DB staging row and `.enc` file.

---

## 7. Hive-to-Drift Migration Plan

### 7.1 Versioning, Detection & State Machine

- **Drift `schemaVersion = 1`** (initial relational baseline).
- **Migration Tracking (`migration_state` in `app_state_kv` + `migration_quarantine` table):**
  - Status states: `not_started` -> `in_progress` -> `files_migrating` -> `verifying` -> `completed` (with `hive_archived_until_utc_ms`).
- **Startup Detection Logic:**
  1. If Drift already records `migration_state == 'completed'` -> open Drift directly (zero Hive reads).
  2. Else check whether `<AppDocs>/hitaayus_db` contains `patients.hive` (or legacy boxes).
  3. If no legacy Hive DB exists -> fresh install: open Drift + run `SampleSeedData` seeder inside a single Drift transaction (`completed` immediately).
  4. If legacy Hive DB exists and `migration_state != 'completed'` -> run **Idempotent Hive-to-Drift Migrator** while showing a brief bootstrap progress message on `SplashScreen`.

### 7.2 Field-by-Field Mapping Summary (13 Hive Boxes -> 14 Drift Tables)

| Hive Box | Target Drift Table(s) | Exact Transformations & Edge Rules |
| :--- | :--- | :--- |
| `app_preferences` | `app_state_kv` | Copy `selected_role_id`, `active_patient_id`, `active_responder_id`, `onboarding_completed`, `theme_mode`, seed flags (`json`/`string`). |
| `patients` | `patients` + `attachments` (if `avatarPath` exists) | Parse `dateOfBirth`/`createdAt`/`updatedAt` -> UTC epoch ms. Backfill missing `hitaayusId` matching `PatientProfile._fallbackHitaayusId`. Copy & encrypt `avatarPath` into `hitaayus_vault/` -> set `avatar_attachment_id`. |
| `medical_conditions` | `medical_conditions` | Validate `patientId` exists in `patients`; normalize `ConditionStatus`/`ClinicalSeverity` via `fromName`. |
| `allergies` | `allergies` | Normalize `AllergyCategory`/`AllergySeverity`; preserve `isSample`. |
| `medications` | `medications` | Map `startDate`, nullable `endDate`, `isActive`, `prescribedBy`. |
| `surgeries` | `surgeries` | Map `performedDate`, `facilityName`, `surgeonName`. |
| `prescriptions` | `prescriptions` + `attachments` | If `localFilePath` exists on disk, encrypt into `hitaayus_vault/` and link `attachment_id`; if file missing on disk, preserve record metadata with `attachment_id = NULL` and log non-fatal warning. |
| `diagnostic_reports` | `diagnostic_reports` + `attachments` | Same attachment-to-vault migration as `prescriptions`. |
| `emergency_contacts` | `emergency_contacts` | Backfill `created_at_utc_ms` / `updated_at_utc_ms` from parent patient `createdAt`. |
| `emergency_permissions` | `emergency_permissions` | Keyed by `patientId PK`; migrate existing rows cleanly (`emergencyPermissionForPatientProvider` already synthesizes defaults if a patient lacks a row). |
| `emergency_tokens` | `emergency_tokens` | Preserve `isActive` and `revokedAt`. Enforce unique active token per patient: if dirty legacy data has >1 active token for one patient, keep newest `createdAt` active and mark older ones revoked (`revokedAt = migrationTime`) instead of failing unique constraint! |
| `responders` | `responders` | Map `verificationStatus`; default timestamps to migration UTC ms. |
| `audit_logs` | `emergency_access_logs` | Serialize `categoriesRequested` and `categoriesGranted` Lists as JSON strings. Keep rows even if `patientId` was previously deleted. |

### 7.3 Idempotency, Duplicates, Orphaned/Invalid Records & Verification

- **Transaction Boundary & Phase Order:**
  1. **Phase A (File Vault Encryption — Outside SQLite Transaction, Idempotent):** Scan patients' `avatarPath` and prescription/report `localFilePath`s. Encrypt each existing readable file into a staging `.enc` inside `hitaayus_vault/` using deterministic mapping keyed by `(sourceRecordId, sha256)` in a temporary local map/checkpoint so a crash mid-copy never leaves duplicate `.enc` files and **never deletes original plaintext files yet**.
  2. **Phase B (Single Atomic SQLite DB Transaction):** Wrap all 13 Hive box imports (`patients` -> child tables -> `attachments` -> `responders` -> `emergency_access_logs` -> `app_state_kv`) inside one `await db.transaction(() async { ... })` using **`InsertMode.insertOrIgnore`** on deterministic Primary Keys.
  3. **Phase C (Invalid / Orphaned Record Handling):**
     - If a child clinical record references a non-existent `patientId` (orphan from pre-M04 crash) or has corrupt unparseable date/null ID -> **quarantine its raw serialized map** into `migration_quarantine (id, source_box, raw_key, error_reason, raw_json, quarantined_at_utc_ms)` rather than crashing the entire patient's migration!
     - Duplicate `hitaayus_id` collision (impossible under `IdGenerator` but guarded): keep earlier `createdAt` and re-mint colliding newer `hitaayus_id` + log notice.
  4. **Phase D (Verification Gate):** Inside the transaction (or immediately before setting `migration_state = 'completed'`), assert:
     - `driftPatientsCount == validHivePatientsCount`
     - `driftTokensCount == validHiveTokensCount`
     - Per-patient counts across all 6 medical categories + contacts + permissions + audit logs match exact valid Hive counts.
     - Set `migration_state = 'completed'` and record timestamp.
- **Non-Destructive Hive Retention:**
  - **DO NOT delete `hitaayus_db/*.hive` immediately upon migration.** Rename or leave `hitaayus_db` untouched (marked `hive_backup_retained = true` with old plaintext attachments cleaned only *after* a verified stabilization window or explicit future M02/user purge action — note that plaintext attachments carry high exposure, so we recommend deleting plaintext document/avatar originals ONLY once `sha256` decrypt-readback verification on the `.enc` file succeeds!).

---

## 8. Rollback and Recovery Strategy

| Failure Scenario | Automatic Recovery Behavior | Data Safety Guarantee |
| :--- | :--- | :--- |
| **Crash During Phase A (File Encryption)** | Next launch detects `migration_state != 'completed'`; cleans unreferenced `.tmp` files, resumes idempotently using existing original Hive/file sources. | Original Hive DB and plaintext files remain 100% intact. |
| **Crash / Exception During Phase B (DB Transaction)** | SQLite rolls back the entire transaction atomically (`0` partial rows committed in Drift). Next launch retries clean transaction. | Zero partial imports, zero duplicate rows. |
| **Migration Verification Mismatch (Phase D)** | Transaction aborts; `migration_state` stays `'failed_retryable'`. Increment retry counter (up to 3 retries), log structured diagnostic error, and fall back to a read-only Safe Mode notice without wiping Hive. | Zero silent data loss. |
| **Corrupted Drift DB File Post-Cutover** | On `SqliteException` (disk I/O / corruption), run `PRAGMA quick_check;`. If corrupt, restore latest verified encrypted rolling backup (`hitaayus_backup.sqlite.enc` maintained periodically on clean closes/mutations) or display `DatabaseRecoveryScreen` with encrypted diagnostic export instead of overwriting with an empty database. | Protects patient records against accidental silent DB wipes. |
| **Application Rollback (Downgrade Edge)** | Because Hive `hitaayus_db` is preserved non-destructively after migration, a pre-cutover failure leaves Hive 100% readable. *(Explicit Limitation: writes created AFTER cutover to Drift do not back-sync into Hive; rollback is strictly for migration failure recovery, not multi-version bidirectional downgrade.)* | Prevents split-brain divergence between Hive and Drift. |

---

## 9. Repository Compatibility Plan

All 6 abstract repository interfaces in `lib/data/repositories/` remain **source-compatible**:

1. **Provider Swap Location (`lib/core/services/app_providers.dart`):**
   - Replace `hiveDatabaseServiceProvider` wiring inside `patientRepositoryProvider`, `medicalHistoryRepositoryProvider`, `emergencyRepositoryProvider`, `responderRepositoryProvider`, `auditLogRepositoryProvider`, and `preferencesRepositoryProvider` with `DriftPatientRepository(db)`, `DriftMedicalHistoryRepository(db)`, etc., backed by a central `appDatabaseProvider`.
   - `appBootstrapProvider` orchestrates: `KeyManager.ensureKeys()` -> `AppDatabase.openEncrypted()` -> `HiveToDriftMigrator.migrateIfNeeded()`.
2. **UI & Business Logic Preservation:**
   - All `test/` suites injecting `InMemoryPatientRepository`, `InMemoryMedicalHistoryRepository`, `InMemoryEmergencyRepository`, etc. continue compiling and passing with **zero changes**.
   - `EmergencyAccessService` remains pure domain logic calling the exact same abstract methods (`getTokenRecord`, `getPermission`, `getConditionsForPatient`, `addAuditLog`).
3. **Atomic Registration & Deletion Workflows:**
   - Add two transactional orchestrator methods (either on a `PatientLifecycleCoordinator` or explicit repository transaction runner):
     - `registerPatientAtomically`: executes `patients` insert + primary `emergency_contacts` insert + `emergency_permissions` insert + `emergency_tokens` insert + `app_state_kv` `active_patient_id` update inside **one Drift transaction** (zero partial registrations).
     - `deletePatientAtomically`: inside one Drift transaction, marks linked `attachments.deletion_pending = true` + `patient_id = NULL`, deletes `patients` row (triggering `ON DELETE CASCADE` across conditions, allergies, medications, surgeries, prescriptions, diagnostic reports, contacts, permissions, tokens, and `patient_preferences`), updates `active_patient_id` if deleted was active, while preserving `emergency_access_logs`. After transaction commits, `VaultCleanupWorker` unlinks `.enc` files where `deletion_pending = 1` and removes their tombstone rows — guaranteeing neither orphan DB pointers nor orphan encrypted blobs on disk!
4. **Optional Record Versioning Assessment:**
   - Do **not** add premature cloud-sync tables in M01. Adding lightweight integer `row_version` or relying on existing `created_at_utc_ms` / `updated_at_utc_ms` columns is sufficient right now; defer full `sync_outbox` & tombstones until cloud sync design.

---

## 10. Security Hardening Recommendations

| Hardening Control | Prototype / IMPULSE Finals Scope (Implement in M01) | Required Before Real-World Clinical Deployment |
| :--- | :--- | :--- |
| **Android Backup Policy (`AndroidManifest.xml`)** | Explicitly set `android:allowBackup="false"` and Android 12+ `android:dataExtractionRules` + `android:fullBackupContent` excluding `*.sqlite*`, `hitaayus_db/`, `hitaayus_vault/`, and `SharedPreferences` (Keystore-wrapped storage). | Enterprise MDM policy enforcement + server-side encrypted recovery backup. |
| **Database & File Encryption** | Encrypted Drift DB (`sqlite3mc`) + AES-256-GCM encrypted attachments/avatars with Android Keystore key wrapping. | Hardware StrongBox verification where available (`isInsideSecureHardware`), FIPS-validated cryptographic modules, key escrow / user-PIN KDF wrapping. |
| **Temp Registration & Picker Hygiene** | Bind temporary registration avatars to staging DB record deleted on `dispose()` + startup orphan sweep (`>1h`). Encrypt picked docs immediately into vault and delete `file_picker` / `image_picker` cache copies in `try/finally`. | OS-level encrypted scratch partition & screenshot/recents blur (`FLAG_SECURE`) on sensitive views. |
| **Structured Secure Logging** | Replace silent `catch (_)` blocks with a centralized `AppLogger` supporting `AppErrorCode`s; **forbid logging patient names, DOB, Hitaayus IDs, medical notes, tokens, keys, or raw file paths** in both `debugPrint` and exception payloads. | External SIEM / audit tamper-proofing with signed hash-chained logs, crash reporter PII scrubbing rules. |
| **Workspace Access Boundary** | Preserve single-tap demo role switching for judge walkthroughs, while introducing optional configurable local **App Lock (Device Biometrics / PIN)** toggle in Patient Profile preferences (recommended off-by-default for frictionless jury demo or clearly togglable on-stage). | Mandatory MFA / OIDC session tokens, session idle timeout, ABHA/ABDM consent artifacts, and NMC-verified responder identity federation. |
| **Safe Patient Deletion** | Atomic cascade delete + verified unlink of encrypted `.enc` vault files + SQLite `PRAGMA secure_delete = ON` (overwrites freed SQLite B-tree pages with zeros!). | Cryptographic erasure + server-side retention/legal-hold compliance workflow. |

> **Honest Security Posture Statement:** Even with `sqlite3mc`, `flutter_secure_storage`, and AES-256-GCM attachment encryption, Hitaayus remains a **local-first demonstration prototype** while authentication and responder verification are simulated. Nothing in Milestone 01 creates HIPAA, DISHA, GDPR, or ABDM certification compliance.

---

## 11. Testing and Acceptance Criteria

### 11.1 Planned Test Matrix (Additions to Existing 18 Tests)

1. **Migration Unit & Integration Tests (`HiveToDriftMigrator`):**
   - Full 13-box populated fixture (`SampleSeedData` + custom multi-patient + attachments + revoked tokens + audit logs) migrates with 100% field & count parity.
   - Duplicate prevention: running migrator 3 consecutive times produces exact count parity (`idempotent`), zero crashes, and preserves `updatedAt`.
   - Interruption recovery: simulate thrown error mid-migration; verify transaction rollback leaves `0` partial records and second run completes cleanly.
   - Invalid/orphaned record quarantine: malformed date or missing `patientId` quarantines row into `migration_quarantine` without blocking valid records.
   - Uniqueness conflict reconciliation: two active tokens in legacy Hive for one patient resolves deterministically without violating `uq_one_active_token_per_patient`.
2. **Encryption & Key Management Tests:**
   - Hex-inspection test: verify migrated `.sqlite` file does **not** begin with plaintext `"SQLite format 3\x00"` header and contains no readable patient names (`"Aarav Mehta"`, `"Peanuts"`).
   - Wrong key / missing key fail-closed test: opening DB with wrong key or missing Keystore entry throws structured `DatabaseKeyException` and **does not** overwrite or blank existing DB file.
   - Key rotation test: `rekey` updates DB cipher key, old key fails, new key succeeds with intact records.
   - Corrupted DB test: corrupt random bytes in `.sqlite` -> integrity check detects corruption cleanly.
   - File encryption round-trip test: PDF and JPEG bytes encrypt with AES-256-GCM, ciphertext != plaintext, AAD mismatch (`wrong patientId`) throws MAC authentication error, delete removes `.enc` file from disk.
3. **Repository & Clinical Workflow Regression Tests:**
   - All existing 6 medical categories CRUD, medication filters, patient-level isolation, emergency QR lifecycle (generate, scan/manual resolve, deny unapproved, enforce field permissions, revoke, regenerate), and audit log preservation pass against **real `Drift*Repository` implementations** (not only `InMemory*`).
   - Atomic `registerPatientAtomically` & `deletePatientAtomically` tests (simulate mid-flight failure -> zero orphan contacts/tokens/attachments).

### 11.2 Measurable Milestone 01 Acceptance Criteria

- `flutter analyze`: **0 errors, 0 warnings, 0 lints**.
- Automated tests: All **18 existing tests pass** PLUS **>= 15 new migration/encryption/Drift-repository tests pass**.
- Verification on `OPPO CPH2455` (Android 14):
  1. Pre-existing Hive test profile migrates cleanly on upgraded app launch without data loss.
  2. Encrypted `.sqlite` header and `.enc` vault files verified non-plaintext (`adb run-as com.hitaayus.hitaayus` debug inspection).
  3. Fresh install seeds `SampleSeedData`, registers a second patient with avatar, adds prescriptions/reports, generates QR, scans via Responder, approves via Admin, and deletes patient cleanly.

---

## 12. Risks and Trade-Offs

| Risk | Probability | Impact | Mitigation |
| :--- | :--- | :--- | :--- |
| **`sqlite3mc` Native Build Hook Failure on AGP `9.3.1` or `macos_arm64`** | Medium | High | Executed FIRST in M01.2 Spike (`hello_sqlite3mc` + Android `OPPO CPH2455` + `flutter test`) before touching repositories. Fallback path documented in §1.2. |
| **Larger APK Size & Longer Clean Build Times** | High | Low | Compiling `sqlite3mc` adds C compile step on clean builds (~30–60s) and ~1.5–2 MB per ABI `.so`; negligible for local demo APKs, use `--split-per-abi` if needed. |
| **`flutter_secure_storage` Android Keystore Quirks on OEM ROMs (ColorOS / Android 14)** | Low–Med | High | Validate `flutter_secure_storage v11` RSA-OAEP+AES-GCM read/write/delete across cold restarts and screen lock states specifically on `OPPO CPH2455` in M01.2/M01.5. |
| **Plaintext Attachments Remaining on Disk Post-Migration** | Medium | High | Explicitly delete original plaintext file *only* after SHA-256 verification of `.enc` decrypt succeeds; run startup orphan sweep for temp files. |
| **Codegen (`drift_dev`) Drift in Git** | Low | Low | Commit generated `.g.dart` files cleanly and run `dart run build_runner build --delete-conflicting-outputs` before CI/analyze checks. |

---

## 13. Phased Implementation Roadmap (Future Checkpoints — Not Started)

### M01.2 — Toolchain, Build Hook & Keystore Compatibility Spike
- **Scope:** Add `drift`, `sqlite3` (`source: sqlite3mc` hook), `drift_dev`, `build_runner`, `flutter_secure_storage`, `cryptography`; verify empty encrypted Drift DB open/write/read on `macos_arm64` (`flutter test`) AND on physical `OPPO CPH2455` (`release` APK).
- **Files Likely to Change:** `pubspec.yaml`, `android/app/build.gradle.kts` (verify NDK / `minSdk`), `lib/data/local/encrypted_db_probe.dart` (or base `AppDatabase` shell), spike test file.
- **Dependencies:** Local NDK `28.2.13676358`, CMake `3.22.1`.
- **Risks:** Build hook / AGP `9.3.1` / `android.newDsl=false` `.so` packaging mismatch; macOS `minos` clang quirk.
- **Tests & Completion Criteria:** Cipher assertion (`PRAGMA cipher`) returns non-empty on both macOS `flutter test` and `OPPO CPH2455`; raw file header lacks `"SQLite format 3"`; existing 18 tests remain green.

### M01.3 — Drift Relational Schema, Keystore KeyManager, File Vault & Repositories
- **Scope:** Author all 14 Drift tables (+ `migration_quarantine`), indices, partial unique constraints (`uq_one_active_token_per_patient`), `PRAGMA foreign_keys = ON`, `PRAGMA secure_delete = ON`, `EncryptionKeyManager` (`flutter_secure_storage`), `EncryptedFileVaultService` (`cryptography` AES-256-GCM + AAD + wrapped DEKs), and all 6 `Drift*Repository` implementations + atomic registration/deletion coordinator.
- **Files Likely to Change:** `lib/data/local/drift/` (database, tables, DAOs/mappers), `lib/core/services/encryption/`, `lib/data/repositories/drift_*.dart`, repository contract tests.
- **Dependencies:** M01.2 verified.
- **Risks:** Subtle semantic differences in sorting/null handling vs Hive `.fromMap`.
- **Tests & Completion Criteria:** 100% parity between `Hive*Repository` and `Drift*Repository` across CRUD, patient isolation, cascade deletion, `EmergencyAccessService` tests, and AES-256-GCM crypto/AAD tamper tests.

### M01.4 — Idempotent Hive-to-Drift Migration & Provider Cutover
- **Scope:** Build `HiveToDriftMigrator` (Phases A–D using `EncryptedFileVaultService` from M01.3, quarantine table, count/checksum verification, fail-safe rollback, non-destructive Hive backup retention), wire `appBootstrapProvider` & repository providers in `app_providers.dart` to Drift, preserve `InMemory*Repository` test overrides.
- **Files Likely to Change:** `lib/data/local/migration/hive_to_drift_migrator.dart`, `lib/core/services/app_providers.dart`, splash bootstrap progress feedback, migration tests.
- **Dependencies:** M01.3 verified.
- **Risks:** Interruption mid-migration or malformed legacy maps.
- **Tests & Completion Criteria:** Migration, idempotency, rollback, quarantine, and duplicate-token tests pass; end-to-end widget/integration tests pass with Drift backend.

### M01.5 — Encrypted Attachment Services, Temp-File Hygiene & Key Rotation UI
- **Scope:** Switch `DocumentStorageService` and `ProfilePhotoService` to encrypted vault writes, update `DocumentPreviewCard` and `PatientAvatar` to decrypt strictly in-memory (`Image.memory`), fix the `reg_temp` avatar orphan leak in `PatientRegistrationScreen`, implement DB/File key rotation helpers and `DatabaseRecoveryScreen`.
- **Files Likely to Change:** `document_storage_service.dart`, `profile_photo_service.dart`, `patient_avatar.dart`, `document_preview_card.dart`, `patient_registration_screen.dart`, recovery UI.
- **Dependencies:** M01.4 verified.
- **Risks:** Memory spike decrypting large multi-MB photos on mid-range Android (use `maxWidth`/`imageQuality` bounds & file-size guardrails).
- **Tests & Completion Criteria:** End-to-end encrypted pick/view/delete + `reg_temp` cleanup + DB `PRAGMA rekey` rotation tests + physical `OPPO CPH2455` camera/gallery/file-picker attachment tests pass.

### M01.6 — Android Security Hardening & Full Regression Sign-Off
- **Scope:** Configure `android:allowBackup="false"` and Android 12+ data extraction rules (`android/app/src/main/res/xml/`), implement centralized redacted `AppLogger` replacing silent `catch (_)` blocks, add optional local PIN/Biometric App Lock setting (`local_auth`, if approved in §14), run full regression & release APK verification on `OPPO CPH2455`.
- **Files Likely to Change:** `AndroidManifest.xml`, `res/xml/data_extraction_rules.xml`, `lib/core/utils/app_logger.dart`, catch blocks across services, security regression tests.
- **Dependencies:** M01.2–M01.5.
- **Risks:** Missing ProGuard/R8 rules for release APK (`flutter_secure_storage` / `local_auth`).
- **Tests & Completion Criteria:** `flutter analyze` zero issues, full test suite green, signed-debug/release APK verified end-to-end on `OPPO CPH2455`.

---

## 14. Explicit Decisions Requiring User Approval

Before beginning **Milestone 01.2**, confirm the following architectural decisions:

1. **Primary DB Direction (`Drift + sqlite3mc` with M01.2 Gate):** Approve proceeding with `drift` + `sqlite3` (`source: sqlite3mc` native build hooks) as primary target, with pre-authorized fallback only if M01.2 hits an unresolvable AGP `9.3.1` / NDK hook blocker.
2. **Cipher Mode Selection (`sqlite3mc`):** Choose **`chacha20`** (default, faster mobile software performance, built-in Poly1305 page auth) vs **`sqlcipher` (`legacy = 4`)** (standard AES-256-CBC+HMAC-SHA512 if external desktop DB browser inspection with standard SQLCipher tools is desired). *Recommendation: `sqlcipher` (`legacy = 4`) if judge/dev inspection via SQLCipher DB Browser is helpful; otherwise `chacha20` default.*
3. **Demo Lock Posture for IMPULSE Finals:** Should optional local App Lock (Device PIN / Biometrics before opening Patient Home or editing Emergency Permissions) be **OFF by default** (so IMPULSE judges can switch roles smoothly, with a visible Security toggle in Patient Profile to demonstrate locking), or **ON by default**?
4. **Legacy Plaintext File Retention After Verified Encryption Migration:** Approve deleting legacy unencrypted `hitaayus_documents/` & `hitaayus_avatars/` plaintext copies immediately *after* SHA-256 `.enc` decrypt verification succeeds (while retaining `hitaayus_db/*.hive` temporarily as migration backup, OR also purging `hitaayus_db/*.hive` cleanly after a stabilization window).
5. **External PDF Viewing Scope in M01 vs M02:** In-memory PDF rendering (e.g., `pdfrx`) is the only secure way to view encrypted medical PDFs without writing plaintext temporary files to OS cache for external apps; confirm whether in-app PDF viewing stays scoped to M01.5/M02 or remains a separate UI checkpoint.
