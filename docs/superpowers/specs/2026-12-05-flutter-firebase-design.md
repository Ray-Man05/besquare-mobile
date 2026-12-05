# Flutter + Firebase Pivot — Design

**Date:** 5 December 2026  
**Status:** Draft for approval  
**Project:** Système Intelligent de Gestion des Absences — FST Marrakech, 2026–2027  
**Trigger:** Professor's email of 5 December 2026 (screenshot: `docs/WhatsApp Image 2026-12-05 at 11.37.45 AM.jpeg`)

## 1. Intent

The professor has made the mobile stack non-negotiable: **Flutter and Dart**. The same email sets four weekly milestones:

| Week | Professor's instruction | Our deliverable |
|------|-------------------------|-----------------|
| 07/12 | Conception et réalisation des maquettes avec Flutter | Flutter app with the five mockup screens, navigation, theme, mock data |
| 14/12 | Intégration des bases de données (Firebase et API) + module d'IA | Firebase Auth/Firestore, session/attendance/complaint flows, AI service connected |
| 21/12 | Finalisation et test des différentes fonctionnalités | End-to-end tests, bug fixes, APK, report chapters |
| 28/12 | Présentation et démonstration | Live demo and presentation |

The existing plan assumed 9–10 weeks, a FastAPI/PostgreSQL backend, and Flutter as one of two options. That plan is retired. The goal now is a **working, demonstrable Flutter app by 28 December 2026**, not a production platform.

## 2. Goals

- Flutter/Dart app for Android, built from the five existing mockups.
- Three roles: administrator, teacher (professeur), student (étudiant).
- Teacher: classes and rosters, create/close sessions, manual pointage (present/absent/late), review complaints, view history and simple statistics.
- Student: personal attendance history, in-app notifications, submit and track complaints.
- Admin: minimal user and class management; seeded demo data is acceptable.
- Attendance timestamps drive lateness; session has a start + duration or stays open until stopped, with a maximum duration.
- Complaint flow: absence → notification → complaint → teacher decision → corrected attendance.
- AI assist: face enrollment and classroom scan propose candidates; teacher validates. Voice roll call is a secondary assist. **No attendance is written from a model output alone.**
- Firebase integration (Auth + Firestore) and a separate AI API, matching the professor's "Firebase et API" wording.
- An installable APK and a report section covering Dart and Flutter.

## 3. Non-goals

- On-device 1:N face recognition.
- Automatic Darija attendance.
- Native Kotlin/Android or React Native.
- Full Apogée/Massar integration.
- Multi-tenant SaaS, production-grade hardening, or a full email delivery pipeline.
- Raw face images or raw audio retained after processing.

## 4. Constraints

- **Time:** three working weeks plus a demo week.
- **Environment:** Flutter is not installed yet; Android SDK, `adb`, a connected Android device (TECNO KF7j, Android 11), Chrome, and 126 GB free disk are available.
- **Verified toolchain (5 Dec 2026):** Flutter 3.50.2 / Dart 3.14.2; `firebase_core` 5.2.0, `firebase_auth` 7.1.0, `cloud_firestore` 7.2.0, `camera` 0.12.2, `speech_to_text` 7.5.0.
- **Legal:** Law 09-08 and CNDP Délibération 478-2013. Face is opt-in, embeddings only, teacher-validated, with manual/QR fallback. The demo uses consented volunteers or synthetic data.
- **Professor's chapters:** `docs/chapitre_Dart.pdf` and `docs/chapitre_Flutter.pdf` define the expected level: widgets, state, navigation, HTTP, Firebase Auth/Firestore.

## 5. Approaches considered

### A. Flutter + Firebase + thin FastAPI AI service — **chosen**

- Firebase Auth for accounts, Cloud Firestore for app data, optional FCM for push.
- A small FastAPI service wraps the existing `face_recognition` prototype and exposes enrollment/scan endpoints. Voice uses on-device `speech_to_text`, with server Whisper as a stretch goal.
- **Why:** matches the professor's Firebase instruction and the existing face prototype; Firestore removes most CRUD backend work; the API satisfies "et API" and carries the AI module. Fastest path to a credible demo.

### B. Flutter + FastAPI/PostgreSQL (the old plan) — rejected

- Full REST backend, SQL schema, JWT, hosted database.
- **Why not:** roughly doubles the work in a three-week window, contradicts the Firebase instruction, and adds deployment risk. The existing SQLAlchemy models remain useful as documentation, not as the runtime.

### C. Flutter + Firebase only, AI on-device — rejected

- Firestore + Firebase Auth + ML Kit face detection + on-device speech.
- **Why not:** ML Kit detects faces but does **not** recognize identity. Without a separate embedding model, the "face recognition" feature would be a detection demo, not the Cahier's 1:N proposal. Voice-only AI is too thin for the module.

## 6. Architecture

```
Flutter app (Android)
  ├── Firebase Auth ........ email/password, session persistence
  ├── Cloud Firestore ...... users, classes, sessions, attendance, complaints, notifications
  ├── Firebase Messaging ... optional push (stretch)
  └── HTTPS + API key ...... FastAPI AI service
                                ├── face_recognition (128-D embeddings)
                                ├── SQLite (embeddings only; no raw images)
                                └── faster-whisper (optional server voice)

Admin / teacher / student roles come from `users/{uid}.role` and Firestore security rules.
```

### 6.1 Flutter app

- **Project:** `mobile/app/` (new Flutter project; keep `mobile/mockups/` as the design reference).
- **Theme:** navy `#002952` and gold `#B89D5C`, Material 3, serif display / sans body to match the mockups.
- **Screens (Week 1):** login, teacher dashboard, student detail, session history, session details — the five existing mockups. Add role-aware navigation and a student home.
- **State:** `provider` for auth/user state; `StreamBuilder`/`FutureBuilder` for Firestore. Keep it understandable for the report; no Riverpod/Bloc.
- **Key packages:** `firebase_core`, `firebase_auth`, `cloud_firestore`, `provider`, `camera`, `image_picker`, `speech_to_text`, `intl`, `uuid`, `http`. Optional: `fl_chart`, `pdf`, `printing`, `firebase_messaging`.
- **Configuration:** `--dart-define=AI_BASE_URL=...`; Firebase options generated by `flutterfire configure`; emulator switch for local development.

### 6.2 Firestore data model

| Collection | Document | Fields |
|------------|----------|--------|
| `users` | `{uid}` | `nom`, `prenom`, `email`, `role` (`admin`/`prof`/`etudiant`), `groupe`, `consentVersion`, `consentDate`, `createdAt` |
| `classes` | `{classId}` | `nom`, `code`, `profIds[]`, `studentIds[]`, `createdAt` |
| `sessions` | `{sessionId}` | `classId`, `profId`, `startedAt`, `endedAt`, `durationMinutes`, `maxDurationMinutes`, `status` (`open`/`closed`) |
| `attendance` | `{sessionId}_{studentId}` | `sessionId`, `classId`, `studentId`, `status` (`present`/`absent`/`late`/`excused`), `method` (`manual`/`qr`/`face`/`voice`), `checkedByHuman`, `checkedBy`, `timestamp`, `score`, `modelVersion`, `note` |
| `complaints` | `{complaintId}` | `studentId`, `sessionId`, `attendanceId`, `text`, `raison`, `status` (`pending`/`accepted`/`rejected`), `createdAt`, `reviewedBy`, `reviewedAt`, `reviewReason` |
| `notifications` | `{notificationId}` | `userId`, `type`, `title`, `body`, `entityId`, `read`, `createdAt` |

Denormalize names where a screen needs them; Firestore has no joins. Attendance is addressed by a deterministic document ID so re-scans update rather than duplicate.

### 6.3 AI API (FastAPI)

| Endpoint | Input | Output |
|----------|-------|--------|
| `GET /health` | — | status + model version |
| `POST /face/enroll` | `student_id`, `consent_version`, 3–5 images | embedding count, quality flags |
| `POST /face/scan` | one classroom image, `student_ids[]` | top-3 candidates per detected face with distance/confidence |
| `POST /voice/transcribe` (optional) | short audio | transcript |

- Embeddings stored in SQLite on the AI host; raw images deleted immediately after embedding.
- Scan results are **proposals**. The Flutter teacher screen confirms each one before writing `attendance` with `checkedByHuman=true`.
- API key header for the demo; note in the report that production needs proper service authentication.

### 6.4 Voice

- MVP: `speech_to_text` on the device, French locale, roster-constrained fuzzy match for "présent" / student names.
- The teacher sees the transcript and confirms.
- Server `faster-whisper` is a stretch goal; Darija is not promised.

### 6.5 Notifications

- In-app `notifications` collection is the source of truth (absence, complaint, decision).
- FCM push is optional; email is deferred unless the core flow is complete.
- No biometric data, transcripts, or match scores in notification payloads.

## 7. Weekly delivery plan

### Week 1 — 7–13 December: Flutter UI

- Install Flutter 3.50.2, run `flutter doctor`, enable Android toolchain.
- Create `mobile/app/`, theme, routes, reusable widgets.
- Port the five mockups: login, teacher dashboard, student detail, session history, session details.
- Add student home and a role switch for the demo.
- Mock repositories with realistic data; app runs on the physical device.
- Create the Firebase project (or start the emulator) and add config.
- **Acceptance:** APK/debug build runs on the device; all five screens reachable; theme matches the navy/gold mockups.

### Week 2 — 14–20 December: Firebase + AI

- Firebase Auth login/logout; user profile and role loading.
- Firestore CRUD for classes, sessions, attendance, complaints, notifications.
- Teacher flow: create session → roster → manual pointage → close; student flow: history → complaint; teacher review → correction.
- FastAPI AI service: face enrollment + scan; Flutter enrollment and scan screens; teacher validation.
- Voice roll call with on-device STT and confirmation.
- **Acceptance:** Full golden path works with Firebase data; face scan returns top-3 and writes only after confirmation.

### Week 3 — 21–27 December: Finalize and test

- End-to-end test of the golden path on the device; fix blockers.
- Seed demo data and a reset script.
- Build release APK; test install on a clean device.
- Write report chapters on Dart and Flutter from the professor's PDFs; document architecture, data model, AI, privacy, tests.
- Record a short demo script and screenshots.
- **Acceptance:** Release APK installs and runs; report chapters complete; demo rehearsed.

### Week 4 — 28 December: Presentation

- Live demonstration: teacher session + face proposal + validation + student complaint + correction.
- Fallback: manual/QR path if camera, network, or Firebase fails.

## 8. Risks and mitigations

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| Flutter install/toolchain issues | Medium | High | Install stable 3.50.2 early; `flutter doctor`; use the connected device; Chrome fallback for UI review |
| Firebase project/credentials unavailable | Medium | High | Start with Firebase emulators; configure the real project before the demo |
| AI service unreachable during demo | Medium | High | Run FastAPI on the demo laptop over LAN; cache demo candidates; manual fallback |
| Face accuracy in classroom light | High | Medium | Enroll 3–5 photos; top-3 proposals; teacher validation; no auto-marking |
| Scope creep (PDF, email, anomalies) | High | Medium | Golden path first; optional features behind flags; defer without blocking |
| Privacy/CNDP concerns | Medium | High | Consent screen; embeddings only; synthetic/consented demo data; no raw media retention |
| Team unfamiliar with Flutter/Dart | Medium | Medium | Week 1 is UI-only; use the professor's chapters; pair on Firebase in Week 2 |

## 9. Report and documentation

- Add a Dart chapter and a Flutter chapter based on `docs/chapitre_Dart.pdf` and `docs/chapitre_Flutter.pdf`, connected to the actual code (widgets, state, navigation, Firebase).
- Update `docs/cahier_des_charges.md` to v1.2: Flutter/Dart mandatory, Firebase + API, revised schedule, scope trimmed to the demo.
- Update the research recommendation and feasibility docs to reflect the 4-week constraint.
- Rewrite the implementation plan as weekly sprints aligned with the professor's dates.
- Keep the five HTML mockups as Figure 5.1–5.5 references; the Flutter app is the living mockup.

## 10. Open items for approval

1. **Approve the architecture:** Flutter + Firebase (Auth/Firestore) + FastAPI AI service, with face and voice as teacher-validated assists.
2. **Firebase:** does the team already have a Firebase project/account? If yes, we configure it; if not, we start on the emulator and connect a real project before the demo.
3. **Scope confirmation:** prioritize the golden path (login → session → manual/face attendance → complaint → correction) and treat PDF reports, email, anomaly detection, and push as stretch goals.

Once approved, the next step is to rewrite the implementation plan and start Week 1 (Flutter install + five screens).
