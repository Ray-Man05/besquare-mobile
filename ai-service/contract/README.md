# AI Service — Contract

Source of truth: [`openapi.yaml`](openapi.yaml).

This contract is written before the implementation. The FastAPI app must expose
exactly these paths, methods, and response shapes. After implementation we compare
the generated schema (`/openapi.json`) with this file in a test.

## Decisions frozen here

| Decision | Choice | Why |
|---|---|---|
| Transport | `multipart/form-data` for enroll and scan | no base64 overhead, native FastAPI support |
| Wire casing | `camelCase` | matches the Flutter/Dart side and the existing Firestore model |
| Identity | `studentId` = Firebase uid | no names, emails, or matricules in the AI service |
| Scan roster | explicit `studentIds` JSON array in a form field | bounds 1:N search, no Firestore access from the AI service |
| Frame limit | 8 frames, ~2 MB each | enough evidence, bounded upload |
| Enrollment limit | 5 images, at least 2 usable | matches the cahier (multiple photos) |
| Embeddings | never returned, never in Firestore | privacy and the project rules |
| Attendance | never written by this service | teacher validation is mandatory |
| Score | display helper only | decision uses distance + margin |
| Delete | idempotent | safe retries on consent withdrawal |
| Voice | local faster-whisper, audio in memory only, never stored | privacy: no cloud, no audio persistence; transcript returned for app-side roster matching |

## Endpoint summary

| Method | Path | Purpose |
|---|---|---|
| GET | `/health` | readiness + model version |
| POST | `/face/enroll` | 1–5 photos → embeddings |
| POST | `/face/scan` | 1–8 frames + roster → detections + proposals |
| POST | `/face/scan-video` | 1 video → up to 8 sampled frames → detections + proposals |
| POST | `/face/enroll-embeddings` | on-device embeddings → SQLite templates |
| POST | `/face/scan-embeddings` | on-device embeddings → cosine matching |
| POST | `/voice/transcribe` | short WAV clip + `rosterNames` → local Whisper transcript (audio not stored) |
| GET | `/face/{studentId}` | enrollment metadata |
| DELETE | `/face/{studentId}` | erase templates |

## Local network / port / IP

The Flutter app calls this service directly over the same Wi-Fi/LAN:
- Start on `0.0.0.0:8000` (`uv run uvicorn app.main:app --host 0.0.0.0 --port 8000`).
- Find the PC IP (`hostname -I`, e.g. `192.168.11.172`; it changes with the network).
- In BeSquare **Paramètres → Service IA → Serveur IA**, enter the IP only (e.g. `192.168.11.172`); the app displays `http://<IP>:8000`. The setting is in memory and resets on cold start.
- Verify from the phone browser: `http://<IP>:8000/health`. Allow port 8000 in the PC firewall if needed.

Models: phone-side **YuNet** (detection) + **SFace / MobileFaceNet** (128-D embeddings) sent to `/face/enroll-embeddings` and `/face/scan-embeddings`; local **faster-whisper** (`small` int8 default) for `/voice/transcribe`. SQLite stores only 512-byte embedding BLOBs and enrollment events; audio/video/images are never stored or sent to a cloud.

## Generated schema check

Run the service and fetch `http://localhost:8000/openapi.json`. The contract test
(`tests/test_contract.py`) asserts that every path and method in this YAML exists
in the generated schema, and that the JSON wire names use camelCase.

## Example calls

```bash
curl http://localhost:8000/health

curl -X POST http://localhost:8000/face/enroll \
  -F "studentId=u_demo" \
  -F "consentVersion=v1" \
  -F "images=@photo.jpg" \
  -F "images=@photo.jpg" \
  -F "images=@photo.jpg"

curl -X POST http://localhost:8000/face/scan \
  -F "sessionId=s_demo" \
  -F "classId=cl_demo" \
  -F 'studentIds=["u_demo"]' \
  -F "frames=@frame.jpg" \
  -F "frames=@frame.jpg"

curl -X POST http://localhost:8000/face/scan-video \
  -F "sessionId=s_demo" \
  -F "classId=cl_demo" \
  -F 'studentIds=["u_demo"]' \
  -F "video=@classroom.mp4"

# Voice roll call (16 kHz mono PCM16 WAV; roster used as Whisper prompt)
curl -X POST http://localhost:8000/voice/transcribe \
  -F "audio=@voice.wav;type=audio/wav" \
  -F 'rosterNames=["Salmane Elouzi","Walid Idrissi Labkhati"]'
```

Replace `photo.jpg` / `frame.jpg` / `classroom.mp4` with any consented JPEG, PNG, or
short video. For a quick manual check in this repository,
`../face_test/known_faces/the-dictator.png` works when running from `ai-service/`.

If `AI_API_KEY` is set, add `-H "X-API-Key: ..."` to every request.
