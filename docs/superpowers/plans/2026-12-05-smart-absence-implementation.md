# Smart Absence Management — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the Système Intelligent de Gestion des Absences (Smart Absence Management System) as specified in the Cahier de Charges (2026–2027, FST Marrakech), following its four development phases. Mobile frontend: Flutter **or** React Native (professor emphasized Flutter).

**Source spec:** `mobile-minip/README.md` (Cahier de Charges content) and `mobile-minip/class_diagram.md` in this repo.

**Tech Stack:** Python 3.12+ backend (Flask/FastAPI), PostgreSQL, Flutter/React Native mobile, face_recognition/opencv (prototype), faster-whisper (voice), MediaPipe/ONNX Runtime (future).

## Global Constraints (from Cahier de Charges)

- Three roles: Admin, Teacher (Prof), Student (Etudiant) — Chapter 1
- Face login: students register multiple photos at enrollment; teacher scans classroom; system proposes matches; teacher validates — Chapter 3.1
- Voice roll call: teacher activates mic, system calls names, STT converts responses, matches to DB, presence recorded after validation — Chapter 3.2
- QR code, statistics, anomaly detection, PDF reports — optional (Chapter 3.3)
- Session management: teacher creates session with start time + duration; session can stay open until manually stopped (with max duration); each presence record has a timestamp for lateness detection — Chapter 2.5
- Complaint workflow: teacher marks absent → student notified → student submits complaint → teacher accepts/rejects → attendance corrected — Chapter 2.4
- Privacy: special attention to biometric data consent (photos, voice recordings) — Chapter 4.3
- Mobile: Flutter or React Native (not native Kotlin)

## Phase 1 — Research and preparation (Cahier de Charges §7.1, §4)

**Goal:** Study existing attendance management systems and technologies; define feasibility and scope; elaborate cahier des charges; design mockups; design DB schema.

| Task | Files | Description |
|------|-------|-------------|
| T-1.1 | `docs/research/existing_systems.md` | Research existing attendance management systems (online) — features, tech stacks, pricing, limitations |
| T-1.2 | `docs/research/face_recognition_libs.md` | Research face detection/recognition libraries & APIs (OpenCV, face_recognition, MediaPipe, InsightFace, DeepFace, AWS Rekognition, Azure Face) |
| T-1.3 | `docs/research/voice_recognition_libs.md` | Research speech-to-text technologies (Whisper, Vosk, Google Speech-to-Text, Azure Speech, faster-whisper) |
| T-1.4 | `docs/research/notification_services.md` | Research notification services (email, push, Firebase, OneSignal) |
| T-1.5 | `docs/research/feasibility.md` | Feasibility study: reusable solutions, achievable features within timeline, technical constraints |
| T-1.6 | `docs/cahier_des_charges.md` | Elaborate cahier des charges (refine the existing document) |
| T-1.7 | `mobile/mockups/` | Design mockups: login page, teacher dashboard, student detail, session history, session details (matching Cahier de Charges figures 5.1–5.5) |
| T-1.8 | `backend/app/models.py` | Design DB schema matching class_diagram.md: User/Admin/Prof/Etudiant, Seance, Presence, Reclamation, Video |

### Task T-1.1: Research existing attendance systems

- [ ] **Step 1:** Search online for existing attendance management systems (open source and commercial)
- [ ] **Step 2:** Document features, tech stacks, pricing, limitations in `docs/research/existing_systems.md`
- [ ] **Step 3:** Identify what can be reused vs. built from scratch
- [ ] **Step 4:** Commit

### Task T-1.2: Research face recognition libraries

- [ ] **Step 1:** Research OpenCV, face_recognition, MediaPipe, InsightFace, DeepFace, AWS Rekognition, Azure Face API
- [ ] **Step 2:** Document capabilities, licenses, accuracy, mobile suitability in `docs/research/face_recognition_libs.md`
- [ ] **Step 3:** Select candidate for prototype (face_recognition for MVP, MediaPipe/ONNX for production)
- [ ] **Step 4:** Commit

### Task T-1.3: Research voice recognition technologies

- [ ] **Step 1:** Research Whisper, Vosk, Google Speech-to-Text, Azure Speech, faster-whisper
- [ ] **Step 2:** Document capabilities, licenses, accuracy, language support (FR/AR) in `docs/research/voice_recognition_libs.md`
- [ ] **Step 3:** Select candidate (faster-whisper for server, Vosk for offline mobile)
- [ ] **Step 4:** Commit

### Task T-1.4: Research notification services

- [ ] **Step 1:** Research email (SMTP/SendGrid), push (Firebase FCM, OneSignal), in-app notifications
- [ ] **Step 2:** Document in `docs/research/notification_services.md`
- [ ] **Step 3:** Commit

### Task T-1.5: Feasibility study

- [ ] **Step 1:** Document reusable solutions, achievable features, technical constraints in `docs/research/feasibility.md`
- [ ] **Step 2:** Commit

### Task T-1.6: Elaborate cahier des charges

- [ ] **Step 1:** Refine existing Cahier de Charges document based on research findings
- [ ] **Step 2:** Commit `docs/cahier_des_charges.md`

### Task T-1.7: Design mockups

- [ ] **Step 1:** Design login page (Figure 5.1)
- [ ] **Step 2:** Design teacher dashboard with present/absent lists (Figure 5.2)
- [ ] **Step 3:** Design student detail with absence rate statistics (Figure 5.3)
- [ ] **Step 4:** Design professor session history (Figure 5.4)
- [ ] **Step 5:** Design session details with participation rate and present list (Figure 5.5)
- [ ] **Step 6:** Commit `mobile/mockups/`

### Task T-1.8: Design DB schema

- [ ] **Step 1:** Define User/Admin/Prof/Etudiant with inheritance (class_diagram.md)
- [ ] **Step 2:** Define Seance (start time, duration, finished, prof_id, video_id)
- [ ] **Step 3:** Define Presence (etudiant_id, seance_id, present, checked_by_human, timestamp, method)
- [ ] **Step 4:** Define Reclamation (date, student_id, seance_id, text, raison, status)
- [ ] **Step 5:** Define Video (seance_id, file_path, type: audio/video)
- [ ] **Step 6:** Commit `backend/app/models.py`

---

## Phase 2 — Core feature development (Cahier de Charges §7.2)

**Goal:** Authentication, class/student management, attendance sessions, manual pointage.

### Task T-2.1: Authentication and account management

**Files:**
- Create: `backend/app/auth.py`
- Create: `backend/app/routes/auth.py`
- Create: `backend/tests/test_auth.py`
- Modify: `backend/app/main.py`

- [ ] **Step 1:** Write failing test `test_register_and_authenticate`
- [ ] **Step 2:** Implement bcrypt/argon2 hashing, JWT tokens, role-based decorators (Admin/Prof/Etudiant)
- [ ] **Step 3:** Endpoints: `POST /auth/register`, `POST /auth/login`, `GET /auth/me`
- [ ] **Step 4:** Run test — expect PASS
- [ ] **Step 5:** Commit

### Task T-2.2: Class and student management

**Files:**
- Create: `backend/app/routes/academic.py`
- Create: `backend/tests/test_academic.py`
- Modify: `backend/app/main.py`

- [ ] **Step 1:** Write failing test `test_create_class_and_enroll_student`
- [ ] **Step 2:** Implement CRUD: create/modify/delete classes, manage students/teachers, assign roles
- [ ] **Step 3:** Endpoints: `GET /classes`, `POST /classes`, `GET /classes/{id}/students`, `POST /classes/{id}/students`
- [ ] **Step 4:** Run test — expect PASS
- [ ] **Step 5:** Commit

### Task T-2.3: Attendance sessions

**Files:**
- Create: `backend/app/routes/attendance.py`
- Create: `backend/tests/test_attendance.py`
- Modify: `backend/app/main.py`

- [ ] **Step 1:** Write failing test `test_create_session_with_start_and_duration`
- [ ] **Step 2:** Implement session creation (start time + duration), open/closed states, max duration limit
- [ ] **Step 3:** Each presence record gets timestamp for lateness detection
- [ ] **Step 4:** Endpoints: `POST /sessions`, `GET /sessions`, `GET /sessions/{id}`
- [ ] **Step 4:** Run test — expect PASS
- [ ] **Step 5:** Commit

### Task T-2.4: Manual pointage (mark present/absent/late)

- [ ] **Step 1:** Write failing test `test_mark_presence_manual`
- [ ] **Step 2:** Implement manual marking: present/absent/late with timestamp
- [ ] **Step 3:** Allow modification of attendance records
- [ ] **Step 4:** Endpoint: `POST /sessions/{id}/presence`
- [ ] **Step 5:** Run test — expect PASS
- [ ] **Step 5:** Commit

---

## Phase 3 — Intelligent features (Cahier de Charges §7.3)

**Goal:** Face recognition, voice recognition, complaints system, statistics, PDF reports.

### Task T-3.1: Face recognition — enrollment

- [ ] **Step 1:** Write failing test `test_enroll_face_multiple_photos`
- [ ] **Step 2:** Adapt `face_test/face_recognition_demo.py` for multi-photo enrollment per student
- [ ] **Step 3:** Store embeddings (not raw images) with consent tracking
- [ ] **Step 4:** Run test — expect PASS
- [ ] **Step 5:** Commit

### Task T-3.2: Face recognition — classroom scan

- [ ] **Step 1:** Write failing test `test_scan_classroom_propose_matches`
- [ ] **Step 2:** Teacher activates camera; system detects faces; compares to enrolled embeddings
- [ ] **Step 3:** System proposes identified students as present; teacher validates
- [ ] **Step 4:** Run test — expect PASS
- [ ] **Step 5:** Commit

### Task T-3.3: Voice roll call

- [ ] **Step 1:** Write failing test `test_voice_roll_call_match_names`
- [ ] **Step 2:** Teacher activates mic; system calls student names; STT converts responses
- [ ] **Step 3:** Match responses to DB; presence recorded after teacher validation
- [ ] **Step 4:** Run test — expect PASS
- [ ] **Step 5:** Commit

### Task T-3.4: Complaints and notifications

- [ ] **Step 1:** Write failing test `test_submit_and_review_complaint`
- [ ] **Step 2:** Implement complaint workflow (submit → teacher review → accept/reject → correct attendance)
- [ ] **Step 3:** Email notifications to students when marked absent
- [ ] **Step 4:** Endpoints: `POST /reclamations`, `GET /reclamations`, `POST /reclamations/{id}/review`
- [ ] **Step 5:** Run test — expect PASS
- [ ] **Step 5:** Commit

### Task T-3.5: Statistics and PDF reports

- [ ] **Step 1:** Write failing test `test_generate_absence_report`
- [ ] **Step 2:** Calculate absence rates, presence trends, individual reports
- [ ] **Step 3:** Generate PDF reports
- [ ] **Step 4:** Run test — expect PASS
- [ ] **Step 5:** Commit

---

## Phase 4 — Integration and testing (Cahier de Charges §7.4)

**Goal:** Integrate modules, test all features, verify manual and automated pointage.

### Task T-4.1: Module integration

- [ ] **Step 1:** Wire all backend routes together
- [ ] **Step 2:** Connect Flutter/React Native frontend to backend API
- [ ] **Step 3:** Commit

### Task T-4.2: End-to-end testing

- [ ] **Step 1:** Test full flow: login → create class → enroll → create session → manual pointage → face scan → voice roll call → complaint → report
- [ ] **Step 2:** Verify manual and automated pointage work correctly
- [ ] **Step 3:** Commit

---

## Self-Review

**1. Spec coverage:** All Cahier de Ch chapters covered — roles ✓ (T-2.1), features ✓ (T-2.2 to T-3.5), intelligent features ✓ (T-3.1 to T-3.3), research/feasibility ✓ (T-1.1 to T-1.5), privacy ✓ (constraints + T-3.1 consent), mockups ✓ (T-1.7), class diagram ✓ (T-1.8), 4 phases ✓ (T-1 to T-4).

**2. Mobile: Flutter** per professor emphasis; React Native interchangeable.

**3. Privacy:** Biometric consent addressed in T-3.1 (store embeddings not raw images) and per Chapter 4.3.

**4. Phase structure:** Matches Cahier de Charges §7.1–§7.4 exactly.

---

**Plan complete.** Please review. Does it capture what you want from the Cahier de Charges?

**Execution approach:** I recommend **Native** (I implement all tasks, one reviewer at the end) — the plan has clear interfaces and the face_test prototype is a working starting point. Which approach should we use?