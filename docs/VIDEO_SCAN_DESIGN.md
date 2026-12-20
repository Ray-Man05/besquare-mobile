# Video Classroom Scan — Design Note

**Status:** Implemented — Option A (server extracts frames from one video)  
**Date:** 20 Dec 2026

## Goal

The professor records **one short video** while panning the classroom. The AI
service extracts up to **8 frames** and runs the existing face detection/matching
pipeline. The previous 8-photo flow stays as a secondary fallback.

## Approaches considered

| Option | How | Trade-offs | Status |
|---|---|---|---|
| **A — Server extracts frames (chosen)** | App records video (`image_picker.pickVideo`) → `POST /face/scan-video` → AI service samples ≤ 8 frames with OpenCV/FFmpeg → existing pipeline. | Minimal app code, no new plugin, reuses existing pipeline; larger upload, bounded at 50 MB / 30 s. | Implemented |
| **B — Phone extracts frames** | App extracts ≤ 8 frames on-device → existing `POST /face/scan`. | Keeps contract unchanged and uploads small; needs native code or a video-frame plugin. | Not implemented — option for later |
| **C — Live camera preview** | In-app preview; sample frames during one camera session. | Best UX and smallest upload; needs fixing `camera` plugin Gradle conflict + lifecycle work. | Not implemented — option for later |

Why A: matches the professor's workflow with the least new code and no new dependency.

## Implemented flow (A)

1. Session details → **Scan Facial (IA)** → **Enregistrer une vidéo** (max 30 s).
2. App sends multipart `sessionId`, `classId`, `studentIds`, `video` to `POST /face/scan-video`.
3. AI service decodes the video transiently (temp file deleted immediately; **no raw video stored**), samples ≤ 8 evenly spaced JPEG frames, runs `build_detections` + `aggregate_proposals`, and returns the same `ScanResponse`.
4. Professor confirms proposals → attendance written to Firestore (`methode: 'face'`, `checkedByHuman: true`).
5. **Capturer des frames (photos)** keeps the earlier 8-photo flow as fallback.

**Limits:** video ≤ 50 MB and ≤ 30 s; up to 8 sampled frames; CPU analysis ≈ 2.4 s/frame; a proposal needs hits in ≥ 2 distinct frames. Only 128-D embeddings are stored (SQLite); raw video/frames are never persisted.
