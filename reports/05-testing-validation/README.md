# 05 — Testing and Validation

**Project:** Mobile MiniP — Système Intelligent de Gestion des Absences  
**Institution:** Université Cadi Ayyad — Faculté des Sciences et Techniques de Marrakech (FST Marrakech)  
**Academic Year:** 2026–2027  
**Status:** Draft  
**Team Contributors:** ELOUZI Salmane, HACH Mohamed Aniss, IDRISSI LABKHATI Walid, JAOUHARI Rayane, LUWI Mafuleti

---

## Scope

This report covers the testing strategy, automated unit and widget tests, integration testing (once Firebase and the FastAPI/AI service are connected), functional validation of the core user workflows (*parcours d'or*), and Android APK verification.

## Existing Flutter Test Suites (`mobile/app/test/`)

Inspection of `mobile/app/test/` shows **5 existing test files** (811 lines total, containing 40 test definitions: 15 `test` and 25 `testWidgets` cases):

| Test File | Lines | Test Definitions | Covered Scope (Observed in Source) | Source Link |
|---|---|---|---|---|
| `widget_test.dart` | 23 | 1 `testWidgets` | Launches `SmartAbsenceApp` and verifies `LoginScreen` text | [widget_test.dart](../../mobile/app/test/widget_test.dart) |
| `all_screens_test.dart` | 345 | 12 `testWidgets`, 6 `test` (9 groups) | Role-based login (`LoginScreen`), `TeacherDashboard`, `SessionDetails`, `StudentHome`, `StudentDetail`, `SessionHistory`, `AdminDashboard`, `Models`, `DemoData & MockAppState` | [all_screens_test.dart](../../mobile/app/test/all_screens_test.dart) |
| `mock_app_state_test.dart` | 171 | 9 `test` | `MockAppState` and `DemoData` data-layer operations (class roster sync, role updates, user deletion cascade, duplicate class prevention, session creation, complaint deduplication/review) | [mock_app_state_test.dart](../../mobile/app/test/mock_app_state_test.dart) |
| `student_navigation_test.dart` | 170 | 7 `testWidgets` | Student read-only `SessionDetails`, absence complaint submission flow, navigation from `StudentHome` and absence alerts | [student_navigation_test.dart](../../mobile/app/test/student_navigation_test.dart) |
| `detail_pages_test.dart` | 102 | 5 `testWidgets` | `ClassDetail`, `TeacherDetail`, and admin navigation from `AdminDashboard` tabs | [detail_pages_test.dart](../../mobile/app/test/detail_pages_test.dart) |

> **Execution Verification Notice:** These five test files have been **inspected in source**, but **have not been executed during this documentation pass**. No pass/fail status is claimed here until `flutter test` is run and the output is recorded under `assets/test-results/`.

## Assets Directory

- `assets/test-results/` — Reserved for `flutter test` execution logs, coverage summaries, and backend/AI test outputs (currently empty).
- `assets/screenshots/` — Reserved for Android device validation screenshots and error-handling verification (currently empty).

## Pending Work

- Execute `flutter test` in `mobile/app/` and archive verified, timestamped test results in `assets/test-results/`.
- Add integration and end-to-end tests once Firebase Auth, Cloud Firestore, and the FastAPI AI service are wired (Report 04).
- Validate the full *parcours d'or* on a physical Android device and document the release APK build verification.
- Document any known bugs, edge cases, and non-functional validation (biometric consent, offline behavior, theme/scaling checks).

---
*Parent index: [reports/README.md](../README.md)*
