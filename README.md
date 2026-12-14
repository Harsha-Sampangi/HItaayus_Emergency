# Hitaayus

Hitaayus is a Flutter prototype for keeping a patient's medical history on a device and sharing selected emergency information with a responder. It demonstrates patient, emergency responder, and administrator workflows on Android, iOS, and the web.

> **Prototype and privacy notice:** This is a local-first demonstration app. It stores fictional demo records and user-entered information locally with Hive CE. It has no cloud backend, server-side account system, or production authentication. Responder sign-in and administrator approval are simulations. Do not use it to store real patient data or make clinical decisions.

## What the app includes

- **Patient profiles:** Create and manage local patient profiles, profile photos, and emergency contacts.
- **Medical history:** Add and review conditions, allergies, medications, surgeries, prescriptions, and diagnostic reports. Records and attached files are associated with a patient profile.
- **Emergency profile:** Create a QR code containing an opaque emergency reference token, revoke or replace the token, choose which categories may be shared, and review access history.
- **Responder workflow:** Use a simulated responder account to scan a QR code or enter a token. Approved responders see only categories allowed by the patient's emergency permissions; denied and granted attempts are recorded locally.
- **Administrator tools:** Review simulated responder accounts and inspect the local emergency-access audit history.

## How emergency access works

The QR code contains a reference such as `HTY-EMG-…`; it does not contain a patient's medical history or personal details. When a responder submits the token, `EmergencyAccessService` checks the responder's approval status, token format and active status, associated patient profile, and the patient's emergency-sharing settings. The service returns a filtered snapshot and records the access decision in the local audit log.

This is a prototype policy flow, not a security boundary for a deployed healthcare system. The app has no remote identity provider, server-side authorization, encrypted sync, or central audit service.

## Technology

- Flutter and Dart
- Riverpod for state management and dependency injection
- GoRouter for navigation
- Hive CE for on-device persistence
- `qr_flutter` and `mobile_scanner` for QR display and scanning
- `image_picker`, `file_picker`, and `path_provider` for local photos and document attachments

## Getting started

### Prerequisites

- Install the Flutter SDK and a compatible Dart SDK.
- Set up at least one target platform: Android, iOS, or a supported browser for web.
- For iOS development, use macOS with Xcode installed. Camera-based QR scanning requires a physical device or a camera-enabled simulator/emulator.

### Install and run

From the project root:

```bash
flutter pub get
flutter run
```

To choose a specific connected device, list available targets and pass its ID:

```bash
flutter devices
flutter run -d <device-id>
```

The first launch seeds a fictional patient, medical history, responders, emergency permissions, and sample audit records into local Hive storage. The patient and responder sign-in screens are demo flows; they do not authenticate against a real service. You can also register a new local patient profile in the app.

### Build

Use the target-specific Flutter build command for a configured platform. For example:

```bash
flutter build apk
flutter build web
```

## Run checks

The repository includes unit, persistence, and widget tests. Run static analysis and the test suite with:

```bash
flutter analyze
flutter test
```

## Project layout

```text
lib/
  main.dart                         App entry point
  app/                              App widget, routing, and theme
  core/                             Shared services, constants, utilities, and widgets
  data/
    local/                          Hive setup, box names, and fictional seed data
    models/                         Patient, medical, responder, and audit models
    repositories/                   Repository contracts and Hive implementations
  features/
    onboarding/                     Onboarding and role selection
    authentication/                 Simulated patient entry
    patient/                        Patient profiles and emergency contacts
    medical_history/                Medical record lists, forms, and details
    emergency/                      Permission management and access enforcement
    responder/                      Responder sign-in, scanning, and access results
    admin/                           Responder review and audit dashboard
  shared/                            Reusable UI components
test/                                Unit and widget tests
docs/                                Architecture and development notes
```

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Development roadmap](docs/DEVELOPMENT_ROADMAP.md)
- [Patient application audit](docs/IMPULSE_PATIENT_APPLICATION_AUDIT.md)
- [Database migration design](docs/MILESTONE_01_1_DATABASE_MIGRATION_DESIGN.md)

## License

No license is currently specified in this repository. Contact the project owner before redistributing or using the code beyond the permissions granted by GitHub.
