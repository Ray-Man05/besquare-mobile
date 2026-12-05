# Feasibility Study

**Date:** 5 December 2026  
**Phase:** 1 — Research and preparation (Cahier des Charges §4.2, §7.1)  
**Task:** T-1.5 — Feasibility of the Smart Absence Management system  
**Inputs:** T-1.1 existing systems, T-1.2 face recognition, T-1.3 voice recognition, T-1.4 notifications, plus the refined Cahier des Charges v1.1.

## Executive verdict

**Conditional GO.**

The core product — authentication, classes, sessions, manual/QR pointage, complaints, notifications, and reports — is clearly feasible within a 9–10 week project. The intelligent features are feasible **as assistive, teacher-validated features**, not as autonomous biometric attendance.

The condition is legal and architectural: face-based 1:N identification in a classroom is a biometric identification system. Under Morocco's Law 09-08 and CNDP Délibération 478-2013, it requires a strong proportionality justification and prior CNDP authorisation, and the deliberation explicitly prefers **authentication over identification** and forbids a raw biometric database [S1][S2]. The project must therefore ship **manual/QR as the default**, make face and voice **optional and consent-based**, and never write attendance from a model output alone. Without CNDP authorisation, the biometric pilot should use synthetic/demo data, not real students.

## What changed after verification

| Earlier assumption | Verified finding | Impact |
|--------------------|------------------|--------|
| "MediaPipe performs face recognition on mobile" | MediaPipe Face Landmarker and ML Kit **detect** faces/landmarks; they do **not** identify people [S3][S4] | Mobile needs a separate embedding model or server-side recognition |
| "InsightFace is MIT, so it is free" | Code is MIT, but pretrained models are **non-commercial research only** [S5] | Do not ship InsightFace models without a commercial licence |
| "Azure Face is a paid API" | Identification/verification are **Limited Access**, require approval, and are not on F0 [S6] | Azure is not a viable 1:N option for this project |
| "SendGrid free 100/day forever" | SendGrid is a **60-day trial**, then Essentials from $19.95/month [S7] | Use Resend/Brevo or budget for email |
| "Whisper handles Arabic well" | Whisper handles MSA better than Darija; Vosk has **no Darija model** [S8] | French-first voice; Darija cannot be automatic |
| "Biometrics only need consent" | CNDP 478-2013 adds authorisation, proportionality, authentication-not-identification, and no-database rules [S2] | Legal review is a gate, not a footnote |

## Reusable assets

| Asset | Location | Reuse | Effort |
|-------|----------|-------|--------|
| Face enrollment/recognition prototype | `face_test/face_recognition_demo.py` | Server-side embedding + matching; refactor into a service | Low |
| Database schema | `backend/app/models.py` | Users, sessions, presence, complaints, videos, face templates | Low |
| Requirements | `docs/cahier_des_charges.md` | Scope baseline v1.1 | Low |
| Wireframes | `mobile/mockups/*.html` | Figures 5.1–5.5; convert to Flutter screens | Medium |
| Entity model | `class_diagram.md` | Field names and relationships | Low |
| Implementation plan | `docs/superpowers/plans/2026-12-05-smart-absence-implementation.*` | Phase/task breakdown | Low |

## Feature feasibility

### High feasibility

| Feature | Technology | Estimate | Confidence | Condition |
|---------|-----------|----------|------------|-----------|
| Authentication + 3 roles | FastAPI + JWT + password hashing | 1 week | High | — |
| Classes, rosters, student import | SQLAlchemy + PostgreSQL + CSV | 1 week | High | — |
| Session lifecycle (start + duration, open-until-stopped, max duration) | FastAPI + PostgreSQL | 1 week | High | Server-side expiry |
| Manual pointage + late calculation | FastAPI + PostgreSQL | 1 week | High | Timestamps from server |
| Complaints workflow | FastAPI + email | 1 week | High | Audit trail |
| Email notifications | Resend/Brevo + queue | 3–4 days | High | Domain verification |
| Statistics + CSV export | SQL + FastAPI | 3–4 days | High | — |
| Face enrollment (server) | `face_recognition` + OpenCV | 1 week | High technical | Consent + CNDP review |
| Face classroom scan, teacher validated | `face_recognition` 1:N + top-k | 1–2 weeks | High technical | Opt-in, human validation |
| Voice roll call, French, teacher validated | `faster-whisper small` + RapidFuzz | 1–2 weeks | High technical | Confirmation step |

### Medium feasibility

| Feature | Technology | Constraint | Confidence |
|---------|-----------|------------|------------|
| Flutter mobile app | Flutter + camera/audio plugins | Team mobile experience; 3 roles, 5 screens | Medium |
| On-device face detection | ML Kit/MediaPipe | Plugin setup, device variance | Medium |
| QR check-in | `qr_flutter` + scanner | Adds a second fallback; useful for consent refusals | Medium |
| Push notifications | FCM | Firebase setup, token lifecycle | Medium |
| PDF reports | ReportLab/WeasyPrint | Layout and Arabic fonts | Medium |
| Offline voice fallback | Vosk French small | 41 MB model, lower accuracy | Medium |
| Arabic UI/RTL | Flutter localization | Translation quality, RTL testing | Medium |

### Low feasibility / defer

| Feature | Reason |
|---------|--------|
| On-device 1:N face recognition | Model licence, size, calibration, template sync; server-side is simpler |
| Automatic Darija attendance | No dedicated model; code-switching and names are unreliable |
| Anomaly detection / predictive absenteeism | Needs historical data and ML evaluation; not core |
| Full Apogée/Massar API integration | No documented public API for this use case; export/import only |
| Cloud face identification (Azure) | Limited Access approval; not available to this project |
| Multi-tenant SaaS hardening | Out of scope for a faculty pilot |

## Recommended architecture

```
Flutter app (teacher/student/admin)
  │ HTTPS + JWT
  ▼
FastAPI
  ├── Auth / RBAC
  ├── Classes, sessions, presence, complaints
  ├── Face service (face_recognition / CompreFace)
  ├── Voice service (faster-whisper + RapidFuzz)
  ├── Notification service (Resend/Brevo + FCM optional)
  └── Report service (CSV/PDF)
  │
  ▼
PostgreSQL  +  Redis (queue/cache)  +  object storage (optional, no raw biometrics)
```

**Design rules**

- Server timestamps are authoritative for late/absent calculations.
- Presence rows store `method` (manual/qr/face/voice), `checked_by_human`, `score`, `model_version`, and `consent_version` where relevant.
- Raw face images and audio are never persisted by default; embeddings/transcripts only.
- Every correction writes an audit row (who, when, old value, new value, reason).
- Feature flags let the pilot disable face/voice without redeploying.

## Cost model (MVP)

| Item | Monthly cost | Notes |
|------|--------------|-------|
| Hosting (VPS or institutional VM) | €0–20 | Student credits or a small VPS; CPU-only is enough for manual/QR + `faster-whisper small` |
| PostgreSQL | €0 | Self-hosted or included |
| Domain + TLS | ~€1/month (€10–15/year) | Let's Encrypt for TLS |
| Email (Resend/Brevo) | €0 | 3,000/month or 300/day free tiers [S9] |
| Push (FCM) | €0 | Optional; unlimited [S10] |
| Face recognition | €0 marginal | Self-hosted; CPU inference |
| Voice recognition | €0 marginal | Self-hosted `faster-whisper small`; cloud alternative ≈ $0.024 per 90-second session [S11] |
| **Total** | **≈ €0–21/month** | Excluding developer time and any cloud benchmark |

For comparison, AWS Rekognition image analysis is $0.0010/image for the first 1M/month [S12]. A pilot with 30 students × 2 images/day × 20 days ≈ 1,200 images ≈ **$1.20/month**, but adds data transfer and a processor relationship. Self-hosting is cheaper and easier to justify for privacy.

## Legal and compliance plan

| Step | Action | Owner | When |
|------|--------|-------|------|
| 1 | Data mapping: what is collected, why, where stored, who accesses | Team | Phase 2 start |
| 2 | Consent notice + withdrawal flow for face/voice | Team + supervisor | Before biometric pilot |
| 3 | DPIA (privacy impact assessment) | Team + supervisor | Before biometric pilot |
| 4 | CNDP guidance/authorisation for biometric processing | Institution | Before real-student pilot |
| 5 | Processor list and DPAs (email, hosting, push) | Team | Before deployment |
| 6 | Retention/deletion policy and audit log | Team | Phase 2 |
| 7 | Security review (TLS, hashing, least privilege, backups) | Team | Phase 4 |

**Non-negotiable rules**

- Manual and QR attendance must work without any biometric consent.
- Face/voice are opt-in, specific, and revocable; refusal cannot affect the student's grade or access.
- No raw face images or audio stored by default; embeddings/transcripts only, encrypted.
- No attendance written from a model output alone; `checked_by_human = true` is mandatory.
- No biometric data in emails, push notifications, logs, or analytics.
- If CNDP authorisation is not obtained, the biometric demo uses synthetic or consented volunteer data only.

## Timeline fit

| Phase | Duration | Deliverables | Feasible |
|-------|----------|--------------|----------|
| Phase 1 — Research | 1–2 weeks | Research docs, Cahier v1.1, mockups, DB schema | **Done** |
| Phase 2 — Core | 3 weeks | Auth, roles, classes, sessions, manual pointage, complaints, email | Yes |
| Phase 3 — Intelligent | 3 weeks | Face enrollment/scan (assisted), voice roll call (French), reports, QR | Yes, with scope control |
| Phase 4 — Integration | 2 weeks | Flutter integration, end-to-end tests, security/privacy review, demo | Yes |
| **Total** | **9–10 weeks** | Working pilot + documentation | With buffer |

The critical path is the Flutter app and the complaint workflow, not the ML models. Face and voice should be integrated behind feature flags so a delay does not block the core demo.

## Risk register

| Risk | Likelihood | Impact | Mitigation |
|------|-----------|--------|------------|
| CNDP/legal challenge to 1:N face attendance | High | High | Opt-in, DPIA, CNDP authorisation, manual/QR default, synthetic demo fallback |
| Face accuracy in real classrooms | Medium | High | Local calibration, top-3 proposals, quality gate, teacher validation |
| Darija/name recognition errors | High | Medium | French-first, roster-constrained matching, confirmation, no auto-marking |
| Team lacks Flutter experience | Medium | High | Start with 5 screens, reuse mockups, pair programming, defer polish |
| Scope creep | High | Medium | MVP gate, explicit defer list, weekly demo |
| Classroom network instability | Medium | Medium | Offline queue for manual pointage; sync on reconnect |
| Data breach | Low | High | Encryption, least privilege, audit, no raw biometrics, backups |
| Vendor price/free-tier change | Low | Low | Resend/Brevo alternatives; self-hosted fallback |

## Go/No-Go conditions

Proceed with the full pilot only if:

1. Manual/QR attendance is complete and works without biometrics.
2. Face/voice are optional, consent-based, and teacher-validated.
3. No raw biometric data is stored; embeddings/transcripts are encrypted and retention-bound.
4. A DPIA is completed and CNDP guidance/authorisation is obtained before real-student biometric use.
5. Local accuracy testing is done; no LFW or vendor benchmark is presented as the system's accuracy.
6. The team can demo the complaint → notification → correction loop end-to-end.

If conditions 1–3 and 6 are met but 4 is not, the project ships as a **manual/QR attendance system with a synthetic biometric demo**. That is still a complete, defensible project.

## MVP scope

**Must have**

- Authentication (admin, professor, student)
- Class/roster management
- Session lifecycle with server-side timestamps
- Manual pointage (present/absent/late) + QR fallback
- Complaint workflow with email notifications
- Statistics + CSV export
- Consent/opt-out and audit log

**Should have**

- Face enrollment + assisted classroom scan
- Voice roll call (French) with confirmation
- PDF reports
- Push notifications (FCM)

**Defer**

- On-device 1:N recognition
- Automatic Darija attendance
- Anomaly detection
- Apogée/Massar API integration
- Multi-tenant SaaS features

## Next steps

- T-2.1: Authentication and RBAC.
- T-2.2: Class/roster management.
- T-2.3: Session lifecycle and manual pointage.
- T-2.4: Complaint workflow and email notifications.
- T-3.x: Face/voice assistive features behind feature flags.
- T-4.x: Integration, testing, privacy/security review.

## Sources

- [S1] CNDP, Law 09-08 (French PDF) — https://www.cndp.ma/wp-content/uploads/2023/11/Loi-09-08-Fr.pdf
- [S2] CNDP, Délibération n° 478-2013 (PDF) — https://www.cndp.ma/wp-content/uploads/2023/01/deliberation-n-478-2013-01-11-2013.pdf
- [S3] MediaPipe Face Landmarker — https://ai.google.dev/edge/mediapipe/solutions/vision/face_landmarker
- [S4] ML Kit Face Detection — https://developers.google.com/ml-kit/vision/face-detection
- [S5] InsightFace model zoo/licence — https://github.com/deepinsight/insightface/tree/master/model_zoo
- [S6] Azure AI Face — Limited Access features — https://learn.microsoft.com/en-us/azure/foundry/responsible-ai/computer-vision/limited-access-identity
- [S7] Twilio SendGrid pricing — https://www.twilio.com/en-us/products/email-api/pricing
- [S8] Vosk models — https://alphacephei.com/vosk/models
- [S9] Resend pricing — https://resend.com/pricing ; Brevo pricing — https://www.brevo.com/pricing/
- [S10] Firebase pricing (FCM) — https://firebase.google.com/pricing
- [S11] Google Speech-to-Text pricing — https://cloud.google.com/speech-to-text/pricing ; Azure Speech pricing — https://azure.microsoft.com/en-us/pricing/details/cognitive-services/speech-services/
- [S12] AWS Rekognition pricing — https://aws.amazon.com/rekognition/pricing/

---

*Prepared for Phase 1, Task T-1.5. All URLs verified on 5 December 2026. This is a technical and legal-risk assessment, not legal advice; CNDP authorisation must be confirmed by the institution.*
