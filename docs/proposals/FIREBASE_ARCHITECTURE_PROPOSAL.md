# Mobile MiniP — Firebase Architecture and Team Configuration Proposal

**Project:** Intelligent Attendance Management System — FST Marrakech  
**Document type:** Technical proposal for team and supervisor review  
**Status:** Proposed — not yet approved as a team decision  
**Version:** 1.0  
**Date:** 8 December 2026  
**Functional baseline:** Cahier des Charges, version 1.2, 5 December 2026

---

## 1. Purpose and decision boundary

This document proposes how the team should organize Firebase, the Flutter application, the AI service and collaborative access for Mobile MiniP.

It is a technical implementation proposal. It does not amend the functional scope or replace the official Cahier des Charges. If a technical suggestion conflicts with the specification, the specification takes precedence until the team and supervisor formally approve a change.

Version 1.2 establishes this technical direction:

- Mobile application: **Flutter and Dart**.
- Identity: **Firebase Authentication**.
- Application data: **Cloud Firestore**.
- Intelligent attendance service: **FastAPI**.
- Facial embeddings: **SQLite on the AI service**, not Firestore.
- The teacher validates AI attendance suggestions before an attendance record is written.

This proposal retains those decisions and identifies the details that still need validation.

## 2. Functional scope preserved from the specification

The data and access design must support the workflows defined in the Cahier des Charges:

- Administrator: manage accounts, roles, students, teachers and classes.
- Teacher: access assigned classes, create sessions, record and correct attendance, review complaints, consult history and statistics.
- Student: consult personal attendance history, receive absence notifications, submit complaints and follow their status.
- Attendance sessions: record start time, duration or manual closure, and timestamp each attendance record.
- Complaints: teacher review and acceptance or rejection; correct attendance when a complaint is accepted.
- Intelligent assistance: facial and voice recognition workflows, subject to consent and human validation.
- Other proposed capabilities (QR, anomaly detection, PDF reports and push notifications) retain the priority and deferral status defined by the specification.

No additional business role, workflow or attendance status is introduced by this proposal.

## 3. Proposed logical architecture

    Flutter / Dart Android application
             |
             +---- Firebase Authentication
             |       Identity, sign-in and Firebase ID tokens
             |
             +---- Cloud Firestore
             |       Users, classes, sessions, attendance,
             |       complaints and in-app notifications
             |
             +---- FastAPI AI service
                     Verify Firebase ID token
                     Facial / voice processing as specified
                     SQLite: facial embeddings only
                     Return suggestions to Flutter
                              |
                              v
                      Teacher reviews and validates
                              |
                              v
                      Authorized attendance write

### 3.1 Flutter application

The Flutter application remains the user-facing client. It should call Firebase through dedicated repositories/services rather than placing Firestore queries directly in screen widgets.

Suggested organization:

- **core/firebase/**: Firebase initialization and shared configuration.
- **features/authentication/**: sign-in, sign-out, password recovery and role-aware routing.
- **features/users/**: user profile and role-related access.
- **features/academic/**: classes and teaching assignments.
- **features/attendance/**: sessions and attendance records.
- **features/complaints/**: complaint submission and review.
- **features/notifications/**: in-app notifications.
- **features/statistics/**: attendance summaries and reports.
- **core/data/** or feature-level data folders: repositories, DTOs and data sources.

This is a proposed organization, not a mandate to restructure existing code immediately. Existing screens and mock state should remain until each Firebase-backed workflow is implemented and tested.

### 3.2 Firebase Authentication

Firebase Authentication verifies user identity. Authentication alone does not grant access to every record.

The application must map each authenticated Firebase UID to the corresponding application user and role. The team must choose one authoritative role-management strategy:

1. Firebase custom claims assigned only by a trusted administrative environment; or
2. A protected user record in Firestore, with Security Rules preventing users from changing their own role.

The client must never be allowed to grant itself the administrator role. The final strategy and account-provisioning process require team approval.

### 3.3 Cloud Firestore

The specification names these application collections:

| Collection | Purpose |
|---|---|
| users | Application profiles and role-related information |
| classes | Academic classes and membership/assignment references |
| sessions | Attendance sessions, teacher, class and session timing |
| attendance | Student attendance status, timestamps and validation metadata |
| complaints | Student complaints, review decisions and correction references |
| notifications | In-app notifications |

This list follows the specification; it is not a finalized field-level schema. Before implementation, the team must define document identifiers, references, required fields, indexes, retention rules and consistency constraints in a dedicated Firestore schema document.

The design should support:
- Queries scoped to the signed-in student's own records.
- Teacher access limited to assigned classes and their sessions.
- Administrative operations restricted to authorized administrators.
- Auditable attendance corrections and complaint decisions.
- Server timestamps for authoritative event times where appropriate.
- Transactions or batched writes where a workflow must update related records consistently.

A client-side filter is not an authorization control. Firestore Security Rules must enforce access independently of the UI.

### 3.4 FastAPI AI service

The Cahier des Charges separates the AI service from the mobile client and Firestore.

Proposed integration:
- Flutter sends a Firebase ID token when calling protected FastAPI endpoints.
- FastAPI verifies the token using a trusted Firebase Admin SDK integration.
- The API returns recognition suggestions and relevant confidence/diagnostic information.
- The teacher reviews and validates suggestions in the Flutter application.
- Only an authorized, validated workflow may write the final attendance record.

The exact API hosting platform, endpoint contracts, model choice and service-to-Firestore write permissions remain pending.

### 3.5 Biometric and voice data boundaries

The specification explicitly requires privacy safeguards:

- Do not store raw facial photographs as part of the recognition workflow.
- Store facial embeddings in the AI service's SQLite database, not in Firestore or Cloud Storage.
- Do not retain raw audio after transcription.
- Consent must be specific and revocable.
- Students must be able to refuse facial and/or voice recognition and use the approved alternative workflow.
- An AI result is only a suggestion. The teacher must validate it before attendance is written; the specification refers to the checked_by_human validation marker.

These controls must be reflected in the API, data model, UI and tests. A checkbox or UI label alone is not sufficient evidence of consent or authorization.

### 3.6 Cloud Storage

Cloud Storage is **not** established as a required service by the current version 1.2 specification. It is therefore not part of the initial architecture proposed here.

Do not enable it merely to store biometric photos or raw audio. If a later, approved non-biometric use case requires file storage, document the purpose, access policy, retention period, costs and deletion process first. Review that change separately.

## 4. Security, privacy and governance

### 4.1 Firestore Security Rules

The initial ruleset should follow deny-by-default and least-privilege principles.

| Actor | Proposed access boundary |
|---|---|
| Administrator | Authorized administrative operations required by the specification |
| Teacher | Assigned classes, their sessions, attendance and complaints they are authorized to process |
| Student | Own permitted profile fields, own attendance history, own complaints and own notifications |
| Unauthenticated user | No access to protected application data |

The exact read/write matrix must be derived from the final schema and tested with the Firebase Emulator Suite or equivalent automated rules tests. Role assignment and privileged writes must be controlled by a trusted process, never by an untrusted client.

### 4.2 Data protection

The project must assess Moroccan Law 09-08 and applicable CNDP requirements before processing real student or biometric data. The Cahier des Charges references CNDP deliberation No. 478-2013 for biometric processing. This proposal does not certify legal compliance or replace institutional/legal review.

Before production or real-user testing, the team and institution should document:
- Purpose and legal basis for each data category.
- Consent and refusal/withdrawal procedures for optional biometric processing.
- Data minimization, access, retention and deletion.
- Incident handling and account revocation.
- Whether CNDP formalities or institutional authorization are required.
- Data residency and cross-border transfer implications.

Use synthetic or anonymized data during development wherever possible.

### 4.3 Firestore region and data residency

The Firestore location must be selected **before creating the database**. The team should compare available locations for latency, service availability, data residency and institutional requirements. Review the choice with the supervisor/institution and, where necessary, the relevant data-protection authority. Do not create the production database until this decision is recorded.

### 4.4 Secrets and credentials

- Never commit service-account private keys, API secrets, signing keys or local machine configuration.
- Do not put privileged credentials in Flutter assets or source code.
- Keep Firebase client configuration distinct from service-account credentials; client configuration is not a substitute for backend authorization.
- Store CI/CD secrets in the platform's secret manager, with access limited to maintainers who need them.
- Do not share personal Google account passwords between team members.

## 5. Firebase project and five-member team access

The Firebase project should be managed as a shared team resource, not as a developer's personal environment.

Recommended governance:
1. Confirm the institutional/team owner of the Firebase project with the supervisor.
2. Invite each of the five members using their own Google account.
3. Grant only the Firebase/Google Cloud permissions needed for each task.
4. Keep broad project-owner permissions to the smallest possible number of designated maintainers.
5. Review membership when a team member changes responsibilities or leaves the project.
6. Record who owns billing, backups, production configuration and incident response.

| Team member | Proposed responsibility area | Firebase access |
|---|---|---|
| Member 1 | Flutter integration and application architecture | To be assigned |
| Member 2 | Authentication and user/role management | To be assigned |
| Member 3 | Firestore schema, repositories and Security Rules | To be assigned |
| Member 4 | FastAPI and AI-service integration | To be assigned |
| Member 5 | QA, integration tests and technical documentation | To be assigned |

These are suggested work areas, not assignments to named students. The team must agree on ownership and avoid granting all members Owner access.

**Important:** GitHub repository ownership and Firebase project ownership are separate. Access to the personal GitHub fork does not automatically grant access to Firebase, and Firebase access does not grant GitHub write access.

## 6. GitHub collaboration proposal

The following workflow is recommended for a five-member team:

- **main**: stable, reviewed integration target; no direct feature work.
- **develop**: shared integration branch, if the team confirms it as the integration policy.
- **feature/<issue>-<short-name>**: application features.
- **fix/<issue>-<short-name>**: bug fixes.
- **docs/<short-name>**: documentation and proposals.
- **chore/<short-name>**: tooling and maintenance.

For each contribution:
1. Create or select a GitHub issue with scope and acceptance criteria.
2. Branch from the agreed integration base.
3. Keep the change focused and avoid unrelated formatting or refactoring.
4. Open a Pull Request with a summary, linked issue, test evidence and screenshots where useful.
5. Request at least one teammate review; authors should not approve their own PR.
6. Resolve review comments and ensure required checks pass.
7. Merge only after the required approval and CI checks.

The official repository remains the source of truth. Work prepared in a personal fork must be proposed to the official repository through a PR. The target branch (main or develop) must be confirmed against the official repository's current branch policy before opening the PR. No direct push to the official default branch is proposed.

## 7. Implementation roadmap and acceptance criteria

| Phase | Work | Acceptance criteria |
|---|---|---|
| 0 — Team decisions | Confirm owner, region, role strategy, schema scope, privacy requirements and budget | Decisions recorded; no production database created before region approval |
| 1 — Firebase foundation | Confirm Firebase project and Android app; configure Authentication; create Firestore after region approval; write initial rules | App initializes Firebase; test accounts authenticate; unauthorized reads/writes are denied |
| 2 — Authentication | Integrate sign-in, sign-out, password recovery, UID-to-user mapping and role-aware navigation | Each role reaches only its authorized area; role escalation is impossible from the client |
| 3 — Firestore workflows | Implement repositories for users, classes, sessions, attendance, complaints and notifications | Core workflows persist and retrieve data; rules and repository tests pass |
| 4 — AI service | Verify Firebase ID tokens in FastAPI; integrate approved face/voice workflows and consent controls | No raw biometric media is retained contrary to the specification; suggestions require teacher validation |
| 5 — Hardening and release | Rules tests, integration tests, backup/restore plan, cost review, documentation and demo rehearsal | Critical workflows pass on Android; security review and supervisor acceptance are recorded |

The existing mock implementation should not be removed until the corresponding Firebase-backed workflows pass their acceptance criteria.

## 8. Current implementation status — 8 December 2026

The following status is based on the developer's reported local working-tree state and test output. It does not imply that every item is already committed to the official repository or merged into the team codebase.

| Item | Reported status |
|---|---|
| Firebase project and Android app registration | Configured |
| FlutterFire configuration | Generated locally |
| Firebase Core, Authentication and Firestore dependencies | Added locally; dependency resolution succeeded |
| Firebase initialization in Flutter | Added locally |
| Email/Password provider | Enabled in Firebase Console |
| Android device smoke test | Reported as completed successfully |
| Flutter widget tests | 18 passed |
| Android debug APK | Build succeeded |
| Static analysis | 103 info-level diagnostics reported; review backlog remains |
| Cloud Firestore database | Not yet created |
| Real Firebase authentication in login flow | Not yet integrated; mock login remains |
| Firestore repositories and Security Rules | Pending |
| Cloud Storage | Not configured; not currently required by the specification |
| FastAPI authentication and Flutter integration | Pending |

The Firebase foundation changes in the developer's local working tree must be reviewed and submitted as a separate implementation change if they are not included in this documentation branch.

## 9. Decisions requiring team or supervisor approval

- [ ] Confirm the Firebase project owner and institutional account.
- [ ] Select the Firestore region before database creation.
- [ ] Approve the role source: custom claims or protected Firestore user records.
- [ ] Approve the detailed Firestore schema, indexes and retention policy.
- [ ] Approve the FastAPI hosting environment and authentication/write model.
- [ ] Confirm consent, refusal, withdrawal and alternative attendance workflows for biometrics.
- [ ] Confirm applicable institutional/CNDP requirements before real biometric processing.
- [ ] Decide whether any non-biometric Cloud Storage use case is actually required.
- [ ] Decide whether FCM push notifications are in the MVP or remain optional.
- [ ] Approve budget limits, billing ownership, backup and restore responsibilities.
- [ ] Confirm the official GitHub PR target branch and required review policy.
- [ ] Assign responsibilities and access levels to all five members.

## 10. Team review and approval

**Review status:** Pending.

| Reviewer | Decision | Comments | Date |
|---|---|---|---|
| Supervisor | Pending | | |
| Team member 1 | Pending | | |
| Team member 2 | Pending | | |
| Team member 3 | Pending | | |
| Team member 4 | Pending | | |
| Team member 5 | Pending | | |

Approval of this proposal authorizes the team to proceed with the agreed technical planning. It does not, by itself, authorize processing real student or biometric data or waive institutional review.

---

## References

- Project Cahier des Charges, version 1.2, 5 December 2026: [docs/cahier_des_charges.md](../cahier_des_charges.md).
- Firebase documentation: https://firebase.google.com/docs
- Cloud Firestore Security Rules: https://firebase.google.com/docs/firestore/security/get-started
- Firebase Authentication: https://firebase.google.com/docs/auth
- Google Cloud IAM: https://cloud.google.com/iam/docs
