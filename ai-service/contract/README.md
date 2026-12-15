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
| Frame limit | 8 frames, 8 MB each | enough evidence, bounded upload |
| Enrollment limit | 5 images, at least 2 usable | matches the cahier (multiple photos) |
| Embeddings | never returned, never in Firestore | privacy and the project rules |
| Attendance | never written by this service | teacher validation is mandatory |
| Distance | L2 between unit vectors | SFace embeddings are L2-normalized; hit threshold 1.05 |
| Score | cosine similarity, display helper only | `1 - d²/2` clamped to 0..1; decision uses distance + margin |
| Auth | Firebase ID token as `Authorization: Bearer`, when `AI_FIREBASE_PROJECT_ID` is set | roles and consent come from the caller's own `users/{uid}` document |
| Delete | idempotent | safe retries on consent withdrawal |

## Endpoint summary

| Method | Path | Purpose |
|---|---|---|
| GET | `/health` | readiness + model version |
| POST | `/face/enroll` | 1–5 photos → embeddings |
| POST | `/face/scan` | 1–8 frames + roster → detections + proposals |
| GET | `/face/{studentId}` | enrollment metadata |
| DELETE | `/face/{studentId}` | erase templates |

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
```

Replace `photo.jpg` / `frame.jpg` with any consented JPEG or PNG. For a quick
manual check in this repository, `../face_test/known_faces/the-dictator.png`
works when running from `ai-service/`.

If `AI_API_KEY` is set, add `-H "X-API-Key: ..."` to every request. If
`AI_FIREBASE_PROJECT_ID` is set, add `-H "Authorization: Bearer <ID token>"`.

## Authorization

| Endpoint | Allowed |
|---|---|
| `GET /health` | anyone |
| `POST /face/enroll` | caller uid equals `studentId` and `biometricConsent` is true |
| `POST /face/scan` | role `prof` or `admin` |
| `GET`, `DELETE /face/{studentId}` | caller uid equals `studentId`, or role `admin` |

Error codes: `UNAUTHORIZED` (401), `FORBIDDEN` (403), `CONSENT_REQUIRED` (403),
`AUTH_UNAVAILABLE` (503, token keys or Firestore unreachable).
