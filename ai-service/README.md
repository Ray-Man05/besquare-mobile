# Smart Absence — AI Service (face)

A small Python/FastAPI service that enrolls student faces and proposes matches
for a classroom session. It is intentionally narrow:

- stores **128-D embeddings only** in SQLite — never images, names, or emails;
- **never writes attendance** — the teacher confirms every record in Flutter /
  Firestore;
- only searches the roster the caller sends with each scan;
- returns proposals with distance, margin and hit count, not a verdict.

Detection is [YuNet](https://github.com/opencv/opencv_zoo/tree/main/models/face_detection_yunet)
(MIT) and embeddings are [SFace](https://github.com/opencv/opencv_zoo/tree/main/models/face_recognition_sface)
(Apache-2.0), both run by OpenCV. Embeddings are L2-normalized, so `distance` is
the L2 distance between unit vectors and `bestScore` is their cosine similarity.

The wire contract is [`contract/openapi.yaml`](contract/openapi.yaml). Read
[`contract/README.md`](contract/README.md) for the frozen decisions.

This service is consumed by the Flutter app. When `AI_FIREBASE_PROJECT_ID` is
set it verifies the caller's Firebase ID token and reads that user's own
Firestore document (with the caller's token, so security rules apply).

**Scope:** this branch implements facial recognition only. Voice roll call
(`/voice/transcribe` in the module inventory) is not part of it.

## Status

- All five endpoints implemented against the contract, plus `/docs`.
- Fast suite (fake engine) and a real-engine smoke test; contract tests compare
  the generated schema with `contract/openapi.yaml`.
- Streamlit demo for manual enrollment/recognition.
- **Not wired into the Flutter app yet.** This PR only publishes the service and
  its contract so the mobile side can build against it.

## Requirements

- Python 3.11 or 3.12
- [uv](https://docs.astral.sh/uv/)

## Setup

```bash
cd ai-service
uv sync
uv run python scripts/fetch_models.py   # ~39 MB into models/ (git-ignored)
```

`fetch_models.py` downloads the YuNet and SFace ONNX files, checks their SHA-256
and skips files that are already correct. The service refuses to start without
them.

## Run

```bash
uv run uvicorn app.main:create_app --factory --host 127.0.0.1 --port 8000
```

- OpenAPI UI: <http://127.0.0.1:8000/docs>
- Health: <http://127.0.0.1:8000/health>
- Schema: <http://127.0.0.1:8000/openapi.json>

To let a phone on the same network reach it, bind all interfaces and open the
port in the firewall:

```bash
uv run uvicorn app.main:create_app --factory --host 0.0.0.0 --port 8000
```

## Consuming it from Flutter

The contract is `multipart/form-data` in and camelCase JSON out, so
`package:http` or `dio` can call it directly.

| Endpoint | Form fields | Files |
|---|---|---|
| `POST /face/enroll` | `studentId`, `consentVersion` | `images` (1–5) |
| `POST /face/scan` | `sessionId`, `classId`, `studentIds` (JSON array) | `frames` (1–8) |
| `GET /face/{studentId}` | — | — |
| `DELETE /face/{studentId}` | — | — |
| `GET /health` | — | — |

Rules that matter on the client side:

- `studentId` is the **Firebase uid**. Never send names, emails, or matricules.
- `studentIds` is a JSON-encoded array string, bounded by `AI_MAX_ROSTER`.
- Send **sampled JPEG frames**, not video, up to 8 MB each. 8 frames are enough;
  more are rejected. Full-resolution classroom photos work: large frames are
  searched at several scales so small faces in the back rows are found.
- Call `/face/scan` with the session roster only, then let the teacher confirm.
  Persist attendance (with `methode: "face"`, `checkedByHuman: true`) in
  Firestore from the app.
- If `AI_API_KEY` is set, send it as the `X-API-Key` header.
- If `AI_FIREBASE_PROJECT_ID` is set, send `Authorization: Bearer <Firebase ID token>`
  on every `/face/*` call. Enroll only for your own uid and only with
  `biometricConsent: true` on your user document (else `403 CONSENT_REQUIRED`);
  scan needs role `prof` or `admin`; read/delete need your own uid or role
  `admin`. Errors: `401 UNAUTHORIZED`, `403 FORBIDDEN`, `503 AUTH_UNAVAILABLE`.

Base URLs:

| Client | URL |
|---|---|
| Android emulator | `http://10.0.2.2:8000` |
| Physical device on LAN | `http://<laptop-lan-ip>:8000` |
| Desktop/web debug | `http://127.0.0.1:8000` |

Release Android builds need the `INTERNET` permission and cleartext HTTP allowed
for the demo host; prefer HTTPS or a scoped `networkSecurityConfig` instead of
`usesCleartextTraffic` when this moves past the demo.

## Demo UI (optional)

A single-file Streamlit front-end turns the API into a quick "add a face, then
recognize photos or a video" demo:

```bash
uv sync --group demo
uv run streamlit run demo/streamlit_app.py
```

- **Add a face**: name + one or more photos. One photo is sent twice to meet the
  API minimum; re-adding a name replaces their templates.
- **Recognize**: photos, a video, or both. Videos are sampled up to 8 frames and
  every frame is annotated with the proposed name or "unknown".
- **People**: check or delete stored templates.

Names only live in `demo/registry.json` (git-ignored); the API still receives
anonymous `studentId` values. The UI starts the API in-process on port 8000 when
nothing is listening there, so no second terminal is needed. Change the sidebar
URL to use another instance (or set `AI_BASE_URL`).

## Test

```bash
uv run pytest                      # fast suite, fake engine
uv run pytest -m slow              # real YuNet/SFace smoke test (needs the models)
uv run pytest --cov=app            # with coverage
```

The fast suite never loads the ONNX models. It uses a deterministic fake engine, so
matching, quality gates, aggregation, storage and HTTP shapes are testable in
isolation. The slow test needs a real face image; it defaults to the prototype
asset at `face_test/known_faces/the-dictator.png` and skips when that is absent.
Point it at any consented photo instead:

```bash
AI_TEST_FACE=/path/to/face.jpg uv run pytest -m slow
```

CI runs the fast suite only (`.github/workflows/ai-service.yml`).

## Configuration

Every value can be set through the environment (see `.env.example`).

| Variable | Default | Meaning |
|---|---|---|
| `AI_DB_PATH` | `data/templates.sqlite3` | SQLite file for embeddings |
| `AI_API_KEY` | unset | If set, required as `X-API-Key` on `/face/*` |
| `AI_CORS_ORIGINS` | `*` | Comma-separated allowed origins |
| `AI_FIREBASE_PROJECT_ID` | unset | If set, require a Firebase ID token (bearer) on `/face/*` |
| `AI_YUNET_MODEL` | `models/face_detection_yunet_2023mar.onnx` | YuNet detector file |
| `AI_SFACE_MODEL` | `models/face_recognition_sface_2021dec.onnx` | SFace embedding file |
| `AI_MATCH_DISTANCE` | `1.05` | Max L2 distance between unit vectors for a hit (about cosine 0.45) |
| `AI_MIN_MARGIN` | `0.10` | Min gap to the runner-up student |
| `AI_MIN_HITS` | `2` | Distinct frames needed to accept |
| `AI_MIN_FACE_PX` | `80` | Enrollment: reject faces smaller than this |
| `AI_SCAN_MIN_FACE_PX` | `32` | Scan: skip faces smaller than this |
| `AI_TOP_K` | `3` | Candidates returned per detection |
| `AI_MAX_FRAMES` | `8` | Frames per scan |
| `AI_MAX_FRAME_BYTES` | `8388608` | Max bytes per frame |
| `AI_MAX_ENROLL_IMAGES` | `5` | Photos per enrollment |
| `AI_MAX_ENROLL_IMAGE_BYTES` | `5242880` | Max bytes per enrollment photo |
| `AI_MIN_ENROLL_ACCEPTED` | `2` | Usable photos required to enroll |
| `AI_MAX_ROSTER` | `200` | Students per scan |
| `AI_BLUR_MIN` | `60` | Min normalized sharpness (128×128 crop) |
| `AI_BRIGHTNESS_MIN` / `AI_BRIGHTNESS_MAX` | `0.15` / `0.95` | Enrollment brightness window |
| `AI_FRAME_BRIGHTNESS_MIN` / `AI_FRAME_BRIGHTNESS_MAX` | `0.08` / `0.98` | Scan frame brightness window |
| `AI_MIN_FRAME_SIDE` | `64` | Min frame side in pixels |

## Layout

```
app/
  main.py            FastAPI routes and app factory
  config.py          settings from env
  schemas.py         camelCase wire models
  mappers.py         dataclass -> wire model
  errors.py          stable error envelope
  face/
    engine.py        OpenCV YuNet + SFace wrapper (swappable in tests)
  auth.py            Firebase ID token check and user profile lookup
    quality.py       decode, blur, brightness, frame checks
    pipeline.py      enrollment and per-frame detection
    matching.py      distance, top-k, proposal aggregation
    uploads.py       upload/roster validation
    types.py         plain dataclasses
  store/sqlite_store.py  embeddings + audit events
scripts/
  fetch_models.py    downloads the ONNX models into models/
tests/
  fakes.py           deterministic engine and image builder
contract/
  openapi.yaml       source of truth
demo/
  streamlit_app.py   manual demo
```

## Data flow and privacy

1. Flutter enrolls a student with 1–5 photos and a `consentVersion`.
2. The service validates quality, computes embeddings, and replaces that
   student's templates. A failed enrollment leaves the previous ones intact.
3. During a session, Flutter samples frames and sends them with the roster uids.
4. The service returns detections and proposals; the teacher confirms in the app.
5. Withdrawing consent calls `DELETE /face/{studentId}`, which is idempotent.

Raw images are only held in memory for the duration of a request. Embeddings and
audit events stay in SQLite; attendance stays in Firestore.

## Known limits (deliberate for this step)

- `X-API-Key` is a demo guard. Production should set `AI_FIREBASE_PROJECT_ID`
  (without it, auth is off and a startup warning is logged) and restrict CORS to
  the app origin.
- SQLite is single-node. A real deployment would use Postgres or a vector store.
- Changing `AI_MODEL_VERSION` hides older templates from scans; students must
  re-enroll after a model change.
- No liveness/anti-spoofing yet. Teacher confirmation is the current control.
- No deployment target yet: the demo runs on the presenter's laptop over LAN.

## Troubleshooting

- `model file missing` at startup — run `uv run python scripts/fetch_models.py`.
- Emulator gets `Connection refused` — use `10.0.2.2`, not `localhost`, and run
  uvicorn with `--host 0.0.0.0`.
