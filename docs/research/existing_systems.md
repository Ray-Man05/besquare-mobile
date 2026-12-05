# Research: Existing Attendance Management Systems

**Date:** 5 December 2026  
**Phase:** 1 — Research and preparation (Cahier des Charges §4.1, §7.1)  
**Task:** T-1.1 — Survey open-source and commercial attendance systems  
**Verification:** Primary sources consulted on 5 December 2026. GitHub metrics come from the GitHub REST API; prices come from vendor pages. Star counts and prices are snapshots and will change.

## Executive summary

1. Mature attendance features exist in school ERPs and LMS platforms, but **none implements the Cahier des Charges workflow**: teacher-initiated session, AI proposal, mandatory human validation, student complaint, review, and correction.
2. Open-source options are **full platforms** (Moodle, Gibbon, OpenEduCat). Reusing their code means adopting PHP/Odoo stacks and their data models. Their value here is domain and UX reference, not code reuse.
3. Commercial systems are **institution-wide and priced per active student** (Classe365 Core: $100/month for 1–100 students). Most others still quote on request. None is designed for a 2–3 student project or for the FST Marrakech context.
4. Morocco already has **Massar** for schools and **Apogée** for universities. Both manage student records; neither captures classroom presence automatically, and neither exposes a documented public API for this use case.
5. The project should therefore build a **focused attendance module** and integrate with existing systems through export/import, not by forking an ERP.

> **Stack update — 5 December 2026.** The professor has made **Flutter/Dart mandatory** and set four weekly milestones ending with a demo in the week of 28 December. The recommendation is now **Flutter + Firebase (Authentication/Firestore) + a thin FastAPI AI service**. React Native is no longer a fallback, and the PostgreSQL-first backend is retired. See `docs/superpowers/specs/2026-12-05-flutter-firebase-design.md`.

## Open-source systems

| System | Stack | Attendance capabilities | License | Maintenance (5 Dec 2026) | Fit |
|--------|-------|-------------------------|---------|--------------------------|-----|
| **Moodle Attendance** `(mod_attendance)` | PHP, MySQL | Session log per course, student self-report option, reports, optional grade | GPL-3.0 (Moodle ecosystem) | 91 stars; last push 4 Dec 2026; supports Moodle 4.5–5.3 | Plugin only; useful reference for sessions and reports |
| **Gibbon** | PHP, MySQL | Form-group and individual attendance, recent/full history, future absences, evacuation reports, parent view | GPL-3.0 | 646 stars; last push 4 Dec 2026 | Full school platform; too broad for this project |
| **OpenEduCat** | Python (Odoo), PostgreSQL | Attendance inside a full education ERP (students, faculty, courses, exams) | LGPL-3.0 (per repository `LICENSE`) | 919 stars; last push 25 Nov 2026 | Heavy ERP; Odoo 16 module, not a mobile-first attendance tool |
| **Fedena** | Ruby on Rails, MySQL | Historical student information and attendance | Proprietary / open-core | Original `foradian/fedena` repository unmaintained since 2012 | Not a reliable current open-source option |

**Biometrics:** none of the four ships production-grade face or voice attendance. Any biometric claim would require a separate integration and a separate legal review.

### What is worth borrowing

- **Session model:** a session belongs to a course/class, has a date/time, a state (open/closed), and a roster snapshot.
- **Status model:** present / absent / late / excused, with a reason and an audit trail.
- **Reporting:** per-student history and per-session summary; export for administration.
- **Parent/student view:** Gibbon's parent visibility is a good pattern for the student complaint screen.
- **Self-check-in:** Moodle's optional student self-report is a reminder that the student side can be a first-class flow, not only a teacher tool.

Do **not** copy GPL/LGPL code into a differently licensed project without checking compatibility. The safer route is to reimplement the small set of features the Cahier actually requires.

## Commercial / SaaS systems

| System | Scope | Attendance / biometrics | Pricing model | Relevance |
|--------|-------|------------------------|---------------|-----------|
| **Classe365** | SIS + LMS + admissions + billing | Attendance included; no native face recognition | Vendor page: **Core $100/month for 1–100 active students**, $250/month for 101–250; unlimited teachers/parents/staff; 15-day trial [S7] | Good feature benchmark; not affordable or controllable for this project |
| **MyClassCampus** | Mobile campus app for schools | Attendance; biometric hardware integration (fingerprint/face) | Quote only | Shows the biometric hardware model; depends on devices and vendor |
| **PowerSchool** | K-12 SIS | Attendance, grades, analytics | Enterprise subscription | US K-12 focus; not a fit |
| **Infinite Campus** | K-12 SIS | Attendance, grading, parent portal | Enterprise subscription | Same; useful only as a feature reference |

The commercial market confirms two things: attendance is usually a **module inside a larger SIS**, and biometric attendance is usually **hardware-based** (turnstiles, fingerprint terminals), not a phone camera scanning a classroom.

## Moroccan context

| System | Operator | Scope | Attendance relevance | Integration reality |
|--------|----------|-------|----------------------|---------------------|
| **Massar** | Ministry of National Education (MEN) | School information system for primary/secondary education; registration, schooling path, grades, absences | Students and parents can consult absences through **Moutamadris** [S11] | No documented public API for third-party classroom capture; export/import only |
| **Apogée** | AMUE (France), deployed in Morocco | University scolarité: administrative and pedagogical registration, exams, grades, diplomas | Does **not** capture classroom presence; it is a scolarité system, not an attendance terminal [S12][S13] | Proprietary; integration would be export-based, not a plugin |

**Key point:** Massar covers schools, not universities. Apogée covers universities, including most Moroccan universities, but it manages **scolarité** (registration, exams, grades), not live classroom attendance. FST Marrakech therefore has a genuine gap at the classroom layer, but any integration with Apogée must be planned as a controlled export (CSV/Excel) rather than an assumed API.

## Gap analysis against the Cahier des Charges

| Requirement | Moodle | Gibbon | OpenEduCat | Classe365 | Massar/Apogée |
|-------------|--------|--------|------------|-----------|---------------|
| Session with start + duration, or open until stopped | Partial | Partial | Partial | Partial | No |
| Timestamp-driven late calculation | No | Partial | Partial | Partial | No |
| Face scan proposes matches, teacher validates | No | No | No | No | No |
| Voice roll call with FR/AR roster matching | No | No | No | No | No |
| Student complaint → notification → review → correction | Partial | Partial | Partial | Partial | No |
| Consent-aware biometric storage (embeddings only) | N/A | N/A | N/A | N/A | N/A |
| Mobile-first teacher workflow | Partial | Partial | No | Yes | No |

The differentiator is not the attendance table. It is the **human-in-the-loop workflow** and the **privacy-aware biometric design**.

## Recommendation

| Component | Choice | Rationale |
|-----------|--------|-----------|
| Auth and app data | **Firebase Authentication + Cloud Firestore** | Zero backend CRUD; real-time updates and offline cache; Spark plan covers the demo |
| AI API | **Python FastAPI + `face_recognition`** | Reuses the working prototype; a separate service keeps biometric data out of Firestore |
| Mobile | **Flutter 3.50.2 / Dart 3.14.2** | Mandatory; strong camera/audio plugins; matches the professor's chapters |
| Attendance capture | **Manual first**, QR as a stretch | Works without biometrics, covers consent refusals, and de-risks the demo |
| Face | Server-side recognition, teacher validated | See T-1.2; do not claim on-device identity recognition |
| Voice | On-device `speech_to_text` (French), server `faster-whisper` optional | See T-1.3; Darija accuracy is not sufficient for automatic marking |
| Notifications | **Firestore in-app + FCM**, email deferred | See T-1.4; the in-app record is the source of truth |
| Integration | CSV/Excel export for Apogée/Massar | No public API is documented for this use case |

## What can be reused from this repository

- `face_test/face_recognition_demo.py` — working enrollment and recognition prototype (server-side only).
- `backend/app/models.py` — SQLAlchemy schema for users, sessions, presence, complaints, videos, face templates.
- `docs/cahier_des_charges.md` — refined requirements (v1.1).
- `mobile/mockups/` — Figures 5.1–5.5 wireframes.
- `class_diagram.md` — entity model and field names.

## What must be built

- Authentication and role-based access (admin, professor, student).
- Class/roster management and session lifecycle.
- Manual and QR pointage with late calculation.
- Optional face enrollment and classroom scan, with teacher validation.
- Optional voice roll call, with teacher validation.
- Complaint workflow and attendance correction.
- Statistics and PDF/CSV reports.
- Consent, retention, and audit features required by Law 09-08/CNDP.

## Sources

- [S1] Moodle Attendance repository — https://github.com/danmarsden/moodle-mod_attendance
- [S2] Moodle Attendance README (supported Moodle branches, purpose) — https://raw.githubusercontent.com/danmarsden/moodle-mod_attendance/master/README.md
- [S3] Gibbon attendance features — https://gibbonedu.org/features/people/attendance/
- [S4] Gibbon core repository — https://github.com/GibbonEdu/core
- [S5] OpenEduCat repository — https://github.com/OpenEduCat/openeducat_erp
- [S6] OpenEduCat license — https://github.com/OpenEduCat/openeducat_erp/blob/master/LICENSE
- [S7] Classe365 pricing page (Core plan, active-student bands) — https://www.classe365.com/pricing
- [S8] MyClassCampus — https://www.myclasscampus.com/
- [S9] Massar authentication portal — https://massar.men.gov.ma/
- [S10] Massar services portal — https://massarservice.men.gov.ma/
- [S11] Moutamadris student space (absences, grades, timetable) — https://e-service.ma/services/moutamadris/
- [S12] AMUE — Apogée product page — https://www.amue.fr/offre-de-solutions-et-services/solutions-et-services/logiciels-si/apogee
- [S13] Apogée (logiciel), Wikipédia (deployment in 12 of 14 Moroccan universities, proprietary licence) — https://fr.wikipedia.org/wiki/Apog%C3%A9e_(logiciel)

---

*Prepared for Phase 1, Task T-1.1. All URLs verified on 5 December 2026. GitHub star counts and vendor prices are point-in-time values.*
