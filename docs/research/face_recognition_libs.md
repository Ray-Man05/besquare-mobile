# Research: Face Recognition Libraries & APIs

**Date:** 5 December 2026  
**Phase:** 1 — Research and preparation (Cahier des Charges §4.1, §7.1)  
**Task:** T-1.2 — Evaluate face detection and recognition for mobile attendance  
**Verification:** Library metadata from GitHub/PyPI, vendor pricing pages, and legal texts consulted on 5 December 2026.

## The distinction that drives the architecture

Face technology is two different problems:

| Problem | What it answers | Typical tools | Output |
|---------|-----------------|---------------|--------|
| **Detection / alignment** | Where is a face, what is its pose, is it sharp enough? | MediaPipe Face Landmarker, ML Kit Face Detection, OpenCV | Bounding box, landmarks, quality signals |
| **Recognition / identification** | **Who** is this face? | face_recognition, InsightFace, DeepFace, CompreFace, AWS Rekognition, Azure Face | Embedding vector, distance, identity candidate |

**Critical correction to earlier drafts:** MediaPipe Face Landmarker and ML Kit Face Detection **do not recognize identity**. MediaPipe outputs 3D landmarks, blendshape scores, and transformation matrices [S8]; ML Kit detects faces and landmarks but does not identify people [S9]. A mobile app therefore needs a separate embedding model (MobileFaceNet/ArcFace in TFLite/ONNX) or server-side recognition. Detection alone cannot produce a match.

## Library and API comparison

| Component | Role | License | Mobile | Verified facts (5 Dec 2026) | Recommended role |
|-----------|------|---------|--------|-----------------------------|------------------|
| **face_recognition** (dlib) | Recognition (128-d embeddings) | MIT | No (server) | 56,925 stars; last push 25 Jun 2026; PyPI 1.3.0 (Feb 2020); 99.38% on LFW; default tolerance 0.6 [S1][S2] | MVP server baseline; already used by `face_test/` |
| **InsightFace** | Recognition + detection | Code MIT; **pretrained models non-commercial research only** | Partial (ONNX) | 30,373 stars; README updated 3 Oct 2026 (v2.1); model zoo includes buffalo_l etc. [S4][S5] | High-accuracy production option **only with a commercial model licence** |
| **DeepFace** | Wrapper over VGG-Face, FaceNet, ArcFace, etc. | MIT (library) | No (server) | 23,771 stars; last push 1 Dec 2026; model weights have their own terms [S6] | Benchmarking and comparison, not a mobile runtime |
| **CompreFace** | Self-hosted face recognition service | Apache-2.0 (software) | Via REST | 8,448 stars; Docker deployment; FaceNet and InsightFace plugins; CPU/GPU [S7] | Good self-hosted service if a REST API and admin UI are wanted; verify bundled model weights |
| **MediaPipe Face Landmarker** | Detection, landmarks, blendshapes | Apache-2.0 | Yes (Android/iOS/web) | Detects face landmarks and facial expressions; **no identity output** [S8] | On-device detection, alignment, quality gate |
| **ML Kit Face Detection** | Detection, landmarks, contours | Free (Google) | Yes (Android/iOS) | Detects faces and landmarks; **does not recognize people** [S9] | On-device detection and framing guidance in Flutter |
| **OpenCV DNN** | Runtime for CNNs | Apache-2.0 | Yes | Generic inference; accuracy depends entirely on the model loaded | Runtime only; not a recognition solution by itself |
| **AWS Rekognition** | Cloud recognition | Commercial | Yes (SDK) | Image analysis **$0.0010/image** for first 1M/month, **$0.0008** next 4M; face vector storage **$0.00001/face/month**; 12-month free tier historically 1,000 images/month [S10] | Benchmark or fallback; recurring cost and data transfer |
| **Azure AI Face** | Cloud recognition | Commercial | Yes (SDK) | Detection available without registration; **identification and verification are Limited Access**, require registration/approval, and are only on S0/E0, not F0 [S11] | **Not suitable** for a student project's 1:N use case |

### Accuracy caveats

- **LFW 99.38% is not a classroom accuracy guarantee.** LFW is a benchmark of adult faces under controlled conditions. The `face_recognition` README itself warns that the model is trained on adults and "does not work very well on children", and that accuracy may vary between ethnic groups [S3]. University students are adults, but lighting, pose, glasses, headwear, compression, and skin-tone variation still matter.
- **Threshold 0.6 is a default, not a calibrated decision.** For a classroom 1:N search, a single threshold produces false accepts and false rejects. Calibrate on a consented local dataset and report FAR/FRR.
- **Age and enrolment drift:** a student's appearance changes across years. Re-enrolment and template versioning are required.

## Architecture options

### Option A — Server-side recognition (recommended for MVP)

```
Flutter camera
  → ML Kit/MediaPipe: detect, align, quality gate
  → compressed face crop (or on-device embedding)
  → HTTPS → FastAPI
      → face_recognition / CompreFace: 1:N search
      → top-k candidates + distance scores
  → teacher sees candidates and confirms
  → Presence(checked_by_human=true, score, model_version)
```

**Pros:** reuses the working `face_test` prototype; easy to update the model; central audit log; no large model on the phone.  
**Cons:** face crops leave the device (privacy), requires network, server CPU cost.  
**Mitigation:** send the smallest crop possible, TLS only, delete immediately after embedding, never write crops to disk.

### Option B — On-device recognition

Use ML Kit/MediaPipe for detection, then a TFLite/ONNX MobileFaceNet or ArcFace model for embeddings; compare against a local encrypted template store.

**Pros:** raw images never leave the phone; works offline; lower server cost.  
**Cons:** model size and licence, device performance, harder threshold calibration, template sync and revocation complexity. This is a Phase 3+ optimisation, not the MVP.

### Option C — Cloud API

AWS Rekognition is technically straightforward but adds per-image cost, data transfer, and a processor/sub-processor relationship. Azure Face identification is effectively closed to this project because of Limited Access [S11]. Use cloud only for a benchmark, not as the primary design.

## Legal and privacy constraints (Morocco)

Morocco's Law 09-08 governs personal data processing; the CNDP is the regulator [S13]. Biometric data are personal data, and the CNDP regulates biometric access control through **Délibération n° 478-2013** [S12]. The deliberation's conditions are strict:

1. The controller must justify that alternative access-control methods are not sufficiently reliable.
2. Only a **limited number of people** whose mission requires presence may be processed.
3. Raw biometric data must **not** be used; only a limited set of extracted features.
4. The controller must **not create a database** of biometric data; storage on a medium held by the person is the general rule, with rare exceptions authorised by the Commission.
5. The device must be used for **authentication, not identification**.
6. **Presence-time management of civil servants and employees is explicitly excluded** as a biometric purpose.

A classroom 1:N scan is **identification**, not authentication. It also creates a biometric database of students. The deliberation therefore does **not** authorise this design as-is. A student project should:

- Make face attendance **optional and off by default**; manual and QR remain first-class.
- Obtain **specific, informed, revocable consent** per student, with a written notice.
- Store **embeddings only**, encrypted, with `consent_version`, `model_version`, and an audit log.
- Never write attendance from a model output alone: the teacher confirms, and `checked_by_human = true`.
- Run a **DPIA** and seek CNDP guidance/authorisation before any pilot with real students.
- Define retention and deletion: template deleted on consent withdrawal or end of enrolment; no raw images retained.
- If the project is used with EU participants, GDPR Art. 9 treats biometric data used for unique identification as a special category, requiring an explicit exception such as explicit consent [S14].

**Bottom line:** the legally safest MVP is manual/QR attendance with an optional, consent-based face **assistive** feature that a teacher validates. A fully automatic 1:N biometric attendance system should not be presented as compliant without CNDP authorisation.

## Recommendation

| Phase | Choice | Why |
|-------|--------|-----|
| Phase 2 (MVP) | `face_recognition` server-side, teacher-validated, opt-in | Already working; MIT; simple API; no new mobile model |
| Phase 3 (pilot) | ML Kit/MediaPipe detection on-device + server recognition | Better framing and quality; smaller uploads; clear separation of detection and identity |
| Production option | CompreFace self-hosted, or InsightFace with a commercial licence | REST service/admin UI, or higher accuracy with a valid licence |
| Avoid | Azure Face identification; InsightFace models without a licence; any claim that MediaPipe/ML Kit recognize identity | Legal/technical blockers |

### Minimum evaluation before claiming accuracy

1. Recruit 20–30 consented volunteers reflecting the local student population.
2. Capture enrolment (3–5 images) and probe images in real classrooms (different lighting, angles, glasses, headwear).
3. Measure false accept rate (FAR) and false reject rate (FRR) at several thresholds; choose a threshold with a large margin.
4. Report top-1 and top-3 accuracy, plus failure cases; do not quote LFW as the system's accuracy.
5. Test consent withdrawal and template deletion end-to-end.

## Sources

- [S1] `ageitgey/face_recognition` repository — https://github.com/ageitgey/face_recognition
- [S2] `face-recognition` on PyPI (v1.3.0, 20 Feb 2020) — https://pypi.org/project/face-recognition/
- [S3] `face_recognition` README, Caveats section — https://github.com/ageitgey/face_recognition#caveats
- [S4] `deepinsight/insightface` repository — https://github.com/deepinsight/insightface
- [S5] InsightFace model zoo and licence notes — https://github.com/deepinsight/insightface/tree/master/model_zoo
- [S6] `serengil/deepface` repository — https://github.com/serengil/deepface
- [S7] `exadel-inc/CompreFace` repository — https://github.com/exadel-inc/CompreFace
- [S8] MediaPipe Face Landmarker documentation — https://ai.google.dev/edge/mediapipe/solutions/vision/face_landmarker
- [S9] ML Kit Face Detection documentation — https://developers.google.com/ml-kit/vision/face-detection
- [S10] AWS Rekognition pricing — https://aws.amazon.com/rekognition/pricing/
- [S11] Azure AI Face — Limited Access features (identification/verification require approval) — https://learn.microsoft.com/en-us/azure/foundry/responsible-ai/computer-vision/limited-access-identity
- [S12] CNDP, Délibération n° 478-2013 (PDF) — https://www.cndp.ma/wp-content/uploads/2023/01/deliberation-n-478-2013-01-11-2013.pdf
- [S13] CNDP, Law 09-08 (French PDF) — https://www.cndp.ma/wp-content/uploads/2023/11/Loi-09-08-Fr.pdf
- [S14] GDPR Art. 9 — https://gdpr-info.eu/art-9-gdpr/

---

*Prepared for Phase 1, Task T-1.2. All URLs verified on 5 December 2026. Licences and model terms must be rechecked before distribution.*
