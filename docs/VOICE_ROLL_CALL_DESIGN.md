# Voice Roll Call — Design Note

**Status:** Implemented — **Option B (local `faster-whisper` on the PC)**; Option A (`speech_to_text` on phone) was tested on TECNO on 21 Dec 2026, found **not effective enough** for student names, and removed from the app  
**Date:** 20 Dec 2026 (re-evaluated and switched to Option B on 21 Dec 2026)

> **Implementation (21 Dec 2026):**
> - **Server:** `POST /voice/transcribe` (multipart `audio` WAV PCM16 mono 16 kHz + `rosterNames` JSON array) in `ai-service/app/voice/transcriber.py` + `app/main.py`. `faster-whisper` runs on CPU int8 (default `small`, `AI_VOICE_MODEL`, `AI_VOICE_COMPUTE_TYPE`, `AI_VOICE_CPU_THREADS`, `AI_VOICE_LANGUAGE`, `AI_VOICE_MAX_BYTES`, `AI_VOICE_MAX_SECONDS`, `AI_VOICE_MAX_ROSTER`, `AI_VOICE_DOWNLOAD_ROOT`). WAV is decoded and its duration validated **before** the model runs; a Content-Length middleware rejects oversized bodies **before** Starlette multipart parsing, and the default 1 MB cap + 30 s limit keep the upload under Starlette's 1 MiB spool threshold so audio stays in memory (never written to disk). Silence RMS gate returns an empty transcript (avoids prompt hallucination); model loads lazily; prompt = roster names + `présent, présente, absent, absente, ana hna`. Limits: 1 MB / 30 s / 200 names. Errors: `INVALID_ROSTER`, `MISSING_AUDIO`, `AUDIO_TOO_LARGE`, `AUDIO_TOO_LONG`, `INVALID_AUDIO`, `VOICE_UNAVAILABLE` (503). No audio stored or logged.
> - **Flutter:** `record: ^7.2.0` streams PCM16 16 kHz mono **in memory** (`lib/voice/voice_recorder.dart`), wrapped into WAV header in Dart (`lib/voice/wav_encoder.dart`) — no temp audio file. `AiServiceClient.transcribeVoice(wavBytes, rosterNames)` posts multipart; `voice_roll_call_sheet.dart` has **Parler → Arrêter et analyser** (28 s client auto-stop, below the 30 s server limit), accumulates transcript across clips, maps API errors to French messages, keeps previous transcript/selections on failure, handles permission/empty/recorder-error races, disables Valider while recording/transcribing, runs improved `RollCallMatcher`, keeps checkboxes/ambiguous + “sans réponse” warnings, and validates via `applyBatchPresences(methode:'voice', modelVersion: faster-whisper-…)` with `checkedByHuman: true`. `speech_to_text` dependency and `speech_errors.dart` were removed.
> - **Tests:** backend 132 pass (voice transcriber/API/contract + existing); Flutter 124 pass (WAV header, client multipart + error codes, 7 recorder unit tests, 14 sheet widget tests incl. errors/503/permission/empty/later-failure preserving state/double-tap/Valider disabled/validation payload/ambiguous/auto-stop/dispose/start-pending/dispose). Server smoke: spoken clip → `{"transcript":"Salmane Elouzi, présent.","model":"faster-whisper-small",...}`; silent clip → `{"transcript":""}`.
> - **Device (TECNO):** XML/UI of the new sheet verified; tap **Parler** then **Arrêter et analyser** posted `POST /voice/transcribe 200 OK` from `192.168.11.115`; no `.wav`/audio files created on phone or server. Real spoken roll-call on device still to test by the user (same Wi-Fi; Paramètres → Serveur IA = current PC IP; note the host setting is in-memory and resets on cold start).

## Network / port / IP setup (required before voice works)

Voice Option B calls the local AI service on the PC over the LAN (same requirement as face):

1. Phone and PC on the **same Wi-Fi/LAN** (same subnet, e.g. `192.168.11.x`); no cloud.
2. Start from `ai-service/`: `uv sync` then `uv run uvicorn app.main:app --host 0.0.0.0 --port 8000`. Port: **8000** (do not use `127.0.0.1` — the phone cannot reach it).
3. Get the PC's current Wi-Fi IP with `hostname -I` (e.g. `192.168.11.172`). It changes with the network; old values like `192.168.110.249` fail.
4. Check the phone's Wi-Fi subnet (`adb shell ip -4 addr show wlan0`, e.g. `192.168.11.115`). ADB is only for control; the app calls `http://<PC-IP>:8000`.
5. In BeSquare: **Paramètres → Service IA → Serveur IA** enter the IP only (e.g. `192.168.11.172`); it displays `http://<IP>:8000`. This setting is in memory and **resets on a cold start** — re-enter it after restarting the app.
6. Open `http://<PC-IP>:8000/health` in the phone browser → `{"status":"ok",...}`; allow port 8000 on the PC firewall (`sudo ufw allow 8000/tcp`).
7. Server log should show `POST /voice/transcribe 200 OK` from the phone IP.
8. First voice request loads/downloads the `faster-whisper` model (`small` ≈ 460 MB; cache with `AI_VOICE_DOWNLOAD_ROOT` or use `AI_VOICE_MODEL=base`). Models: **faster-whisper** (MIT, CTranslate2 CPU int8, default `small`, configurable `base`) for voice; **YuNet + SFace** (OpenCV Zoo, phone-side 128-D embeddings) for face; SQLite stores only face templates (512-byte BLOB), never audio, video or images.

## Goal (README / cahier §3.2)

The teacher activates microphone mode and calls students by name (or the app speaks
the names). The student answers "présent"; speech-to-text converts the answer to
text, which is matched against the **session roster**. The teacher validates before
attendance is written (`methode: 'voice'`, `checkedByHuman: true`).

**Constraints:** no raw audio stored after transcription; teacher confirmation
mandatory; voice is opt-in/revocable (manual/QR remain available); matching is
restricted to the session roster.

## Approaches considered

| Option | How | Trade-offs | Status |
|---|---|---|---|
| **A — On-device STT + local roster matching** | `speech_to_text` (French locale) listens on the phone; transcript matched to the roster on-device; teacher confirms → `applyBatchPresences(methode: 'voice')`. | No server work, no audio upload (raw audio never leaves the phone), works offline after the language pack; accuracy varies by device, FR/Darija/names weak → fuzzy roster matching needed. | Initially implemented, tested on TECNO, **removed** (student names poorly recognized) |
| **B — Server STT `POST /voice/transcribe`** | App records short clips → uploads to AI service → `faster-whisper small` transcribes with roster prompt → audio deleted immediately → transcript matched to roster. | Consistent server model, better FR/MSA; heavier dependency/model (CPU/GPU), audio transits network, more latency + endpoint/contract/tests. | **Implemented (chosen)** |
| **C — Hybrid** | On-device STT normally; server `/voice/transcribe` fallback when unavailable or low confidence. | Best availability/quality; two stacks to build and test. | Not implemented — option for later |
| **D — Cloud STT (Google / Azure)** | Send audio to a cloud speech-to-text API. | Cheap at this scale (~$0.016/min); external processor, privacy review, network dependency — benchmark only. | Not implemented — not recommended |

Why A was initially chosen: matches `docs/research/voice_recognition_libs.md` MVP
recommendation (`speech_to_text` on device, French first), keeps raw audio on the
device, and needs no new server infrastructure. **Why B replaced it:** the phone
recognizer has no roster vocabulary and mangled student names; the local Whisper
prompt + fuzzy matcher fixed matching in the benchmark and the server/API was
added (see benchmark spike and implementation note above).

## Former flow (Option A — removed from the app)

1. Session details → **Appel Vocal (STT)** opens the roll-call sheet.
2. The teacher calls each student's full name; the student answers "présent".
3. `speech_to_text` (French locale; `RECORD_AUDIO` permission already present) turns speech into a live transcript. No audio file is saved or kept.
4. The transcript is matched to the **session roster** (normalized names, fuzzy/phonetic matching; ambiguous names flagged, never guessed).
5. The sheet pre-selects proposals (student + confidence); the teacher checks/corrects and validates.
6. Validation writes attendance via `applyBatchPresences(methode: 'voice')` with `checkedByHuman: true`. Only transcript/match metadata is stored, never raw audio.

**Proposed calls:** teacher reads names (like PR #10), optional device TTS later;
fuzzy + phonetic matching in Dart (unit-tested); reuse `biometricConsent` as the
opt-in gate unless a separate voice consent is required.

**Tests:** Dart unit tests for transcript normalization/matching (names, accents,
"présent/absent", ambiguous names), tests for the sheet/service; on-device
verification on the TECNO.

**Former security note (Option A):** no audio file was recorded or stored by the app. On Android
`speech_to_text` preferred on-device recognition, but if the offline French pack was
missing the phone's system recognizer (e.g. Google) could process audio online.
Option B instead uses only the local PC service (`/voice/transcribe`, same Wi-Fi;
audio in memory only, never stored, no cloud).

## Re-evaluation after TECNO test (21 Dec 2026)

**Observation:** Option A transcribes French speech, but the Android/Google recognizer
has no roster vocabulary/prompt: student proper names are split or phonetically
mangled (e.g. “Salmane Elouzi” → “Salmane El Ouzi”, “Walid Idrissi Labkhati” →
“Walid Idrissi Lab khati”), or replies are missed. The Dart matcher was improved
(compact fuzzy matching across split/joined tokens, fillers, typos; hint for
recognized names without “présent”), but recognition quality remains the bottleneck.
Also, when the offline pack is missing, the phone recognizer may process audio on
Google servers.

| Option | How | Pros | Cons | Recommendation |
|---|---|---|---|---|
| **A — On-device `speech_to_text`** (removed) | Phone recognizer + Dart matcher | No network, no server, simple, audio stays local | Poor on student names/FR-Darija, no custom vocabulary, inconsistent offline pack, may fall back to cloud recognizer | Keep only as offline fallback (Option C) or for simple “présent” detection |
| **B — Local server `faster-whisper`** (+ roster prompt) | Flutter records short clip(s) (16 kHz mono, 3–5 s per student, or one clip per roll call) → `POST /voice/transcribe` on PC (same Wi-Fi) → `faster-whisper` small/base int8 with `initial_prompt` containing the session roster names → transcript returned → improved Dart matcher → teacher validates. Audio deleted immediately after transcription, never stored | Much better French/name accuracy; roster prompt biases names; local/offline-capable PC; MIT license; CPU int8 works (~8 cores); no cloud | Audio transits LAN to PC (must be same network, like face); add endpoint + audio recording in Flutter + model download (~150–500 MB); Darija still limited; latency to measure on CPU | **Recommended** — best accuracy/privacy balance for this project |
| **C — Hybrid A + B** | Keep A by default; when transcript yields no/ambiguous match (or low confidence), retry via B endpoint | Best availability; offline when A works; fallback corrects names | Both stacks to build/maintain; fallback needs same network; more tests | Good if offline-first matters; more work |
| **D — Cloud STT** (Google/Azure) | Send audio to a cloud API | Best accuracy, works anywhere | Raw audio leaves to a third party → conflicts with CNDP/privacy positioning; per-minute cost; network dependency | Not recommended (benchmark only) |
| **E — Vosk French small (on-device)** | Offline small acoustic model on phone | Fully offline, ~41 MB | French WER ~24, no roster prompt/vocabulary, heavier Flutter integration | Dropped (worse than A/B for names) |

**Recommended design for Option B (pending user approval):**
- New `POST /voice/transcribe` (multipart or base64 audio + `rosterNames[]` / session id; returns transcript + optional segments). Keep it optional/guarded by same API key as face.
- Flutter: replace/augment the voice sheet with a recorder (e.g. record short clip per name/answer or one button “parler” clip), send via LAN to `http://<PC>:8000`, keep transcript + matching + teacher validation UI. No audio persisted on phone or server; delete temp file immediately after upload; only transcript/match metadata retained if desired.
- `faster-whisper` dependency (model `small` int8, optional `base` for weak CPUs) and `initial_prompt` built from session roster full names + French/Darija hint (“présent”, “absent”, “ana hna”).
- Reuse improved `RollCallMatcher` + new manual confirmation; validation still `checkedByHuman: true`.
- Fallback: if network/service fails, show clear message and offer manual check or Option A on-device.
- Alternative if same-network audio is unacceptable: stay on Option A + manual checkboxes (or C with opt-in server fallback).

## Benchmark spike — faster-whisper on this PC (21 Dec 2026)

Environment: 8 CPU cores, no GPU, 23 GB RAM; `faster-whisper` in temporary venv
(`/tmp/opencode/whisper-bench`), `device=cpu`, `compute_type=int8`, `cpu_threads=8`,
`language=fr`, `beam_size=5`. Test clips generated with `pico2wave` (French TTS):
a 16.7 s roll call of all 6 roster names + responses, and two 2.3–2.8 s single
answers. Prompt used: roster full names + « présent, présente, absent, absente, ana hna ».

| Model | Clip | No prompt | With roster prompt | Time |
|---|---|---|---|---|
| `small` int8 | roll call 16.7 s | “Selman Anlouzi … Muami Anisak … Vali Idrissilab Kati …” | **“Salmane Elouzi, Présent, Mohamed Aniss Hach, Présent, Walid Idrissi Labkhati, Absente, Rayane Jaouhari, Présent, Mafulti Luwi, Présent, Fatima Zahra Tazi, Présente.”** | 5.3–5.9 s |
| `small` int8 | “Salmane Elouzi, présent.” (2.3 s) | “Selman-Anlouzi, Présent.” | **“Salmane Elouzi, présent.”** | 2.8 s |
| `small` int8 | “Walid Idrissi Labkhati, présent.” (2.8 s) | “Valier Idrissilab Cati, présent.” | **“Validrissi Labkhati, présent.”** (matcher compact gère) | 3.0 s |
| `base` int8 | roll call 16.7 s | names mangled | **all 6 names correct + replies** | 1.9–2.2 s |
| `base` int8 | single 2.3–2.8 s | mangled | **exact names + présent** | ~1.0 s |

Observations:
- **Roster prompt is decisive**: without it Whisper mangles names exactly like the
  phone recognizer (split/joined, phonetic). With it, names come out correct on the
  synthetic test.
- Latency on this CPU: `small` ≈ 2.8–3 s per 2–3 s answer clip, ≈ 5–6 s for a 16.7 s
  roll call; `base` ≈ 1 s per short clip, ≈ 2 s for the roll call (faster, slightly
  less robust for real accents/noise).
- Synthetic TTS is clean; real classroom noise, accents and Darija will be harder
  (and `espeak` robotic voice was not a useful test) → teacher validation stays
  mandatory; `RollCallMatcher` compact fuzzy matching handles residual splits/typos.
- Recommendation: implement **Option B** with `faster-whisper small` int8 default
  (configurable via env to `base` if CPU speed matters), roster `initial_prompt`, short
  clips per answer or one clip per roll call, audio deleted immediately, no storage.

## Notes for switching options later

- **B:** add `POST /voice/transcribe` to `ai-service` (faster-whisper small, FR + roster `initial_prompt`), record/upload short clips from Flutter, delete audio after transcription, keep the same roster matching + teacher validation UI.
- **C:** keep A's sheet, add B's endpoint as fallback when `speech_to_text` is unavailable or low confidence.
- **D:** replace transcription with a cloud API; requires privacy/processor review first.
