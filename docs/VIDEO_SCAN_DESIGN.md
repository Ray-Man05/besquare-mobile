# Video Classroom Scan — Design Note

**Status:** Superseded by Option B — on-device embeddings and local frame analysis; the raw video is **never sent** to the AI service. See `docs/ON_DEVICE_EMBEDDINGS_DESIGN.md` and `docs/AI_SERVICE_INTEGRATION.md`.
**Date:** 20 Dec 2026 (updated 21 Dec 2026)

## Goal

The professor records **one short video** while panning the classroom. The phone
extracts up to **8 frames locally**, computes face embeddings on-device, and sends
only embeddings + boxes + frame indexes to the local AI service. The 8-photo
option remains as a backup.

## Models and data flow (implemented Option B)

- **Frame extraction (phone):** `image_picker.pickVideo` (≤ 30 s) → Android
  `MediaMetadataRetriever` extracts ≤ 8 frames **in memory**; the temporary video
  file is deleted immediately after extraction.
- **Face detection (phone):** **YuNet** (OpenCV Zoo, ONNX, MIT, 232 KB) via
  `opencv_dart` 2.3.3 / OpenCV 4.13. Frames decoded with OpenCV, resized (long side
  ≤ 1024 px); threshold **0.6**; if no face is found the frame is retried rotated
  90/180/270° (TECNO photos/videos can be rotated without EXIF); overlapping boxes
  for the same face are merged. Runs in `Isolate.run` (off the UI isolate; prevents
  ANR on 8 frames).
- **Face recognition (phone):** **SFace / MobileFaceNet** (OpenCV Zoo, int8 ≈ 9.9 MB,
  Apache-2.0). Each face is aligned to 112×112 from YuNet's 5 landmarks, embedded
  into a **128-D** vector, L2-normalized. `modelVersion =
  face_recognition-sface-2021dec-int8-v1`.
- **Payload sent (LAN only):** JSON to `POST /face/scan-embeddings`:
  `{sessionId, classId, studentIds, modelVersion, frames:[{frameIndex, faces:[{box:{top,right,bottom,left}, embedding:[128 floats]}]}]}`.
  **No video, no image, no frame bytes** transit or are stored.
- **Server:** validates 128 finite floats; loads SQLite templates for the roster
  and same `modelVersion`; cosine similarity ≥ **0.363**, margin ≥ **0.08**, ≥ 2
  distinct frames, top-3; returns proposals for teacher validation. Scan payloads
  are processed in memory and **not stored** in SQLite (only enrollment templates
  are stored: 512-byte embedding BLOB per row).
- **Validation:** the teacher checks proposals; Firestore attendance is written
  with `methode: "face"`, score, `modelVersion`, `checkedByHuman: true`.
- **Photos fallback:** "Capturer des frames (photos)" — 8 photos analyzed with the
  same on-device pipeline.

## Network / port / IP setup (required before it works)

1. Phone and PC on the **same Wi-Fi/LAN** (same subnet, e.g. `192.168.11.x`); no cloud.
2. On the PC from `ai-service/`: `uv sync` then
   `uv run uvicorn app.main:app --host 0.0.0.0 --port 8000` (port **8000**, bind
   `0.0.0.0`, not `127.0.0.1`).
3. Current PC IP: `hostname -I` (e.g. `192.168.11.172`; old `192.168.110.249` fails when the network changes).
4. Phone Wi-Fi IP/subnet: `adb shell ip -4 addr show wlan0` (e.g. `192.168.11.115`).
5. In BeSquare **Paramètres → Service IA → Serveur IA**: enter IP only (e.g.
   `192.168.11.172`, app displays `http://<IP>:8000`); setting is in memory and
   resets on cold start.
6. Test `http://<PC-IP>:8000/health` in the phone browser; allow port 8000 in the
   PC firewall if needed. Server log should show `POST /face/scan-embeddings 200 OK`
   from the phone IP.

## Approaches considered

| Option | How | Trade-offs | Status |
|---|---|---|---|
| **A — Server extracts frames** | App records video → `POST /face/scan-video` → AI service samples ≤ 8 frames. | Minimal app code; but raw video leaves the phone (does not meet security requirement). | Superseded / retained only for reference (not called by app) |
| **B1 — Phone extracts frames + computes embeddings** | Phone extracts ≤ 8 frames, runs YuNet + SFace, sends only embeddings/boxes/frame indexes to `/face/scan-embeddings`. | Raw media never leaves phone; needs on-device models/Re-enrollment; fast on TECNO. | **Implemented (chosen)** |
| **C — Live camera preview** | In-app preview samples frames during one camera session. | Best UX/smallest upload; camera plugin lifecycle work. | Not implemented — optional later |

**Security note:** with Option B, video and frames remain on the phone and are
never sent or persisted; only 128-D embeddings, boxes and frame indexes transit
the local Wi-Fi to the PC service. No cloud AI is used.
