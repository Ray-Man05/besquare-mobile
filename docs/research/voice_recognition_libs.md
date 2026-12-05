# Research: Voice Recognition / Speech-to-Text Technologies

**Date:** 5 December 2026  
**Phase:** 1 — Research and preparation (Cahier des Charges §4.1, §7.1)  
**Task:** T-1.3 — Evaluate speech-to-text for French, Arabic, and Darija roll call  
**Verification:** Model cards, repositories, model catalogues, and pricing pages consulted on 5 December 2026.

## Use case and the real difficulty

Cahier des Charges §3.2 describes a voice roll call:

1. The teacher activates the microphone.
2. The system calls students by name (text-to-speech or pre-recorded audio).
3. The student answers "présent" (or "present", "ana hna", etc.).
4. Speech-to-text (STT) converts the answer to text.
5. The text is matched to the roster.
6. The teacher validates before presence is written.

The hard part is **not** detecting the word "présent". It is **name recognition and entity resolution** under classroom acoustics, code-switching (French/Darija/Amazigh), and Arabic/Latin transliteration. A generic STT transcript of "present" is easy; mapping a mumbled answer to the right student is the actual product problem.

## Technology comparison

| Technology | Type | License | Offline | Verified facts (5 Dec 2026) | Best role |
|------------|------|---------|---------|-----------------------------|-----------|
| **Whisper** (OpenAI) | Multilingual STT | MIT (code and weights) | Yes, if self-hosted | `turbo` = 809M parameters, ~6 GB VRAM, ~8× faster than `large` with minimal accuracy degradation; not trained for translation [S1][S2] | Server transcription when a GPU is available |
| **faster-whisper** | CTranslate2 reimplementation | MIT | Yes (CPU/GPU) | 27,241 stars; up to 4× faster than `openai/whisper` at the same accuracy; int8 quantization; `large-v2` needs 4,525 MB VRAM fp16, 2,926 MB int8; CPU int8 1,477 MB [S3] | **Recommended server baseline** for MVP |
| **Vosk** | Lightweight offline STT | Apache-2.0 | Yes | 15,310 stars; French small model 41 MB (WER 23.95 on Common Voice), full French 1.4 GB (WER 14.72); Arabic MGB-2 318 MB (WER 16.40 on MGB-2), Arabic LINTO 1.3 GB (WER 52.87 on Common Voice); no Darija-specific model [S4] | Offline fallback on mobile or low-resource server |
| **Google Speech-to-Text** | Cloud STT | Commercial | No | V2 standard **$0.016/min** for first 500k min/month; V1 has 60 free min/month, then $0.016/min with data logging or $0.024/min without [S5] | Cloud benchmark; per-minute cost |
| **Azure Speech** | Cloud STT | Commercial | No | Free F0 = **5 audio hours/month**; S1 real-time **$1.00/hour** (~$0.0167/min); batch $0.18/hour [S6] | Cloud benchmark; Azure ecosystem |

### What the WER numbers mean

- Vosk's French **small** model is 41 MB and has a WER of **23.95** on Common Voice; the full model is 1.4 GB and reaches **14.72**. That is a large accuracy gap for a small footprint.
- Vosk's Arabic MGB-2 model reports **16.40** WER on MGB-2, but MGB-2 is **Modern Standard Arabic broadcast/news** speech, not Moroccan Darija.
- The Arabic LINTO model reports **52.87** WER on Common Voice; that is not usable for automatic attendance.
- **There is no Darija-specific acoustic model in the Vosk catalogue.** Whisper handles MSA better than Darija, but code-switching and Moroccan names remain weak.

## Language support for FR / AR / Darija

| Language / variety | Whisper / faster-whisper | Vosk | Google / Azure | Practical verdict |
|--------------------|--------------------------|------|----------------|-------------------|
| **French** | Good | Small model usable, full model good | Good | Viable with teacher validation |
| **Modern Standard Arabic** | Good | MGB-2 model good on MSA | Good | Viable for MSA, not for Darija |
| **Moroccan Darija** | Limited; code-switching and names cause errors | No dedicated model | Limited | **Do not automate**; use confirmation |
| **Student names** (French/Arabic/Amazigh) | Weak without context | Weak | Weak | Roster-constrained matching is mandatory |

## Recommended pipeline

```
Microphone (Flutter)
  → voice activity detection (VAD), one segment per student
  → 16 kHz mono audio, 3–5 s per answer
  → faster-whisper (server, small/turbo) or Vosk (offline)
  → transcript + confidence
  → normalize (accents, case, Arabic/Latin variants)
  → RapidFuzz + phonetic keys against the class roster
  → top-3 candidates
  → teacher confirms/corrects
  → Presence(checked_by_human=true, method="voice", transcript_id)
```

### Matching layer

STT alone is not enough. The matching layer should:

- Normalize French accents, Arabic diacritics, and common Latin transliterations (e.g., "Yassine"/"Yassir", "El Amrani"/"Al Amrani").
- Use RapidFuzz ratio/token-sort plus a phonetic key (Soundex/Metaphone for Latin; custom Arabic letter normalization).
- Constrain candidates to the **session roster**, never the whole user table.
- Reject low-confidence matches and ask the teacher; never guess silently.
- Record the transcript, the chosen candidate, the score, and the model version for audit.

### Text-to-speech

The roll call also needs to **say** the names. Options are a Flutter TTS plugin (device voices), pre-recorded name audio uploaded by the student, or server-side TTS. Device TTS is the lowest-cost MVP option, but Arabic/French voice quality varies by phone. This is a UX detail to test early, not a reason to delay the backend.

## Cost model

| Approach | Marginal cost | Notes |
|----------|---------------|-------|
| Self-hosted faster-whisper | €0 per request | CPU/GPU and electricity; `small` int8 can run on CPU, slower |
| Google STT V2 | $0.016/min | A 90-second roll call ≈ **$0.024**; 400 sessions/month ≈ **$9.60** |
| Azure Speech S1 | $1.00/hour | A 90-second roll call ≈ **$0.025**; similar monthly total |
| Vosk offline | €0 per request | 41 MB French model; lower accuracy |

Cloud STT is cheap at this scale. The real costs are integration, latency, and privacy review, not the per-minute price.

## Recommendation

| Phase | Choice | Why |
|-------|--------|-----|
| MVP (Phase 3) | **faster-whisper `small`** on the server, French first | MIT, CPU-capable, good enough with teacher validation, simple Python integration |
| GPU available | `faster-whisper` with `turbo` or `large-v3` | Better accuracy; ~6 GB VRAM for turbo |
| Offline fallback | **Vosk French small (41 MB)** | Works without network; acceptable only as a fallback |
| Arabic | MSA only, with confirmation | No Darija model; do not promise automatic Darija attendance |
| Cloud | Google/Azure for a benchmark, not the default | Per-minute cost is low, but adds a processor and a data-transfer review |

**Do not** use raw STT output to mark attendance. The teacher must confirm, and the record must store `checked_by_human = true`, the transcript, the matching score, and the model version.

## Privacy considerations

- Voice recordings can reveal identity and are personal data under Law 09-08; if voice is used to identify a person, it can also be biometric data under GDPR Art. 9 [S7][S8].
- Store **transcripts and match metadata**, not raw audio, by default.
- Delete audio immediately after transcription; if a recording is kept for debugging, require explicit consent and a short retention period.
- Allow students to refuse voice capture and use manual/QR attendance instead.
- Do not include names or biometric data in notification emails.
- Log access to transcripts; define retention (e.g., end of semester) and deletion.

## Sources

- [S1] OpenAI Whisper repository — https://github.com/openai/whisper
- [S2] Whisper README, model sizes and turbo — https://github.com/openai/whisper#available-models-and-languages
- [S3] `SYSTRAN/faster-whisper` repository — https://github.com/SYSTRAN/faster-whisper
- [S4] Vosk models catalogue (French and Arabic sizes, WER) — https://alphacephei.com/vosk/models
- [S5] Google Cloud Speech-to-Text pricing — https://cloud.google.com/speech-to-text/pricing
- [S6] Azure Speech pricing — https://azure.microsoft.com/en-us/pricing/details/cognitive-services/speech-services/
- [S7] CNDP, Law 09-08 (French PDF) — https://www.cndp.ma/wp-content/uploads/2023/11/Loi-09-08-Fr.pdf
- [S8] GDPR Art. 9 — https://gdpr-info.eu/art-9-gdpr/

---

*Prepared for Phase 1, Task T-1.3. All URLs verified on 5 December 2026. WER figures are model-card values, not classroom measurements.*
