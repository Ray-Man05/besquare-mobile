# 02 — UI Mockups

**Project:** Mobile MiniP — Système Intelligent de Gestion des Absences  
**Institution:** Université Cadi Ayyad — Faculté des Sciences et Techniques de Marrakech (FST Marrakech)  
**Academic Year:** 2026–2027  
**Status:** Draft  
**Team Contributors:** ELOUZI Salmane, HACH Mohamed Aniss, IDRISSI LABKHATI Walid, JAOUHARI Rayane, LUWI Mafuleti

---

## Scope

This report documents the **initial UI design and static HTML mockups** created as the visual reference prior to and alongside the Flutter prototype.

> **Classification Note:** A 27-page PDF previously stored under `02-ui-mockups/assets/mockups/Mobile-MiniP-UI-Mockups-Report.pdf` documents the **Flutter prototype architecture and Flutter app screenshots** rather than the HTML mockups. It has been reclassified under [03 — Flutter UI Design](../03-flutter-ui-design/README.md) as [Mobile-MiniP-Flutter-UI-Design-Report.pdf](../03-flutter-ui-design/assets/Mobile-MiniP-Flutter-UI-Design-Report.pdf) and is no longer treated as the deliverable for this report.

## Existing HTML Mockups (`mobile/mockups/`)

Seven static HTML mockup files exist in the repository and serve as the initial UI reference (do not duplicate or move):

| Mockup Ref. | Screen Title (from HTML) | Target Role | Source File |
|---|---|---|---|
| Maquette 5.1 | Page de login | Shared | [login.html](../../mobile/mockups/login.html) |
| Maquette 5.2 | Dashboard Enseignant | Teacher | [teacher_dashboard.html](../../mobile/mockups/teacher_dashboard.html) |
| Maquette 5.3 | Détail Étudiant | Teacher / Admin | [student_detail.html](../../mobile/mockups/student_detail.html) |
| Maquette 5.4 | Historique des Sessions | Teacher | [session_history.html](../../mobile/mockups/session_history.html) |
| Maquette 5.5 | Détails d'une Séance | Teacher | [session_details.html](../../mobile/mockups/session_details.html) |
| Maquette 5.6 | Dashboard Administrateur | Administrator | [admin_dashboard.html](../../mobile/mockups/admin_dashboard.html) |
| Maquette 5.7 | Espace Étudiant | Student | [student_home.html](../../mobile/mockups/student_home.html) |

## Relationship to Report 01 and Report 03

- **From Requirements ([01-requirements-specification](../01-requirements-specification/README.md)):** Section 5.1 of [docs/cahier_des_charges.md](../../docs/cahier_des_charges.md) cites `mobile/mockups/` as the visual reference (Figures 5.1–5.5 originally; expanded to 7 HTML mockups covering all three roles).
- **To Flutter Implementation ([03-flutter-ui-design](../03-flutter-ui-design/README.md)):** The HTML mockups were subsequently implemented and expanded in Flutter (`mobile/app/`), adding detail pages (`class_detail.dart`, `teacher_detail.dart`), shared `settings_screen.dart`, `complaint_dialog.dart`, light/dark themes, and in-memory demonstration state.

## Assets Directory

- `assets/mockups/` — Reserved for static mockup exports/wireframes (currently empty after PDF reclassification).
- `assets/figures/` — Reserved for navigation flow diagrams and HTML-to-Flutter comparison figures (currently empty).

## Pending Work

- Capture rendered previews of the 7 HTML mockups in `mobile/mockups/` if visual figures are needed for the final academic document.
- Document early layout choices, role-based navigation flows, and differences between the 7 HTML mockups and the expanded Flutter UI.
- Write the dedicated UI Mockups summary report.

---
*Parent index: [reports/README.md](../README.md)*
