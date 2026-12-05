# Research: Notification Services

**Date:** 5 December 2026  
**Phase:** 1 — Research and preparation (Cahier des Charges §4.1, §7.1)  
**Task:** T-1.4 — Evaluate email and push notification services  
**Verification:** Vendor pricing and documentation consulted on 5 December 2026.

## Use cases

The Cahier des Charges complaint workflow (§2.4) needs notifications at four points:

1. Teacher marks a student absent → student is notified.
2. Student submits a complaint → teacher is notified for review.
3. Teacher accepts/rejects the complaint → student is notified of the decision.
4. Attendance is corrected → student sees the updated record.

Email is the minimum viable channel because it works for every student and leaves an auditable trace. Push is a convenience layer for students who install the mobile app. **The in-app notification table must be the source of truth**; email and push are delivery channels, not the record.

## Service comparison

| Service | Channel | Free tier (verified 5 Dec 2026) | Entry paid tier | Notes |
|---------|---------|--------------------------------|-----------------|-------|
| **Firebase Cloud Messaging (FCM)** | Push | **No cost** | N/A | Android/iOS/web; unlimited messages; deep Flutter integration [S1] |
| **OneSignal** | Push + email | **1,000 MAU**, unlimited mobile push; **10,000 emails/month**; 10,000 web push subscribers [S2] | Paid tiers above the free MAU/email limits | Good dashboard and SDK; free cap matters if the faculty exceeds 1,000 monthly active users |
| **Resend** | Email | **3,000 emails/month**, **100/day**, **3 domains** [S3] | Paid tiers for higher volume | Developer-friendly API; good for transactional mail |
| **Brevo** | Email | **300 emails/day** [S4] | Paid tiers | Generous daily free tier; also SMS/CRM |
| **Mailgun** | Email | **100 emails/day** [S5] | **Basic $15/month for 10,000 emails** | Mature transactional email; useful fallback |
| **Twilio SendGrid** | Email | **Free trial: 100 emails/day for 60 days** [S6] | **Essentials from $19.95/month** | **Correction:** SendGrid no longer has a permanent 100/day free tier; earlier drafts assumed one |
| **SMTP (Mailpit)** | Email (dev) | Free, self-hosted | N/A | Local inbox for development and tests; not a production sender [S7] |

### What changed in this verification pass

The previous draft said "SendGrid free 100/day". That is no longer accurate. Twilio SendGrid's pricing page states a **60-day free trial** at 100 emails/day, then paid plans starting at **$19.95/month** [S6]. A student project should not build its notification plan around a permanent SendGrid free tier.

## Recommendation

| Priority | Channel | Choice | Why |
|----------|---------|--------|-----|
| Primary | Email | **Resend** (3,000/month) or **Brevo** (300/day) | Enough for a faculty pilot; simple API; no permanent-free-tier trap |
| Development | Email | **Mailpit** over SMTP | Captures all mail locally; no accidental sends to students |
| Secondary | Push | **FCM** | Free and unlimited; Flutter support; only if the app needs real-time alerts |
| Alternative | Push/email | **OneSignal** | Easier dashboard, but the 1,000 MAU free cap is a real constraint |
| Fallback | Email | **Mailgun** | 100/day free, then $15/month for 10,000 |

### Why email first

- Every student has an institutional or personal email; not every student installs the app.
- Complaints and decisions need a durable, checkable trace.
- Email is easy to test and demo; no device tokens or app-store dependencies.
- Push adds Firebase configuration, token lifecycle, and a second delivery path that can fail silently.

## Integration with the complaints workflow

```
1. Teacher closes session / marks student absent
   → DB: Notification(student_id, type="absence", session_id, read=false)
   → Email: "Absence enregistrée — séance du <date>, <cours>. Consulter / justifier."
   → Optional push: same message

2. Student submits a complaint
   → DB: Notification(teacher_id, type="complaint", complaint_id)
   → Email to teacher: "Nouvelle réclamation de <student> pour la séance <date>."

3. Teacher reviews and decides
   → DB: Complaint.status = accepted | rejected
   → If accepted: Presence.status = corrected; audit row written
   → Email to student: decision + corrected status
   → DB: Notification(student_id, type="decision", read=false)

4. Student opens the app
   → GET /notifications?unread=true
   → mark as read
```

### Delivery rules

- **Idempotency:** one notification per `(event_type, entity_id, recipient_id)`; retries must not duplicate emails.
- **Queue:** send email/push asynchronously (background worker); never block the attendance request.
- **Retries:** exponential backoff; move permanent failures to a dead-letter queue.
- **Bounces/complaints:** process provider webhooks; suppress invalid addresses.
- **Authentication:** SPF, DKIM, DMARC on the sending domain; use a dedicated subdomain for the project.
- **Rate limits:** batch absence emails per session; do not send one email per student per second.
- **Quiet hours:** non-urgent reminders should respect reasonable hours; absence/complaint messages are transactional.

## Privacy and compliance

- Email addresses are personal data under Law 09-08; collect only what is needed and document the purpose [S8].
- **Never put biometric data, face images, voice transcripts, or match scores in an email or push payload.** The notification says an absence/complaint exists; the student authenticates in the app to see details.
- Transactional messages about the student's own attendance are part of the service; marketing or optional reminders need a separate opt-in.
- Provide an opt-out for non-essential email; keep transactional complaint/decision messages available in-app even if email is disabled.
- Retention: keep delivery logs for a short, defined period; do not retain message bodies longer than needed.
- If using a processor (Resend, Brevo, Mailgun, OneSignal, Google), document it in the privacy notice and check its data location/DPA.

## Sources

- [S1] Firebase pricing (Cloud Messaging no-cost) — https://firebase.google.com/pricing
- [S2] OneSignal pricing — https://onesignal.com/pricing
- [S3] Resend pricing — https://resend.com/pricing
- [S4] Brevo pricing — https://www.brevo.com/pricing/
- [S5] Mailgun pricing — https://www.mailgun.com/pricing/
- [S6] Twilio SendGrid Email API pricing (60-day trial, 100/day, Essentials $19.95/month) — https://www.twilio.com/en-us/products/email-api/pricing
- [S7] Mailpit — https://github.com/axllent/mailpit
- [S8] CNDP, Law 09-08 (French PDF) — https://www.cndp.ma/wp-content/uploads/2023/11/Loi-09-08-Fr.pdf

---

*Prepared for Phase 1, Task T-1.4. All URLs verified on 5 December 2026. Free tiers and prices change; recheck before deployment.*
