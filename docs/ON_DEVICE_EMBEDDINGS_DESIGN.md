# On-Device Face Embeddings — Design Note (Option B)

**Status:** Implemented — Option B1 (phone computes embeddings, only embeddings sent to AI service)  
**Date:** 21 Dec 2026

> **Implementation:** runtime is **`opencv_dart` 2.3.3** (OpenCV 4.13 embedded, `FaceDetectorYN` + `FaceRecognizerSF`) rather than the `onnxruntime` plugin; models are bundled in `mobile/app/assets/models/`. Video frames are extracted on Android via `MediaMetadataRetriever` (platform channel). The old raw-media endpoints remain in the service but are no longer called by the app. **Students must be re-enrolled** (dlib and SFace embeddings are incompatible).
>
> **Device test — TECNO KF7j, 21 Dec 2026:** enrollment of `e1` (Salmane Elouzi) succeeded with 3 rotated camera photos → 3 SFace templates in SQLite (`POST /face/enroll-embeddings 200 OK`, UI « Visage inscrit (3 empreinte(s)) »). Scan request `POST /face/scan-embeddings 200 OK` without ANR after moving embeddings to a background isolate. See “Device findings” below.
>
> **Network requirement:** phone and PC must be on the same Wi-Fi/LAN; the PC IP changes (was `192.168.110.249`, now `192.168.11.172`) and the app's *Serveur IA* setting is in-memory (re-enter after cold start). Voice roll call is on-device and does **not** need this network.

## Network / port / IP setup (required before it works)

Face enrollment/scan and voice transcription both call the local AI service from the phone over the LAN. Before testing:

1. **Same Wi-Fi/LAN**: phone and PC must be on the same network/subnet (e.g. `192.168.11.x`); no cloud is involved.
2. **Start the service on all interfaces** from `ai-service/`:
   ```bash
   uv sync
   uv run uvicorn app.main:app --host 0.0.0.0 --port 8000
   ```
   (`--host 0.0.0.0` is required; `127.0.0.1` is unreachable from the phone.) Port: **8000**.
3. **Find the current PC Wi-Fi IP**: `hostname -I` (e.g. `192.168.11.172`). The IP changes with the network — an old value such as `192.168.110.249` will fail.
4. **Check the phone's Wi-Fi IP/subnet**: `adb shell ip -4 addr show wlan0` or the phone's Wi-Fi settings (e.g. `192.168.11.115`). ADB (USB or Wi-Fi) only controls the phone; the app itself calls `http://<PC-IP>:8000`.
5. **Configure the app**: BeSquare → **Paramètres → Service IA → Serveur IA** → enter the **IP only** (e.g. `192.168.11.172`); the app displays `http://<IP>:8000`. Save. This setting is kept in memory and **resets on a cold start** — re-enter it after restarting the app.
6. **Test from the phone browser**: `http://<PC-IP>:8000/health` must return `{"status":"ok",...}`. Allow port 8000 on the PC firewall if needed (`sudo ufw allow 8000/tcp`).
7. **Verify traffic** in the server log from the phone IP: `GET /face/<studentId>`, `POST /face/enroll-embeddings`, `POST /face/scan-embeddings`, `POST /voice/transcribe`.

For voice, the first transcription loads/downloads the `faster-whisper` model (`small` ≈ 460 MB; reuse a cache with `AI_VOICE_DOWNLOAD_ROOT` or select `AI_VOICE_MODEL=base`). Face and voice both require this same network/service.

## Models in use

| Piece | Model / runtime | Notes |
|---|---|---|
| Face detection | **YuNet** (OpenCV Zoo, ONNX, MIT, 232 KB) via `opencv_dart` 2.3.3 / OpenCV 4.13 | Box + 5 landmarks; runs on the phone |
| Face recognition | **SFace / MobileFaceNet** (OpenCV Zoo, ONNX int8 ≈ 9.9 MB, Apache-2.0) | 128-D embedding, L2-normalized; cosine ≥ 0.363, margin ≥ 0.08, ≥ 2 frames, top-3; runs on the phone |
| Video frames | Android `MediaMetadataRetriever` + OpenCV in-memory | ≤ 8 frames, video deleted right after extraction; rotation fallback 0/90/180/270°; threshold 0.6 + duplicate-box merge |
| Voice | **faster-whisper** 1.2.x (CTranslate2, CPU int8), default `small` (configurable `base`), MIT | Local PC service `/voice/transcribe`; roster `initial_prompt`; WAV PCM16 16 kHz mono in memory only; no cloud, never stored |
| Embedding storage | SQLite `face_templates` / `enrollment_events` | 512-byte BLOB (128 × float32); no video/images/scans stored |

## Goal

Respect the professor's security requirement: **no raw video or raw photos leave the phone**.
The phone detects faces, aligns them and computes 128-D face embeddings on-device;
it sends **only embeddings + minimal metadata** to the local AI service, which
matches them against stored templates and returns proposals for teacher validation.

> Note: this is the "on-device recognition" Option B from
> `docs/research/face_recognition_libs.md`, stronger than the "phone extracts JPEG
> frames" option in `docs/VIDEO_SCAN_DESIGN.md` (that one still sends images).

## Approaches considered

| Option | How | Trade-offs | Status |
|---|---|---|---|
| **B1 — On-device embeddings + server matching (chosen)** | Phone runs YuNet + SFace ONNX locally; sends embeddings + boxes + frame index to `POST /face/scan-embeddings`; enrollment sends embeddings to `POST /face/enroll-embeddings`. Server matches against SQLite templates and returns the usual proposals. | Raw media never leaves phone; server keeps embeddings in SQLite (not Firestore); needs on-device ML, new endpoints and re-enrollment (new model). | Chosen |
| **B2 — Full on-device recognition** | Phone also stores templates and matches locally; nothing sent to the AI service. | Strongest privacy; template sync/revocation/encryption on device, contradicts "embeddings stay in service SQLite". | Not chosen — option for later |
| **A (current)** | Phone sends raw video/photos to local FastAPI service which computes embeddings (dlib). | Simple, already working; raw media is transmitted to the AI module. | To be replaced in the app |

### Model / runtime options

| Piece | Option | Notes |
|---|---|---|
| Embedding model | **SFace (MobileFaceNet, OpenCV Zoo)** — Apache-2.0, 128-D, cosine threshold ≈ 0.363 (L2 1.128) | Same family as PR #10's server-side model; int8 ≈ 9.9 MB (accuracy 0.9932 vs 0.9940), fp32 38.7 MB. **Recommended.** |
| Detector | **YuNet (OpenCV Zoo)** — MIT, 232 KB, returns box + 5 landmarks | 5 landmarks used to align crops to 112×112 (same template as SFace). |
| Runtime | **`opencv_dart` 2.3.3 (OpenCV 4.13 embedded)** — chosen | Runs YuNet `FaceDetectorYN` + SFace `FaceRecognizerSF` directly in Dart/FFI; native libs build via native assets on Android arm64. `onnxruntime` plugin considered but not used. |
| Alternative model | MobileFaceNet/ArcFace TFLite | Licence less clear; would require conversion and threshold calibration. Not chosen. |

### Video frame extraction options

| Option | How | Trade-offs |
|---|---|---|
| **Native platform channel (chosen)** | Keep `image_picker.pickVideo`; Android `MediaMetadataRetriever` extracts up to 8 frames (iOS `AVAssetImageGenerator` later); frames stay in memory, then deleted. | Small native code, no new plugin, Android first (TECNO target). |
| Live camera preview | `camera` plugin captures frames during a preview session. | Earlier Gradle conflict with `camera`; more lifecycle work. |
| Phone extracts JPEG frames & sends images | `VIDEO_SCAN_DESIGN.md` Option B. | Still sends face images — does not satisfy the professor's requirement. |

## Planned flow (B1)

1. **Enrollment:** teacher takes photos (already local) → phone runs YuNet detect + SFace embedding for each usable photo → sends `{studentId, consentVersion, modelVersion, embeddings: [[...], ...]}` to `POST /face/enroll-embeddings` → server stores templates in SQLite (no images).
2. **Scan:** teacher records one short video (existing `pickVideo`) → Android native extracts up to 8 frames in memory → per frame, phone detects faces (YuNet), aligns to 112×112 (5 landmarks), computes embeddings (SFace) → sends `{sessionId, classId, modelVersion, frames: [{frameIndex, faces: [{box, embedding}]}]}` to `POST /face/scan-embeddings` → server matches embeddings (cosine similarity) against roster templates, aggregates ≥ 2 frames, returns `ScanResponse`.
3. Teacher confirms proposals → attendance written to Firestore as today (`methode: 'face'`, `checkedByHuman: true`).
4. Raw video/photo files are deleted/never uploaded; only embeddings, boxes and frame indexes transit to the local AI service over LAN.

## Server changes

- New `POST /face/enroll-embeddings` and `POST /face/scan-embeddings` JSON endpoints (contract + tests); existing raw-media endpoints stay deprecated for reference/benchmarks but the app no longer calls them.
- Matching supports SFace cosine similarity (config thresholds), keeps roster constraint and ≥ 2 hits rule; store keeps `model_version` per template.
- **Migration:** existing dlib 128-D templates are not compatible with SFace vectors; each student must be re-enrolled once. Old-model templates are ignored (not matched).

## Device findings (TECNO KF7j, Android 11 — 21 Dec 2026)

1. **Rotated camera photos:** the TECNO camera app saves photos rotated 90° with no EXIF orientation; YuNet found 0 faces on the raw image. `OnDeviceFaceEngine.detectAndEmbed` now tries 0°, 90° CW, 180°, 90° CCW and stops at the first orientation with detections; boxes are mapped back to the original image coordinates.
2. **Detection threshold & duplicate boxes:** threshold lowered from 0.70 to 0.60 (0.70 rejected the real test photo); overlapping boxes for the same tilted face are merged by overlap-over-smaller-area > 0.35, keeping the best score. `embedSingleFace` now accepts the photo only when exactly one distinct face remains.
3. **ANR on 8-frame scan:** computing embeddings for 8 frames on the Flutter UI isolate blocked > 5 s and the system killed the app. Embedding now runs in `Isolate.run` for both enrollment (`student_detail.dart`) and scan (`session_details.dart`); model file extraction stays on the main isolate (`OnDeviceFaceEngine.ensureModelFiles()`), the isolate uses `initWithModelFiles(yunet, sface)`.
4. **Server storage after enrollment:** 3 rows for `e1` in `face_templates` with 512-byte BLOB (128 × float32) and `model_version = face_recognition-sface-2021dec-int8-v1`; one `enrollment_events` row (`enroll`, `template_count=3`). Scan requests are **not** stored in SQLite (no table for video/frames/boxes); old dlib templates (`e5`, 2 rows) stay but are filtered out by `modelVersion`.
5. **Same network:** PC and phone must share the same Wi-Fi/LAN. TECNO test: phone `192.168.11.115`, PC `192.168.11.172`, service `0.0.0.0:8000`; app **Paramètres → Serveur IA** is in-memory and resets on cold start. Voice roll call is local and independent of this network.

## Constraints / costs

- APK grows by ≈ 10–15 MB (SFace int8 9.9 MB + YuNet 232 KB + OpenCV native libs).
- On-device inference ≤ 8 frames, executed off the UI isolate (`Isolate.run`); UI stays responsive.
- Privacy: no raw face media (video/image) sent at all; phone sends only 128-D embeddings (+ boxes/frame indexes). SQLite stores only enrollment embeddings, never scan frames/video. Voice path is now Option B: short WAV clips transit the local LAN to the PC (`faster-whisper`), are processed in memory and discarded immediately — never stored, no cloud (`VOICE_ROLL_CALL_DESIGN.md`).

## Tests

- Dart: 98 tests pass; `flutter analyze` no issues on changed files; real-model test `test/face/on_device_face_engine_test.dart`.
- Python: 113 tests pass, including `tests/test_embeddings_api.py` (12 tests: enroll/scan embeddings, cosine matching, model-version isolation, validation errors).
- Device: enrollment tested end-to-end on TECNO (3 SFace templates, only JSON sent); video/photo face scan confirmed working and fast by the user (21 Dec 2026); scan call returns 200 with no ANR. Enrollment requires sharp, well-lit photos (blurry photos correctly rejected); 90°-rotated TECNO photos handled by rotation fallback; `Isolate.run` closure must be top-level (a closure defined in a `State` method captured `this` → `Illegal argument in isolate message`, fixed). Voice: on-device STT proved unreliable for student names and was replaced by Option B — local `faster-whisper` via `POST /voice/transcribe` with a roster prompt; audio is in-memory only and never stored (see `VOICE_ROLL_CALL_DESIGN.md`). Face pipeline unchanged.
