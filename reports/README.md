# Project Reports

This directory contains the academic and technical reports produced during the development of **Mobile MiniP**, an attendance management application for the Faculty of Sciences and Technology of Marrakech (FST Marrakech).

## Reports Overview

| No. | Report | Description | Status |
|---|---|---|---|
| 01 | [Requirements Specification](01-requirements-specification/README.md) | Functional requirements and specifications (official Cahier des Charges) | Draft |
| 02 | [UI Mockups](02-ui-mockups/README.md) | Initial UI design and HTML mockups | Draft |
| 03 | [Flutter UI Design](03-flutter-ui-design/README.md) | Flutter interface prototype, design system and screenshots | Draft |
| 04 | [Firebase Integration](04-firebase-integration/README.md) | Firebase (Auth, Firestore), FastAPI backend and AI services integration | Pending |
| 05 | [Testing and Validation](05-testing-validation/README.md) | Test procedures, automated suites, results and validation | Draft |
| 06 | [Final Presentation](06-final-presentation/README.md) | Final project presentation and live demonstration | Pending |

## Report Structure

Each report has its own directory containing:

- `README.md`: report information, scope, contributors and status.
- `assets/`: supporting images, screenshots, diagrams and other materials.

## Project Technology

- **Flutter and Dart** are the approved mobile application technologies.
- **Firebase Authentication**, **Cloud Firestore**, and the **FastAPI AI service** are part of the target architecture specified by the official Cahier des Charges (v1.2).
- Detailed architectural choices remain subject to team and supervisor validation where applicable (see [2026-12-05-flutter-firebase-design.md](../docs/superpowers/specs/2026-12-05-flutter-firebase-design.md), marked `Draft for approval`).
- Actual Firebase and FastAPI integrations are **not yet implemented** in the audited worktree; the current Flutter prototype runs in memory via `MockAppState`.

Technical implementation details must remain consistent with the decisions validated by the project team and supervisor.

## Documentation Principles

- The official Cahier des Charges remains the source of truth for functional requirements.
- Reports must describe actual work and verified results.
- Pending work must be explicitly identified.
- Contributors must be credited accurately.
- No credentials, API keys, tokens or personal data may be committed.
- Existing project documentation and source files must not be duplicated unnecessarily.

## Status Definitions

- **Pending**: Not yet prepared.
- **Draft**: Initial version available.
- **In Review**: Submitted for review.
- **Completed**: Finalized and validated.

---

**Project:** Mobile MiniP  
**Institution:** Faculty of Sciences and Technology of Marrakech (FST Marrakech)
