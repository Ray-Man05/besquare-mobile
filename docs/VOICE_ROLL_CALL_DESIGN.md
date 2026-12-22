# Voice Roll Call — Design Note

**Status:** Implemented — Option A (on-device speech-to-text)  
**Date:** 20 Dec 2026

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
| **A — On-device STT + local roster matching (chosen)** | `speech_to_text` (French locale) listens on the phone; transcript matched to the roster on-device; teacher confirms → `applyBatchPresences(methode: 'voice')`. | No server work, no audio upload (raw audio never leaves the phone), works offline after the language pack; accuracy varies by device, FR/Darija/names weak → fuzzy roster matching needed. | Chosen |
| **B — Server STT `POST /voice/transcribe`** | App records short clips → uploads to AI service → `faster-whisper small` transcribes → audio deleted immediately → transcript matched to roster. | Consistent server model, better FR/MSA; heavier dependency/model (CPU/GPU), audio transits network, more latency + endpoint/contract/tests. | Not implemented — option for later |
| **C — Hybrid** | On-device STT normally; server `/voice/transcribe` fallback when unavailable or low confidence. | Best availability/quality; two stacks to build and test. | Not implemented — option for later |
| **D — Cloud STT (Google / Azure)** | Send audio to a cloud speech-to-text API. | Cheap at this scale (~$0.016/min); external processor, privacy review, network dependency — benchmark only. | Not implemented — option for later |

Why A: matches `docs/research/voice_recognition_libs.md` MVP recommendation
(`speech_to_text` on device, French first), keeps raw audio on the device, and
needs no new server infrastructure.

## Planned flow (Option A)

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

## Notes for switching options later

- **B:** add `POST /voice/transcribe` to `ai-service` (faster-whisper small, FR), record/upload short clips from Flutter, delete audio after transcription, keep the same roster matching + teacher validation UI.
- **C:** keep A's sheet, add B's endpoint as fallback when `speech_to_text` is unavailable or low confidence.
- **D:** replace transcription with a cloud API; requires privacy/processor review first.
