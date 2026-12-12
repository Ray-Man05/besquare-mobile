# Mobile MiniP — Smart Absence Management System

> **Project status:** academic project in development. The official *Cahier des Charges* remains the authority for functional scope. Items described as proposals or research topics below must not be treated as approved requirements until verified against that document.

## Implementation tracks

This repository currently keeps two independent Android implementations:

| Track | Location | Technology | Purpose |
|---|---|---|---|
| Flutter | `mobile/app/` | Flutter / Dart | Main cross-platform implementation |
| Native Android | `mobile/native-android/` | Kotlin / XML Views | Parallel native implementation and UI comparison |

The native project is additive. It must not replace, move, or modify the Flutter application. Both tracks should preserve the same validated functional requirements while using their own platform architecture.

### Open the native project

Open **`mobile/native-android/`** in Android Studio. See [the native project guide](mobile/native-android/README.md) for the current setup status and build instructions.

### Native development progress

The native implementation has its own incremental log: [`mobile/native-android/PROGRESS.md`](mobile/native-android/PROGRESS.md). Each phase records what has been completed and explains the Flutter/native differences in simple terms.

## Repository structure

```text
mobile-minip/
├── mobile/
│   ├── app/                 # Existing Flutter application
│   └── native-android/      # Independent Kotlin/XML Android application
├── docs/                    # Shared project documentation
└── README.md
```

## Important scope and preservation rules

- The official *Cahier des Charges* defines the application's functional requirements.
- Do not infer that every idea in this README is an approved feature.
- Facial recognition, voice recognition, QR attendance, anomaly detection, and exports are presented below as proposals or research topics, not as confirmed deliverables.
- Demo data and mock interactions are not production backend functionality.
- Keep Flutter and native Android changes isolated unless a shared documentation change is intentionally made.

---

# Project Draft and Initial Functional Overview

The sections below preserve the repository's initial project notes. They are a working overview and must be checked against the official *Cahier des Charges* before being used as a definitive requirements baseline.

## 1. Project Overview

A student attendance and absence management application with three user roles:

- **Admin:** Manages user accounts, roles, classes, and platform administration.
- **Teacher:** Manages classes, takes attendance, records absences, and handles student complaints.
- **Student:** Consults attendance history, receives absence notifications, and submits complaints (réclamations) when incorrectly marked absent.

**Main objective:** Build a traditional attendance management system enhanced with intelligent attendance automation.

## 2. Core Functionalities

### Admin
- Create, modify, and delete accounts.
- Manage students, teachers, and classes.
- Assign roles and permissions.

### Teacher
- View assigned classes and student lists.
- Create attendance sessions.
- Manually mark students as present, absent, or late.
- Modify attendance records.
- Review student complaints.
- Consult attendance history and statistics.

### Student
- View personal attendance history.
- Receive notifications when marked absent.
- Submit absence complaints.
- Track complaint status and decisions.

### Complaints Workflow
1. Teacher marks a student absent.
2. Student receives a notification.
3. Student submits a complaint explaining the situation.
4. Teacher reviews and accepts or rejects it.
5. Attendance is corrected if the complaint is accepted.
6. How Attendance is marked:
   - Create a session using a form, including its start and duration, or leave it open until the teacher closes it manually (subject to a validated limit).
   - Record a timestamp when a person's status is entered; this may support lateness calculations.
   - Consult student profiles and statistics.

## 3. Smart Features & Automation — Proposals

The following ideas are proposals requiring feasibility, privacy, and scope validation.

### a. Facial Recognition (Camera)
- Students register multiple facial photographs during account creation.
- Teacher activates the camera to scan the classroom.
- System detects faces and matches them against registered students.
- Identified students are proposed as present.
- Teacher reviews and validates the results.

### b. Voice Recognition (Microphone)
- Teacher activates microphone mode.
- System calls students by their full names.
- Speech-to-text recognizes their responses (e.g. "Present").
- Responses are matched against the student database.
- Attendance is updated after validation.

### Other Proposed Features
- **QR Code:** Students scan a session-specific QR code to register attendance.
- **Statistics:** Absence percentages, attendance trends, and student reports.
- **Anomaly Detection:** Identify frequent absences and repeated lateness.
- **PDF Reports:** Generate attendance reports automatically.

## 4. Research & Feasibility

Before implementation, investigate existing solutions and technologies.

- Existing attendance management systems.
- Facial detection and recognition libraries/APIs.
- Speech-to-text technologies.
- Available notification services.

Determine what already exists, what can be reused, and what is realistically implementable within the project timeline.

Also investigate privacy and consent requirements, particularly for biometric data.

## 5. Required Deliverables

- **Technical Specification (Dossier de spécification technique):** Requirements, workflows, architecture, and technologies.
- **Mockups (Maquettes):** Sketch the main application interfaces (Paint, Figma, etc.).
- **Database Schema:** Relational model, ERD/UML diagrams, entities, relationships, and cardinalities (1..N, N..N).
- **Functional Requirements:** Clearly distinguish essential features from optional enhancements.

## 6. Team Organization & Modules

Divide the project into independent modules and assign one responsible person to each.

| Module | Responsibilities |
|---|---|
| Authentication & Users | Accounts, roles, permissions |
| Academic Management | Students, teachers, classes |
| Attendance | Sessions, manual attendance, absence records |
| Complaints & Notifications | Réclamations and email notifications |
| Voice/Facial Recognition | Camera, face detection, matching, microphone, speech-to-text |
| Statistics & Reports | Analytics, PDF/Excel exports |
| Integration & Testing | Module integration and testing |

## 7. Development Priorities

**Phase 1 — Research**
- Explore existing solutions and technologies.
- Establish feasibility and project scope.
- Cahier des Charges (Technical Specification).
- Mockups.
- Database Schema.

**Phase 2 — Core Development**
- Authentication and account management.
- Classes and student management.
- Sessions.
- Manual attendance.

**Phase 3 — Smart Features**
- Facial and/or voice recognition, only if validated.
- Statistics and reporting.
- Student complaints, subject to the official requirements.

**Phase 4 — Integration & Testing**
- Integrate modules.
- Test all validated workflows.
- Verify automated and manual attendance where applicable.
