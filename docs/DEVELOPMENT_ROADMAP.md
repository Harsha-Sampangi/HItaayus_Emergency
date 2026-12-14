# Hitaayus Development Roadmap

This roadmap outlines the incremental delivery plan for the Hitaayus frontend prototype.

## Milestone 01 — Project Foundation (Completed)

- Flutter project setup & cross-platform dependency configuration
- Feature-first directory layout, centralized clinical design system, Hive CE initialization, GoRouter, and Riverpod configuration

## Milestone 02 — Patient Onboarding, Simulated Authentication & Profile Management (Completed)

- Single-page onboarding (`/onboarding`) and simulated patient profile switcher (`/auth/patient`)
- Three-section patient registration (`/patient/register`) with unique non-sequential `HTY-XXXX-XXXX` IDs
- Patient profile management (`/patient/profile`), persistent local photo storage (`image_picker` + `path_provider`), and emergency contacts CRUD

## Milestone 03 — Medical History Management (Completed)

- Patient-isolated Medical History Dashboard (`/patient/medical-history`) with summary metrics and six category cards
- Dedicated list, detail, and validated form experiences for Medical Conditions, Allergies, Medications, Surgical History, Prescriptions, and Diagnostic Reports
- Persistent local PDF/image attachment storage (`file_picker`, `image_picker`, `path_provider`), image zoom preview, graceful PDF/missing-file fallbacks, and automatic cleanup on deletion

## Milestone 04 — Emergency Profile, QR Token, Responder & Admin Access (Completed)

- Patient Emergency Profile (`/patient/emergency-profile`), `qr_flutter` token-only QR generation, token revocation/regeneration, field-level emergency permissions (`/patient/emergency-profile/permissions`), and patient access history (`/patient/emergency-profile/history`)
- Dedicated `EmergencyAccessService` enforcing token validity, revocation checks, responder approval, and field-level permissions outside UI widgets
- Simulated Responder login and verification states (`/responder/auth`, `/responder`), `mobile_scanner` QR scanner with duplicate-scan cooldown + manual token fallback (`/responder/scanner`), and permitted-only Emergency Access Result view (`/responder/access-result`)
- Administrator Responder Registry (Approve/Reject) and filterable Emergency Access Audit History (`/admin`)
- Independent unit tests, Hive persistence tests, and deterministic end-to-end widget tests

## Milestone 05 — Prototype Polish & Platform Verification

- Demo dataset reset / seed restoration tools in Admin console
- Responsive tablet & mobile polish, accessibility review, and end-to-end verification on Android and iOS targets
