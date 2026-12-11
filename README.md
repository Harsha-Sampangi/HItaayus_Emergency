# Hitaayus – Emergency & Medical History Management

> **Interactive Frontend Prototype Disclaimer:** Hitaayus is a local-first Flutter demonstration prototype using fictional sample data stored strictly on-device. It is **not** a production healthcare application and has no remote backend, cloud database, or live authentication.

## Overview

Hitaayus demonstrates two primary modules across three user roles (**Patient**, **Emergency Responder**, and **Administrator**):

1. **Medical History Management** — Organizing patient profiles, conditions, allergies, medications, surgical records, prescriptions, and diagnostic reports locally.
2. **Emergency Information Access** — Consent-controlled emergency triage access via QR reference tokens and local audit logging.

### Privacy-by-Design QR Rule

Emergency QR codes in Hitaayus encode **only an opaque `emergencyTokenId` reference** (never raw medical data or personal health details). When scanned by a responder, the app resolves permitted fields locally against the patient's `EmergencyPermission` settings.

## Technology Stack

- **Flutter & Dart** (Cross-platform Android & iOS, Material 3 via `material_ui`)
- **Riverpod (`flutter_riverpod`)** — State management and dependency injection
- **GoRouter (`go_router`)** — Declarative route navigation
- **Hive CE (`hive_ce`, `hive_ce_flutter`)** — Local persistent key-value box storage
- **QR & Media Tooling** — `qr_flutter`, `mobile_scanner`, `file_picker`, `path_provider`, `image_picker` (configured for upcoming milestones)

## Project Structure

```text
lib/
  main.dart                 # ProviderScope entrypoint
  app/
    app.dart                # MaterialApp.router root widget
    router/                 # GoRouter paths and route definitions
    theme/                  # Centralized colors, spacing, typography, ThemeData
  core/
    constants/              # App constants and UserRole enum
    services/               # Riverpod providers and bootstrap wiring
    utils/                  # Date formatting and responsive breakpoints
    widgets/                # ResponsiveScaffoldBody and PlaceholderFeatureScreen
  data/
    local/                  # Hive CE initialization, box names, and fictional seed data
    models/                 # Immutable domain models with Map serialization
    repositories/           # Abstract repository contracts and Hive CE implementations
  features/
    onboarding/             # Splash, Prototype Overview, and Role Selection screens
    authentication/         # Patient auth simulation route placeholder
    patient/                # Patient Dashboard & Profile placeholders
    medical_history/        # Medical History placeholder
    emergency/              # Emergency Profile & QR permission placeholder
    responder/              # Responder Dashboard, QR Scanner, and Access Result placeholders
    admin/                  # Administrator Dashboard placeholder
  shared/
    components/             # SurfaceCard, StatusPill, SectionHeader, PrototypeBanner
    widgets/                # HitaayusLogo, AppLoadingState, AppEmptyState, AppErrorState
```

## Milestone 01 Scope

Milestone 01 establishes:
- Flutter project foundation and verified dependency configuration
- Feature-first directory architecture
- Centralized light clinical design system (white/off-white surfaces, teal & medical-blue accents)
- Hive CE initialization and first-launch fictional demo data seeding
- Repository abstractions and domain models for all 11 healthcare entities
- Riverpod provider graph and GoRouter configuration across all 12 planned routes
- Splash screen, Role Selection screen, and structured placeholder dashboards/screens

## Running the Application

1. Fetch dependencies:
   ```bash
   flutter pub get
   ```
   *(In offline or cached environments, run `flutter pub get --offline`.)*
2. Run static analysis and tests:
   ```bash
   flutter analyze
   flutter test
   ```
3. Launch on an available device or emulator:
   ```bash
   flutter run
   ```

## Additional Documentation

- [Architecture Guide](docs/ARCHITECTURE.md)
- [Development Roadmap](docs/DEVELOPMENT_ROADMAP.md)
