# 04 — Backend, Firebase, and AI Services Integration

**Project:** Mobile MiniP — Système Intelligent de Gestion des Absences  
**Institution:** Université Cadi Ayyad — Faculté des Sciences et Techniques de Marrakech (FST Marrakech)  
**Academic Year:** 2026–2027  
**Status:** Pending  
**Team Contributors:** ELOUZI Salmane, HACH Mohamed Aniss, IDRISSI LABKHATI Walid, JAOUHARI Rayane, LUWI Mafuleti

---

## Scope

Although the directory retains the name `04-firebase-integration`, its technical scope covers the **complete backend, cloud persistence, and AI service integration** defined in [docs/cahier_des_charges.md](../../docs/cahier_des_charges.md) and [2026-12-05-flutter-firebase-design.md](../../docs/superpowers/specs/2026-12-05-flutter-firebase-design.md):

1. **Firebase Authentication:** Email/password login and session persistence.
2. **Cloud Firestore:** Real-time storage and offline caching for `users`, `classes`, `sessions`, `attendance`, `complaints`, and `notifications` (with Firestore security rules).
3. **FastAPI Backend Service:** HTTP/HTTPS API wrapping the AI attendance-assistance endpoints.
4. **AI Services:**
   - Facial recognition (`face_recognition` 128-D embeddings stored in SQLite on the AI service—never exposed to Flutter or stored in Firestore, with no raw photos retained).
   - Voice recognition (on-device `speech_to_text`, with optional server-side `faster-whisper`).
   - Mandatory human validation (`checked_by_human = true`) before any attendance record is finalized.

## Current Implementation Status (Distinguished by Component)

| Component | Current State | Repository Reference |
|---|---|---|
| **Flutter serialization models** | **Implemented (local models only):** `fromMap` / `toMap` defined on Dart models | `mobile/app/lib/models/*.dart` |
| **SQLAlchemy reference schema** | **Implemented as reference only:** `User`, `Admin`, `Prof`, `Etudiant`, `Seance`, `Presence`, `Reclamation`, `Video`, `FaceTemplate`; not connected to Flutter or runtime DB | [backend/app/models.py](../../backend/app/models.py) |
| **Facial recognition feasibility prototype** | **Standalone prototype only:** Local Python/OpenCV/`face_recognition` webcam demo with `encodings.pkl` cache; not wrapped in FastAPI yet | [face_recognition_demo.py](../../face_test/face_recognition_demo.py) |
| **Voice recognition (`speech_to_text` / `faster-whisper`)** | **UI simulation only (Pending):** Neither package nor backend service is integrated; the Flutter interface currently displays a local simulated voice roll-call workflow | [session_details.dart](../../mobile/app/lib/screens/session_details.dart) |
| **Firebase + FastAPI architecture spec** | **Proposed / Designed:** Architecture, Spark plan limits, and privacy constraints documented | [2026-12-05-flutter-firebase-design.md](../../docs/superpowers/specs/2026-12-05-flutter-firebase-design.md) |
| **Firebase SDK in Flutter (`firebase_core`, `firebase_auth`, `cloud_firestore`)** | **Pending:** Not yet listed in [pubspec.yaml](../../mobile/app/pubspec.yaml); app currently uses `MockAppState` | [pubspec.yaml](../../mobile/app/pubspec.yaml) |
| **FastAPI HTTP endpoints & SQLite embedding store** | **Pending:** No FastAPI routes or HTTP client service connected yet | — |
| **Firestore schema documentation** | **Missing:** `docs/firestore_schema.md` is cited in the Cahier des Charges but does not exist yet | — |

## Assets Directory

- `assets/architecture/` — Reserved for system architecture, Firestore collection diagrams, and API sequence diagrams (currently empty).
- `assets/screenshots/` — Reserved for verified integration screenshots (Firebase Console rules/collections, API responses, live app integration—without committing credentials, API keys, or personal data).

## Pending Work

- Create `docs/firestore_schema.md` defining collections, fields, indexes, and security rules.
- Integrate Firebase Authentication and Cloud Firestore into `mobile/app/` and verify end-to-end persistence.
- Implement the FastAPI AI endpoints (face enrollment/scan with SQLite embeddings) and connect the Flutter client.
- Document verified integration results, API contracts, security rules, and the planned technical privacy safeguards, biometric consent mechanisms, human validation controls (`checked_by_human`), and data retention constraints described in the Cahier des Charges, along with relevant Law 09-08 and CNDP Délibération n° 478-2013 references. Formal legal compliance and CNDP authorization have not been verified.

---
*Parent index: [reports/README.md](../README.md)*
