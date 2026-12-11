# Hitaayus Development Roadmap

This roadmap outlines the incremental delivery plan for the Hitaayus frontend prototype.

## Milestone 01 — Project Foundation (Completed)

- Flutter project setup & cross-platform dependency configuration (`flutter_riverpod`, `go_router`, `hive_ce`, `hive_ce_flutter`, `qr_flutter`, `mobile_scanner`, `file_picker`, `path_provider`, `image_picker`)
- Feature-first directory layout (`app/`, `core/`, `data/`, `features/`, `shared/`)
- Centralized clinical design system (`AppColors`, `AppSpacing`, `AppTypography`, `AppTheme`) and reusable UI primitives
- Hive CE initialization, 11 domain models, repository abstractions, and one-time fictional demo data seeding
- GoRouter 12-route foundation, Splash screen, Role Selection screen, and structured placeholder dashboards
- Verification via `dart format`, `flutter analyze`, and unit/widget tests

## Milestone 02 — Patient Onboarding, Authentication Simulation & Profile Management

- Interactive onboarding walkthrough (`/onboarding`)
- Simulated local patient authentication and multi-profile switcher (`/auth/patient`)
- Full patient registration and profile editing (`/patient/profile`) persisted in Hive CE
- Local avatar upload via `image_picker` + `path_provider`
- Emergency contact CRUD management

## Milestone 03 — Medical History Management

- Tabbed Medical History workspace (`/patient/medical-history`)
- Create, edit, and archive workflows for medical conditions, allergies (with severity alerts), active medications, and previous surgeries
- Prescription & diagnostic report attachment workflows using `file_picker` and local file storage via `path_provider`

## Milestone 04 — Emergency Profile, QR Token & Responder Access

- Patient Emergency Profile & granular field-level consent toggles (`/patient/emergency-profile`)
- Opaque `emergencyTokenId` QR generation using `qr_flutter` (zero PHI inside QR payload)
- Emergency Responder QR scanner (`/responder/scanner`) via `mobile_scanner` plus manual token input fallback
- Authorized Emergency Access Result view (`/responder/access-result`) with automatic `EmergencyAccessLog` persistence

## Milestone 05 — Administrator Governance & Prototype Polish

- Administrator audit log viewer with filtering and responder badge attribution (`/admin`)
- Demo dataset reset / seed restoration tools
- Responsive tablet & mobile polish, accessibility review, and end-to-end verification on Android and iOS targets
