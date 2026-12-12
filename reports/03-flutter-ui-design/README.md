# 03 — Flutter UI Design

**Project:** Mobile MiniP — Système Intelligent de Gestion des Absences  
**Institution:** Université Cadi Ayyad — Faculté des Sciences et Techniques de Marrakech (FST Marrakech)  
**Academic Year:** 2026–2027  
**Status:** Draft  
**Team Contributors:** ELOUZI Salmane, HACH Mohamed Aniss, IDRISSI LABKHATI Walid, JAOUHARI Rayane, LUWI Mafuleti

---

## Scope

This report documents the **Flutter/Dart mobile prototype** located in `mobile/app/`, including its architecture, design system, themes, navigation, implemented screens, and prototype screenshots.

**Implementation Boundary:** At the current prototype stage documented here, `mobile/app/` runs exclusively against in-memory demonstration data ([demo_data.dart](../../mobile/app/lib/mock_data/demo_data.dart)) managed by [mock_app_state.dart](../../mobile/app/lib/mock_data/mock_app_state.dart). Remote Firebase and FastAPI integrations are not yet connected in [pubspec.yaml](../../mobile/app/pubspec.yaml).

## Existing Report PDF

- [Mobile-MiniP-Flutter-UI-Design-Report.pdf](assets/Mobile-MiniP-Flutter-UI-Design-Report.pdf) (27 pages, LaTeX, dated 8 December 2026)

> **Accuracy Note on Existing PDF:** This document was relocated from `02-ui-mockups/assets/mockups/`. While its LaTeX cover page is still labeled *"Cahier de Charges"* (and running headers say *"Cahier de Projet"*), its actual content describes the **Flutter prototype architecture** (Chapter 1) and **20 figure groups of Flutter app screenshots** (Chapter 2) running on `demo_data.dart`. Not every feature or backend component mentioned in the text is integrated yet (for example, `backend/app/models.py` and `face_test/` are referenced as separate/unconnected prototypes).

## Flutter Prototype Architecture (`mobile/app/`)

- **Entry & Routing:** [main.dart](../../mobile/app/lib/main.dart) configures `ChangeNotifierProvider<MockAppState>`, light/dark `ThemeMode`, clamped text scaling (`maxScaleFactor: 1.3`), named routes (`/login`, `/teacher-dashboard`, `/student-home`, `/session-history`, `/admin-dashboard`, `/settings`), and `onGenerateRoute` for detail views (`/session-details`, `/student-detail`, `/class-detail`, `/teacher-detail`).
- **Domain Models (`mobile/app/lib/models/`):** Immutable models with `copyWith`, `fromMap`, and `toMap` serialization hooks:
  - [user.dart](../../mobile/app/lib/models/user.dart), [classe.dart](../../mobile/app/lib/models/classe.dart), [seance.dart](../../mobile/app/lib/models/seance.dart), [presence.dart](../../mobile/app/lib/models/presence.dart), [reclamation.dart](../../mobile/app/lib/models/reclamation.dart), [app_notification.dart](../../mobile/app/lib/models/app_notification.dart).
- **Mock State Layer (`mobile/app/lib/mock_data/`):**
  - [mock_app_state.dart](../../mobile/app/lib/mock_data/mock_app_state.dart) and [demo_data.dart](../../mobile/app/lib/mock_data/demo_data.dart).
- **Design System & Reusable Widgets (`mobile/app/lib/widgets/`):**
  - [app_theme.dart](../../mobile/app/lib/widgets/app_theme.dart): *navy / crème* palette (`kPrimary = 0xFF2F466F`, `kAccent = 0xFFE4E3BC`), light and dark theme definitions, `Urbanist` primary font, and `GeistMono` secondary font for metadata/timestamps.
  - [app_icons.dart](../../mobile/app/lib/widgets/app_icons.dart): `PhosphorLight` and `PhosphorFill` icon fonts.
  - [ui.dart](../../mobile/app/lib/widgets/ui.dart), [kpi_card.dart](../../mobile/app/lib/widgets/kpi_card.dart), [status_badge.dart](../../mobile/app/lib/widgets/status_badge.dart), [empty_state.dart](../../mobile/app/lib/widgets/empty_state.dart).
- **Screens (`mobile/app/lib/screens/` — 11 files: 10 screen-related views and 1 modal dialog):**
  - Shared: [login_screen.dart](../../mobile/app/lib/screens/login_screen.dart), [settings_screen.dart](../../mobile/app/lib/screens/settings_screen.dart), [complaint_dialog.dart](../../mobile/app/lib/screens/complaint_dialog.dart)
  - Student: [student_home.dart](../../mobile/app/lib/screens/student_home.dart)
  - Teacher: [teacher_dashboard.dart](../../mobile/app/lib/screens/teacher_dashboard.dart), [session_details.dart](../../mobile/app/lib/screens/session_details.dart), [session_history.dart](../../mobile/app/lib/screens/session_history.dart), [student_detail.dart](../../mobile/app/lib/screens/student_detail.dart)
  - Admin: [admin_dashboard.dart](../../mobile/app/lib/screens/admin_dashboard.dart), [class_detail.dart](../../mobile/app/lib/screens/class_detail.dart), [teacher_detail.dart](../../mobile/app/lib/screens/teacher_detail.dart)

## Application Screenshots (`../../screenshots/`)

All 25 PNG captures (`1263×2640` px) reside in the root [screenshots/](../../screenshots/) directory and are linked below without duplication. An existing supplementary archive is also present at [screenshots-8_12_2026.zip](../../screenshots/screenshots-8_12_2026.zip).

### Shared Screens

| Screen | Light Theme | Dark Theme |
|---|---|---|
| Login | [light-01-login.png](../../screenshots/light-01-login.png) | [dark-01-login.png](../../screenshots/dark-01-login.png) |
| Settings | [light-20-parametres.png](../../screenshots/light-20-parametres.png) | — |

### Student Journey

| Screen | Light Theme | Dark Theme |
|---|---|---|
| Student Home / Attendance | [light-02-etudiant-presences.png](../../screenshots/light-02-etudiant-presences.png) | [dark-02-etudiant-presences.png](../../screenshots/dark-02-etudiant-presences.png) |
| Student Complaints | [light-03-etudiant-reclamations.png](../../screenshots/light-03-etudiant-reclamations.png) | — |
| Alerts & Profile | [light-04-etudiant-alertes-profil.png](../../screenshots/light-04-etudiant-alertes-profil.png) | — |
| Session Detail (Present) | [light-05-etudiant-seance-detail.png](../../screenshots/light-05-etudiant-seance-detail.png) | — |
| Session Detail (Absence) | [light-06-etudiant-seance-absence.png](../../screenshots/light-06-etudiant-seance-absence.png) | — |

### Teacher & Session Journey

| Screen | Light Theme | Dark Theme |
|---|---|---|
| Teacher Home | [light-07-enseignant-accueil.png](../../screenshots/light-07-enseignant-accueil.png) | [dark-03-enseignant-accueil.png](../../screenshots/dark-03-enseignant-accueil.png) |
| Sessions List | [light-08-enseignant-seances.png](../../screenshots/light-08-enseignant-seances.png) | — |
| Students List | [light-09-enseignant-etudiants.png](../../screenshots/light-09-enseignant-etudiants.png) | — |
| Complaints List | [light-10-enseignant-reclamations.png](../../screenshots/light-10-enseignant-reclamations.png) | — |
| Session Details (Roll Call) | [light-11-seance-details.png](../../screenshots/light-11-seance-details.png) | [dark-04-seance-details.png](../../screenshots/dark-04-seance-details.png) |
| Session Facial Scan (UI) | [light-12-seance-scan-facial.png](../../screenshots/light-12-seance-scan-facial.png) | — |
| Session History | [light-13-historique-seances.png](../../screenshots/light-13-historique-seances.png) | — |

### Administrator & Detail Views

| Screen | Light Theme | Dark Theme |
|---|---|---|
| Admin Overview | [light-14-admin-apercu.png](../../screenshots/light-14-admin-apercu.png) | [dark-05-admin-apercu.png](../../screenshots/dark-05-admin-apercu.png) |
| Users List | [light-15-admin-utilisateurs.png](../../screenshots/light-15-admin-utilisateurs.png) | — |
| Classes List | [light-16-admin-classes.png](../../screenshots/light-16-admin-classes.png) | — |
| Class Detail | [light-17-detail-classe.png](../../screenshots/light-17-detail-classe.png) | — |
| Teacher Detail | [light-18-detail-enseignant.png](../../screenshots/light-18-detail-enseignant.png) | — |
| Student Detail | [light-19-detail-etudiant.png](../../screenshots/light-19-detail-etudiant.png) | — |

## Assets Directory

- `assets/Mobile-MiniP-Flutter-UI-Design-Report.pdf` — Existing 27-page prototype architecture and screenshot report.
- `assets/theme/` — Reserved for exported color palette and typography documentation (currently empty).
- `assets/figures/` — Reserved for widget tree and navigation diagrams (currently empty).
- `assets/screenshots/` — Kept empty intentionally to avoid duplicating files from `../../screenshots/`.

## Pending Work

- Correct the cover title and headers in the LaTeX source of the PDF when updated for final submission (to match *Flutter UI Design* rather than *Cahier de Charges*).
- Add dedicated Dart/Flutter technical chapters aligned with [chapitre_Dart.pdf](../../docs/chapitre_Dart.pdf) and [chapitre_Flutter.pdf](../../docs/chapitre_Flutter.pdf) (Week 3 deliverable in [docs/cahier_des_charges.md](../../docs/cahier_des_charges.md)).
- Populate `assets/theme/` and `assets/figures/` if supplementary diagrams are prepared.

---
*Parent index: [reports/README.md](../README.md)*
