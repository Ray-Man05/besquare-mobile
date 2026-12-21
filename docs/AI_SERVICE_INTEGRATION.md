# AI Service Integration — Option Analysis

**Status:** Decision recorded — Option 1 selected  
**Date:** 18 Dec 2026  
**Project:** Smart Absence / BeSquare (mobile-minip)

> **Update 21 Dec 2026 — face flow is Option B (on-device embeddings) and voice flow is Option B (local faster-whisper).**
>
> - **Face:** the app no longer sends raw photos or video to the AI service. The phone runs **YuNet** (OpenCV Zoo, MIT, 232 KB) for detection and **SFace / MobileFaceNet** (OpenCV Zoo, Apache-2.0, int8 ≈ 9.9 MB) for 128-D embeddings via `opencv_dart` / OpenCV 4.13; it sends only JSON embeddings to `POST /face/enroll-embeddings` and `POST /face/scan-embeddings`. Video stays on the phone: `MediaMetadataRetriever` extracts ≤ 8 frames in memory, the temp video is deleted, frames are analyzed locally (rotation fallback 0/90/180/270°, YuNet threshold 0.6, duplicate-box merge, 112×112 alignment, L2-normalized SFace embedding). The service matches cosine similarity (≥ 0.363, margin ≥ 0.08, ≥ 2 frames, top-3) against SQLite templates filtered by roster + `modelVersion`; SQLite stores only 512-byte embedding BLOBs (`face_templates`) and enrollment audit rows (`enrollment_events`) — never images/videos/scans. Teacher validation is mandatory (`checkedByHuman: true`).
> - **Voice:** Option A (`speech_to_text` on phone) was removed (student names poorly recognized). **Option B** uses local **faster-whisper** 1.2.x (MIT, CTranslate2 CPU int8, default `small` ≈ 460 MB, configurable `base`) in `POST /voice/transcribe` with the roster names as `initial_prompt`; the app records WAV PCM16 16 kHz mono **in memory** (no file on phone), uploads ≤ 1 MB / ≤ 28 s (server limit 30 s), audio is processed in memory and never stored/logged, silence gate returns empty transcript, no cloud. Transcript is matched to the roster by the improved Dart matcher and validated by the teacher.
> - **Network / port / IP setup (required before it works):** phone and PC must be on the **same Wi-Fi/LAN**; start the service with `cd ai-service && uv run uvicorn app.main:app --host 0.0.0.0 --port 8000`; find the PC IP with `hostname -I` (e.g. `192.168.11.172`; old `192.168.110.249` fails); phone IP e.g. `192.168.11.115`; in BeSquare **Paramètres → Service IA → Serveur IA** enter the IP only (displays `http://<IP>:8000`; in-memory setting resets on cold start); test `http://<PC-IP>:8000/health` from the phone browser; allow port 8000 on the PC firewall if needed. The first voice call loads/downloads the Whisper model (`AI_VOICE_DOWNLOAD_ROOT` to reuse a cache). See [ON_DEVICE_EMBEDDINGS_DESIGN.md](ON_DEVICE_EMBEDDINGS_DESIGN.md), [VOICE_ROLL_CALL_DESIGN.md](VOICE_ROLL_CALL_DESIGN.md) and [AI_IMPLEMENTATION_OVERVIEW.html](AI_IMPLEMENTATION_OVERVIEW.html) (local HTML overview, not committed). Raw-media endpoints below are kept for reference only and no longer called by the app.

---

## Goal

Connect the Flutter mobile app to the existing Python/FastAPI AI service (`ai-service/`) so that face recognition and voice roll call are real, not simulated.

---

## Options Considered

### Option 1: Direct HTTP — Flutter → Python AI Service (SELECTED)

**Flow:** Flutter camera captures frames → `POST /face/scan` (multipart/form-data with `sessionId`, `classId`, `studentIds`, `frames`) → Python service returns proposals → teacher confirms in Flutter → Flutter writes attendance to Firestore via `applyBatchPresences()`.

| Pros | Cons |
|------|------|
| Simplest architecture — matches the existing contract exactly (`contract/openapi.yaml`) | Flutter needs network permission and cleartext HTTP config (or HTTPS) for the AI service URL |
| No extra infrastructure to run or maintain | No central auth gateway — API key is the only protection (demo-grade per contract) |
| AI service stays independent (no Firebase/Firestore dependency, as designed) | AI service must be reachable from the device/emulator |
| Easy to test with the emulator via `http://10.0.2.2:8000` | |

### Option 2: Flutter → Firebase Cloud Function → Python AI Service

**Flow:** Flutter → Firebase Function → Python AI service → response back through Function → Flutter writes to Firestore.

| Pros | Cons |
|------|------|
| Central place to add auth (verify Firebase ID token before forwarding) | Adds a layer of infrastructure (Firebase Functions) that must be deployed and maintained |
| Can enforce teacher role checks | Cold starts, extra latency, extra cost |
| Hides the AI service URL from the client | The contract explicitly says the AI service "has no Firebase/Firestore dependency of its own" — adding Functions couples it |
| | More moving parts to debug |

### Option 3: Flutter → Existing Backend (`backend/`) → Python AI Service

Route through the backend directory (currently minimal: just `backend/app/models.py`).

| Pros | Cons |
|------|------|
| Single entry point for all external service calls | `backend/` is essentially empty — would need to build a whole proxy service |
| Easy to add logging, rate limiting, auth | Adds latency and complexity for what is essentially a pass-through |
| | Not aligned with the existing contract, which assumes direct client-to-AI-service calls |

### Option 4: On-device ML in Flutter (no Python service)

Run face detection/embedding entirely on the device using a Flutter plugin (e.g., `tflite_flutter`, `google_ml_kit`).

| Pros | Cons |
|------|------|
| No network dependency for scanning | Abandons the existing `ai-service` entirely (already built, tested, documented) |
| Works offline | 128-D dlib embeddings are not easily replicated on-device in Flutter |
| No server to run | Model size increases app bundle |
| | Would require rethinking enrollment storage (SQLite embeddings vs. local device storage) |

---

## Decision: Option 1 (Direct HTTP)

**Rationale:** It matches the existing contract, requires no new infrastructure, and the AI service is already built to be consumed this way.

### Implementation Steps

1. **Add an API client class** in Flutter (e.g., `mobile/app/lib/services/ai_service_client.dart`)
   - Wrap `POST /face/enroll`, `POST /face/scan`, `GET /face/{studentId}`, `DELETE /face/{studentId}`, `GET /health`
   - Use `package:http` or `dio` with multipart/form-data support
   - Support `X-API-Key` header when `AI_API_KEY` is configured

2. **Wire camera/image picker** to capture frames
   - Capture sampled JPEG frames (1–8 frames per scan)
   - Send to `/face/scan` with `sessionId`, `classId`, `studentIds` (JSON array), `frames`

3. **Replace simulation bottom sheets** in `mobile/app/lib/screens/session_details.dart`
   - Replace `_showFaceScanSheet` (currently simulated) with real `/face/scan` calls
   - Replace `_showVoiceRollCallSheet` (currently simulated) — voice is not yet implemented in the AI service; this is a follow-up
   - Show proposals (student_id, distance, score, hits, margin, accepted) for teacher confirmation

4. **Handle enrollment flow** (`/face/enroll`)
   - Tie to `biometricConsent` field on the `User` model
   - Only enroll students who have consented (Law 09-08, CNDP n° 478-2013)
   - 1–5 photos per student, at least 2 usable required

5. **Add network configuration**
   - Android emulator: `http://10.0.2.2:8000`
   - Physical device on LAN: `http://<laptop-lan-ip>:8000`
   - Desktop/web debug: `http://127.0.0.1:8000`

### Data Flow (with teacher confirmation)

1. Professor opens session details → taps "Scan Facial (IA)"
2. Flutter captures frames, sends to `POST /face/scan` with roster UIDs
3. Python service returns proposals with `accepted` flag (recommendation only)
4. Teacher reviews and confirms/rejects each student in Flutter
5. On confirm, Flutter calls `applyBatchPresences(methode: 'face', modelVersion: 'face_recognition-v1')` → writes to Firestore
6. Attendance is marked `checkedByHuman: true`

### Constraints from Repo Rules

- **Teacher confirmation is mandatory** — the AI service never auto-writes attendance
- **No secrets in Git** — API keys, service account JSON stay local only
- **Biometric consent** — face enrollment only for students with `biometricConsent: true`
- **No cross-module database joins** — data sharing goes through service layers
- **Firestore rule changes require tests** — if rules are modified for this feature, add tests under `firebase/tests/`

### Known Limits (from AI service)

- `X-API-Key` is a demo guard; production must verify Firebase ID token and teacher role
- SQLite is single-node; production would use Postgres or vector store
- HOG detection is CPU-friendly but weak on small/angled faces; CNN available behind `AI_DETECTOR_MODEL=cnn`
- No liveness/anti-spoofing yet; teacher confirmation is the current control

---

## Follow-up (not in scope for Option 1)

- Voice roll call (`/voice/transcribe`) — not part of the AI service yet; would need a new endpoint or service
- Production auth (Firebase ID token verification on the AI service)
- HTTPS / network security config for release builds
- Deployment target for the Python service (currently runs on presenter's laptop over LAN)

---

## Implementation Summary (current state)

**Status:** Face enrollment + face scan wired end-to-end between Flutter and the Python AI service. Verified on a physical TECNO device.

### How it works now

1. **AI service running on the host laptop**
   - `cd ai-service && uv run uvicorn app.main:app --host 0.0.0.0 --port 8000`
   - Embeddings stored in `ai-service/data/templates.sqlite3` (`face_templates`, `enrollment_events`).
2. **Enrollment (new)**
   - Teacher/admin opens a student from any dashboard/class/session → **"Reconnaissance faciale"** section on `StudentDetail`.
   - `GET /face/{studentId}` shows status (`Aucune empreinte faciale` / `Visage inscrit (N empreintes)`).
   - **"Inscrire le visage"** (enabled only when `biometricConsent == true`): captures 3 photos via `image_picker` → `POST /face/enroll` (`studentId` = Firebase uid, `consentVersion: v1`, `images`) → 128-D embeddings stored server-side (no images kept).
   - **"Supprimer"** → `DELETE /face/{studentId}` (idempotent, consent withdrawal).
3. **Scan (replaced simulation)**
   - Session details → **"Scan Facial (IA)"** sheet → teacher captures 8 photos → `POST /face/scan` with `sessionId`, `classId`, `studentIds` (JSON roster of consented students) and `frames`.
   - Service detects faces per frame, embeds each face, then matches against the SQLite templates for the roster (Euclidean distance ≤ 0.60, margin ≥ 0.08, hits in ≥ 2 distinct frames).
   - Sheet shows detections/proposals with confidence; teacher checks/unchecks and confirms.
   - Confirmation writes attendance to Firestore via `applyBatchPresences(methode: 'face', modelVersion: 'face_recognition-v1', checkedByHuman: true)`.
4. **Configuration**
   - Server host configurable at runtime: **Paramètres → Service IA → Serveur IA** (`AppState.aiServerHost`, default `192.168.110.249`).
   - Client timeouts: `requestTimeout` 15 s (health/status/delete), `scanTimeout` 120 s (enroll/scan, CPU work).
   - Network failures surface friendly French messages (`AiServiceNetworkException`) instead of raw `ClientException`.
   - Android manifest: `INTERNET`, `CAMERA`, `RECORD_AUDIO` permissions, camera features, `usesCleartextTraffic="true"`.

### Files created

| File | Purpose |
|---|---|
| `mobile/app/lib/services/ai_service_client.dart` | HTTP client for `/health`, `/face/enroll`, `/face/scan`, `GET/DELETE /face/{id}`; multipart upload; timeouts; friendly errors; optional `X-API-Key` |
| `mobile/app/lib/services/ai_service_models.dart` | DTOs matching the OpenAPI contract (`HealthResponse`, `ScanResponse`, `Proposal`, `Detection`, `Candidate`, `Box`, `FrameRejection`, `EnrollResponse`, `EnrollItem`, `FaceStatusResponse`, `DeleteResponse`, exceptions) |
| `mobile/app/lib/services/ai_service_config.dart` | Base URL config factories (`emulator`, `lan`, `localhost`) |
| `mobile/app/lib/services/camera_capture_service.dart` | `image_picker` wrapper: `captureImage`, `captureMultiple(1–8)`, `pickFromGallery` |
| `mobile/app/test/services/ai_service_client_test.dart` | 11 unit tests: model parsing, input validation, API key header, error mapping, network failure, timeout |
| `docs/AI_SERVICE_INTEGRATION.md` | This document — option analysis + implementation summary |

### Files modified

| File | Change |
|---|---|
| `mobile/app/pubspec.yaml` | Added `http: ^1.3.0`, `image_picker: ^1.1.2` (camera plugin removed after Gradle conflict) |
| `mobile/app/pubspec.lock` | Dependency lock update |
| `mobile/app/android/app/src/main/AndroidManifest.xml` | `INTERNET`, `CAMERA`, `RECORD_AUDIO` permissions; camera features; `usesCleartextTraffic="true"` |
| `mobile/app/lib/state/app_state.dart` | Added in-memory `aiServerHost` / `setAiServerHost()` |
| `mobile/app/lib/screens/session_details.dart` | Replaced simulated face scan sheet with real capture → `/face/scan` → teacher-confirm flow; uses `state.aiServerHost` |
| `mobile/app/lib/screens/student_detail.dart` | Added "Reconnaissance faciale" section + `_FaceEnrollmentCard` (status, enroll, delete) |
| `mobile/app/lib/screens/settings_screen.dart` | Added "Service IA" section to edit the server host |

### Verification

- `flutter test` → **77/77 passed** (11 new AI service tests).
- `flutter analyze` → no errors/warnings (only pre-existing info-level items).
- Debug APK built and installed on TECNO KF7j (`com.fstmarrakech.smart_absence`).
- End-to-end: enroll a face via `/face/enroll`, then `/face/scan` returns matching proposal (verified with sample face `distance: 0.0`, `score: 1.0`); confirmed working on device by the user.

### Current limits / notes

- Templates live only in `ai-service/data/templates.sqlite3` on the host laptop (not in Firestore, server not yet deployed).
- Scan requires **same Wi-Fi/LAN** between phone and laptop (host IP + ufw port 8000 open).
- 8 photos are taken one-by-one through the system camera (`image_picker` opens the camera each time) — slow UX.
- Analysis is CPU-bound: ~2.4 s per 1920×1080 frame with dlib HOG; 8 frames ≈ 20 s+.
- A proposal is `accepted` only with hits in ≥ 2 distinct frames.
- AI service remains demo-grade (optional `X-API-Key`, no Firebase token verification, cleartext HTTP allowed globally).
- `RECORD_AUDIO` permission is present in the manifest though voice is not implemented yet.

### Video scan (implemented)

- `POST /face/scan-video` samples up to 8 frames from a short classroom video (≤ 50 MB, ≤ 30 s) and reuses the existing detection/matching pipeline. Raw video is decoded transiently and never stored.
- Flutter: **Enregistrer une vidéo** is the primary scan action; **Capturer des frames (photos)** remains as fallback.
- Details and alternatives: `docs/VIDEO_SCAN_DESIGN.md`.

### Follow-ups to discuss

- **Different networks**: phone and AI service not on the same LAN (tunnel/reverse proxy, VPN/Tailscale, or cloud deployment).
- **Video instead of photos** — implemented (Option A). On-device embeddings remain a future privacy-hardening option.

