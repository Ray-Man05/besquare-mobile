# 06 — Final Presentation

**Project:** Mobile MiniP — Système Intelligent de Gestion des Absences  
**Institution:** Université Cadi Ayyad — Faculté des Sciences et Techniques de Marrakech (FST Marrakech)  
**Academic Year:** 2026–2027  
**Status:** Pending  
**Target Milestone:** 28 December 2026 (Week 4 — per [docs/cahier_des_charges.md](../../docs/cahier_des_charges.md))  
**Team Contributors:** ELOUZI Salmane, HACH Mohamed Aniss, IDRISSI LABKHATI Walid, JAOUHARI Rayane, LUWI Mafuleti

---

## Scope

This report consolidates the final academic presentation materials, live demonstration script, final architecture summary, project outcomes, limitations, and future work for the defense of **Mobile MiniP**.

## Planned Demonstration Flow (*Parcours d'Or*)

Per Section 10 of [docs/cahier_des_charges.md](../../docs/cahier_des_charges.md), the live demonstration prioritizes the complete end-to-end core workflow:

1. **Teacher sign-in** and access to assigned classes.
2. **Attendance session creation** and student roster loading.
3. **Manual attendance recording** followed by **facial recognition scan** proposals.
4. **Teacher validation** of automated attendance proposals.
5. **Student sign-in**, consultation of recorded absence/notification, and **complaint submission** (*réclamation*).
6. **Teacher review** of the complaint and **correction of attendance**.

Deferred items (PDF export, email notifications, anomaly detection, QR code attendance, FCM push notifications, fully on-device 1:N face recognition, Apogée/Massar integration) are documented as future enhancements unless completed ahead of the defense.

## Implementation Readiness

- **In-memory prototype workflows:** Teacher sign-in, session creation, manual attendance recording, teacher validation, student complaint submission, and teacher complaint review are currently executable **only** through the in-memory `MockAppState` prototype ([mock_app_state.dart](../../mobile/app/lib/mock_data/mock_app_state.dart)).
- **Simulated AI interface:** The facial recognition interface in [session_details.dart](../../mobile/app/lib/screens/session_details.dart) is a local UI simulation and does not perform a real camera scan or call a FastAPI service.
- **Pending cloud & AI integration:** Firebase persistence (Authentication and Cloud Firestore) and live AI integrations are not yet available in the audited worktree.
- **Defense scope boundary:** The final defense demonstration must clearly distinguish the current in-memory prototype from the target architecture until end-to-end integrations are implemented and verified.

## Assets Directory

- `assets/diagrams/` — Reserved for final high-level architecture and workflow diagrams used in the presentation (currently empty).
- `assets/screenshots/` — Reserved for presentation-specific curated captures (or link directly to `../../screenshots/` to avoid duplication; currently empty).

## Pending Work

- Finalize presentation slides (consider adding a dedicated `assets/slides/` directory if slides are stored in the repository).
- Write the timed live demonstration script and fallback plan.
- Assemble final verified results from Reports 01–05 (including APK readiness and verified test metrics).
- Update contributor roles and individual presentation responsibilities.

---
*Parent index: [reports/README.md](../README.md)*
