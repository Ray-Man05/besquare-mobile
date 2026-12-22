# Smart Absence — AI Service (face)

A small Python/FastAPI service that enrolls student faces and proposes matches
for a classroom session. It is intentionally narrow:

- stores **128-D embeddings only** in SQLite — never images, names, or emails;
- **never writes attendance** — the teacher confirms every record in Flutter /
  Firestore;
- only searches the roster the caller sends with each scan;
- returns proposals with distance, margin and hit count, not a verdict.

The wire contract is [`contract/openapi.yaml`](contract/openapi.yaml). Read
[`contract/README.md`](contract/README.md) for the frozen decisions.

This service is consumed by the Flutter app; it has no Firebase/Firestore
dependency of its own.

**Scope:** this branch implements facial recognition only. Voice roll call
(`/voice/transcribe` in the module inventory) is not part of it.

## Status

- All five endpoints implemented against the contract, plus `/docs`.
- Fast suite (fake engine) and a real dlib smoke test; contract tests compare the
  generated schema with `contract/openapi.yaml`.
- Streamlit demo for manual enrollment/recognition.
- **Not wired into the Flutter app yet.** This PR only publishes the service and
  its contract so the mobile side can build against it.

## Requirements

- Python 3.11 or 3.12
- [uv](https://docs.astral.sh/uv/)

`dlib` and `face_recognition` are heavy native dependencies. The first install
may take several minutes. The core API (routes, schemas, `/docs`, contract and
fast tests) installs without them.

## Setup

```bash
cd ai-service

# Full setup: API + tests + native face model (default groups: dev, face)
uv sync

# API and fast tests only, no dlib/face_recognition
uv sync --no-group face
```

## Run

```bash
uv run uvicorn app.main:app --host 127.0.0.1 --port 8000
```

- OpenAPI UI: <http://127.0.0.1:8000/docs>
- Health: <http://127.0.0.1:8000/health>
- Schema: <http://127.0.0.1:8000/openapi.json>

To let a phone on the same network reach it, bind all interfaces and open the
port in the firewall:

```bash
uv run uvicorn app.main:app --host 0.0.0.0 --port 8000
```

## Consuming it from Flutter

The contract is `multipart/form-data` in and camelCase JSON out, so
`package:http` or `dio` can call it directly.

| Endpoint | Form fields | Files |
|---|---|---|
| `POST /face/enroll` | `studentId`, `consentVersion` | `images` (1–5) |
| `POST /face/scan` | `sessionId`, `classId`, `studentIds` (JSON array) | `frames` (1–8) |
| `POST /face/scan-video` | `sessionId`, `classId`, `studentIds` (JSON array) | `video` (1 short video) |
| `GET /face/{studentId}` | — | — |
| `DELETE /face/{studentId}` | — | — |
| `GET /health` | — | — |

Rules that matter on the client side:

- `studentId` is the **Firebase uid**. Never send names, emails, or matricules.
- `studentIds` is a JSON-encoded array string, bounded by `AI_MAX_ROSTER`.
- Send **sampled JPEG frames** (up to 8) or one **short video** (≤ 30 s by
  default) to `/face/scan-video`, which samples up to 8 frames and deletes the
  temporary video file immediately after decoding.
- Call `/face/scan` with the session roster only, then let the teacher confirm.
  Persist attendance (with `methode: "face"`, `checkedByHuman: true`) in
  Firestore from the app.
- If `AI_API_KEY` is set, send it as the `X-API-Key` header.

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
uv run pytest -m slow              # real dlib/face_recognition smoke test
uv run pytest --cov=app            # with coverage
```

The fast suite never loads dlib. It uses a deterministic fake engine, so
matching, quality gates, aggregation, storage and HTTP shapes are testable in
isolation. The slow test needs a real face image; it defaults to the prototype
asset at `face_test/known_faces/the-dictator.png` and skips when that is absent.
Point it at any consented photo instead:

```bash
AI_TEST_FACE=/path/to/face.jpg uv run pytest -m slow
```

CI runs the fast suite without the native stack (`.github/workflows/ai-service.yml`).

## Configuration

Every value can be set through the environment (see `.env.example`).

| Variable | Default | Meaning |
|---|---|---|
| `AI_DB_PATH` | `data/templates.sqlite3` | SQLite file for embeddings |
| `AI_API_KEY` | unset | If set, required as `X-API-Key` on `/face/*` |
| `AI_CORS_ORIGINS` | `*` | Comma-separated allowed origins |
| `AI_DETECTOR_MODEL` | `hog` | `hog` (CPU) or `cnn` (needs CUDA) |
| `AI_MATCH_DISTANCE` | `0.60` | Max Euclidean distance for a hit |
| `AI_MIN_MARGIN` | `0.08` | Min gap to the runner-up student |
| `AI_MIN_HITS` | `2` | Distinct frames needed to accept |
| `AI_MIN_FACE_PX` | `80` | Skip faces smaller than this |
| `AI_TOP_K` | `3` | Candidates returned per detection |
| `AI_MAX_FRAMES` | `8` | Frames per scan |
| `AI_MAX_FRAME_BYTES` | `2097152` | Max bytes per frame |
| `AI_MAX_ENROLL_IMAGES` | `5` | Photos per enrollment |
| `AI_MAX_ENROLL_IMAGE_BYTES` | `5242880` | Max bytes per enrollment photo |
| `AI_MIN_ENROLL_ACCEPTED` | `2` | Usable photos required to enroll |
| `AI_MAX_ROSTER` | `200` | Students per scan |
| `AI_BLUR_MIN` | `60` | Min normalized sharpness (128×128 crop) |
| `AI_BRIGHTNESS_MIN` / `AI_BRIGHTNESS_MAX` | `0.15` / `0.95` | Enrollment brightness window |
| `AI_FRAME_BRIGHTNESS_MIN` / `AI_FRAME_BRIGHTNESS_MAX` | `0.08` / `0.98` | Scan frame brightness window |
| `AI_MIN_FRAME_SIDE` | `64` | Min frame side in pixels |
| `AI_MAX_VIDEO_BYTES` | `52428800` | Max bytes per uploaded video (50 MB) |
| `AI_MAX_VIDEO_DURATION_SEC` | `30` | Max video duration in seconds |
| `AI_FRAME_SAMPLE_MAX` | `8` | Frames sampled from a video |

## Layout

```
app/
  main.py            FastAPI routes and app factory
  config.py          settings from env
  schemas.py         camelCase wire models
  mappers.py         dataclass -> wire model
  errors.py          stable error envelope
  face/
    engine.py        dlib/face_recognition wrapper (swappable in tests)
    quality.py       decode, blur, brightness, frame checks
    pipeline.py      enrollment and per-frame detection
    matching.py      distance, top-k, proposal aggregation
    uploads.py       upload/roster validation
    video.py         video decode + frame sampling
    types.py         plain dataclasses
  store/sqlite_store.py  embeddings + audit events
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

- `X-API-Key` is a demo guard. Production must verify a Firebase ID token and a
  teacher role, and restrict CORS to the app origin.
- SQLite is single-node. A real deployment would use Postgres or a vector store.
- HOG detection is CPU-friendly but weak on small or angled faces; the CNN model
  is available behind `AI_DETECTOR_MODEL=cnn`.
- No liveness/anti-spoofing yet. Teacher confirmation is the current control.
- No deployment target yet: the demo runs on the presenter's laptop over LAN.

## Troubleshooting

- `ModuleNotFoundError: face_recognition` — install the native stack with
  `uv sync --group face`, or run `uv sync --no-group face` if you only need the
  routes, `/docs` and the fast tests.
- `pkg_resources` import error — `face_recognition_models` still needs
  `setuptools<81`; the `face` group pins it.
- Emulator gets `Connection refused` — use `10.0.2.2`, not `localhost`, and run
  uvicorn with `--host 0.0.0.0`.
