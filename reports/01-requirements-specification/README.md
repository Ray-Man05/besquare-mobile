# 01 — Requirements Specification

**Project:** Mobile MiniP — Système Intelligent de Gestion des Absences  
**Institution:** Université Cadi Ayyad — Faculté des Sciences et Techniques de Marrakech (FST Marrakech)  
**Academic Year:** 2026–2027  
**Status:** Draft  
**Team Contributors:** ELOUZI Salmane, HACH Mohamed Aniss, IDRISSI LABKHATI Walid, JAOUHARI Rayane, LUWI Mafuleti

---

## Scope

This report documents the functional requirements, non-functional constraints, feasibility findings, and conceptual data modeling for **Mobile MiniP**, an attendance and absence management application.

The official source of truth for all functional requirements is:
- [Official Cahier des Charges (v1.2 — 5 December 2026)](../../docs/cahier_des_charges.md) (HTML version: [cahier_des_charges.html](../../docs/cahier_des_charges.html))

## Official Functional Summary (per Cahier des Charges v1.2)

### User Roles
- **Administrateur:** Manages user accounts, roles, permissions, students, teachers, and classes.
- **Enseignant:** Views assigned classes and student rosters, creates and closes attendance sessions (fixed duration or open with a maximum duration), records/updates attendance (present, absent, late), reviews student complaints, and consults attendance history and statistics.
- **Étudiant:** Consults personal attendance history, receives absence notifications, submits absence complaints (*réclamations*), and tracks complaint decisions.

### Core & Smart Workflows
- **Attendance Sessions & Timestamps:** Sessions record start/end timestamps; attendance entries include timestamps to support lateness tracking.
- **Complaints Workflow:** Absence recorded → student notified → student submits complaint → teacher accepts or rejects → attendance updated if accepted.
- **Smart Attendance Assistance:** Facial recognition (camera scan) and voice recognition (microphone/speech-to-text) are scoped as teacher-assisted proposals. Per the Cahier des Charges, raw photos/audio are not retained, biometric participation requires revocable consent (Law 09-08 / CNDP Délibération n° 478-2013), and **every automated proposal must be validated by the teacher** (`checked_by_human = true`).

## Technical Implementation Decisions (Separate from Functional Scope)

### Target Stack & 4-Week Milestone Plan
- **Approved Mobile Technology:** **Flutter and Dart** are approved for the mobile application.
- **Target Backend & AI Technologies (Cahier des Charges v1.2):** Firebase Authentication, Cloud Firestore, a FastAPI service (with facial recognition and SQLite embedding persistence), and `speech_to_text` are described in [docs/cahier_des_charges.md](../../docs/cahier_des_charges.md) as part of the target technical solution; they are not classified here as independently approved in the same way as Flutter and Dart.
- **Draft Architecture Status:** The detailed architecture document dated 5 December 2026 ([2026-12-05-flutter-firebase-design.md](../../docs/superpowers/specs/2026-12-05-flutter-firebase-design.md)) remains marked **`Draft for approval`**.
- **Delivery Prioritization:** Prioritized delivery across the 4-week milestone plan focuses on the core end-to-end flow (*parcours d'or*), while PDF reports, email notifications, anomaly detection, QR codes, and FCM push notifications are documented as deferred items if time is limited.

## Existing Repository Sources

| Artifact | Purpose | Link |
|---|---|---|
| Official Cahier des Charges (Markdown) | Functional and technical specification (v1.2) | [docs/cahier_des_charges.md](../../docs/cahier_des_charges.md) |
| Official Cahier des Charges (HTML) | Formatted version of the specification | [docs/cahier_des_charges.html](../../docs/cahier_des_charges.html) |
| Conceptual Class Diagram | Core domain entities and relationships (Mermaid) | [class_diagram.md](../../class_diagram.md) |
| Flutter + Firebase Design Spec | Architecture pivot and constraints (5 Dec 2026) | [2026-12-05-flutter-firebase-design.md](../../docs/superpowers/specs/2026-12-05-flutter-firebase-design.md) |
| Research Index & Feasibility | Prior-art, face/voice libs, notifications, feasibility | [docs/research/index.html](../../docs/research/index.html) / [feasibility.md](../../docs/research/feasibility.md) |

## Assets Directory

- `assets/diagrams/` — Reserved for exported UML use-case, class, and workflow diagrams (currently empty).
- `assets/figures/` — Reserved for requirement matrices and feasibility comparison figures (currently empty).

## Pending Work

- Export rendered use-case and class diagrams into `assets/diagrams/`.
- Create the missing `docs/firestore_schema.md` file referenced by [docs/cahier_des_charges.md](../../docs/cahier_des_charges.md) (or align the reference).
- Reconcile minor wording discrepancies in the source specification (e.g., *navy/gold* vs. actual *navy/crème* palette, *five screens* vs. 7 HTML mockups / 11 Flutter screen files) in coordination with the team and supervisor.
- Compile the standalone requirements specification report when finalized.

---
*Parent index: [reports/README.md](../README.md)*
