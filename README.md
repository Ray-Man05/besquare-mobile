# Smart Absence Management System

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
- 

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
6. How Attendance is marked :
	- create a "Session" using a form : includes beginning and duration of it *(otherwise : leave it open until the professor stops it manually, ; with a high hard limit)*
	- when a person's status is recorded, this records the timestamp -- this could help with students being late
	- check student profiles, and statistics

## 3. Smart Features & Automation : Propositions :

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
| Voice/Facial Recognition | Camera, Face Detection, Segmentation, Matching, Microphone, speech-to-text |
| Statistics & Reports | Analytics, PDF/Excel exports |
| Integration & Testing | Module integration and testing |


## 7. Development Priorities

**Phase 1 — Research**
- Explore existing solutions and technologies.
- Establish feasibility and project scope.
- Cahier des Charges *(Technical Spec)*
- Mockups
- DB Schema



**Phase 2 — Core Development**
- Authentication and account management.
- Classes and student management.
- Sessions
- Manual attendance.


**Phase 3 — Smart Features**

- Facial and/or recognition.
- Statistics and reporting.
- Student Complaints

**Phase 5 — Integration & Testing**
- Integrate modules.
- Test all workflows.
- Verify automated and manual attendance.

## 8. Repository Layout

| Folder | Contents |
|---|---|
| `mobile/app/` | Flutter/Dart application (UI, mock state, Firebase-backed data layer) |
| `ai-service/` | Python/FastAPI face-recognition service and its OpenAPI contract |
| `face_test/` | Early desktop webcam prototype for face recognition |
| `backend/` | Legacy backend scaffolding, kept as reference |
| `docs/` | Cahier des Charges, architecture specs, project reports |
| `reports/` | Structured project documentation and deliverables |

## 9. AI Service (Face Recognition)

`ai-service/` exposes a small HTTP API used by the Flutter app for face
enrollment and classroom recognition. It stores 128-D embeddings only, never
writes attendance, and requires teacher validation in the app.

```bash
cd ai-service
uv sync
uv run uvicorn app.main:app --host 0.0.0.0 --port 8000
```

- API contract: [`ai-service/contract/openapi.yaml`](ai-service/contract/openapi.yaml)
- Interactive docs: <http://127.0.0.1:8000/docs>
- Setup, configuration, Flutter URLs and the Streamlit demo:
  [`ai-service/README.md`](ai-service/README.md)

The service is not connected to the Flutter app yet; the app must send Firebase
uids plus sampled JPEG frames, and persist confirmed attendance in Firestore.

