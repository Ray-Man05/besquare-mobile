# Smart Absence Management System

> **Démarrage rapide** : [Installation locale](#8-installation-locale-et-tests) ·
> [Firebase et IAM](#9-configuration-firebase-et-iam) ·
> [Carte de la documentation](#10-carte-de-la-documentation) ·
> [Règles de contribution](#11-règles-de-contribution)

## 1. Project Overview

A student attendance and absence management application with three user roles:

- **Admin:** Manages user accounts, roles, classes, and platform administration.
- **Teacher:** Manages classes, takes attendance, records absences, and handles student complaints.
- **Student:** Consults attendance history, receives absence notifications, and submits complaints (réclamations) when incorrectly marked absent.

**Main objective:** Build a traditional attendance management system enhanced with intelligent attendance automation.

## 2. Core Functionalities

### Admin
- Create, modify, and delete accounts.
- Manage students, teachers, and classes.
- Assign roles and permissions.

### Teacher
- View assigned classes and student lists.
- Create attendance sessions.
- Manually mark students as present, absent, or late.
- Modify attendance records.
- Review student complaints.
- Consult attendance history and statistics.
- 

### Student
- View personal attendance history.
- Receive notifications when marked absent.
- Submit absence complaints.
- Track complaint status and decisions.

### Complaints Workflow
1. Teacher marks a student absent.
2. Student receives a notification.
3. Student submits a complaint explaining the situation.
4. Teacher reviews and accepts or rejects it.
5. Attendance is corrected if the complaint is accepted.
6. How Attendance is marked :
	- create a "Session" using a form : includes beginning and duration of it *(otherwise : leave it open until the professor stops it manually, ; with a high hard limit)*
	- when a person's status is recorded, this records the timestamp -- this could help with students being late
	- check student profiles, and statistics

## 3. Smart Features & Automation : Propositions :

### a. Facial Recognition (Camera)
- Students register multiple facial photographs during account creation.
- Teacher activates the camera to scan the classroom.
- System detects faces and matches them against registered students.
- Identified students are proposed as present.
- Teacher reviews and validates the results.

### b. Voice Recognition (Microphone)
- Teacher activates microphone mode.
- System calls students by their full names.
- Speech-to-text recognizes their responses (e.g. "Present").
- Responses are matched against the student database.
- Attendance is updated after validation.

### Other Proposed Features
- **QR Code:** Students scan a session-specific QR code to register attendance.
- **Statistics:** Absence percentages, attendance trends, and student reports.
- **Anomaly Detection:** Identify frequent absences and repeated lateness.
- **PDF Reports:** Generate attendance reports automatically.


## 4. Research & Feasibility

Before implementation, investigate existing solutions and technologies.

- Existing attendance management systems.
- Facial detection and recognition libraries/APIs.
- Speech-to-text technologies.
- Available notification services.

Determine what already exists, what can be reused, and what is realistically implementable within the project timeline.

Also investigate privacy and consent requirements, particularly for biometric data.

## 5. Required Deliverables

- **Technical Specification (Dossier de spécification technique):** Requirements, workflows, architecture, and technologies.
- **Mockups (Maquettes):** Sketch the main application interfaces (Paint, Figma, etc.).
- **Database Schema:** Relational model, ERD/UML diagrams, entities, relationships, and cardinalities (1..N, N..N).
- **Functional Requirements:** Clearly distinguish essential features from optional enhancements.

## 6. Team Organization & Modules

Divide the project into independent modules and assign one responsible person to each.

| Module | Responsibilities |
|---|---|
| Authentication & Users | Accounts, roles, permissions |
| Academic Management | Students, teachers, classes |
| Attendance | Sessions, manual attendance, absence records |
| Complaints & Notifications | Réclamations and email notifications |
| Voice/Facial Recognition | Camera, Face Detection, Segmentation, Matching, Microphone, speech-to-text |
| Statistics & Reports | Analytics, PDF/Excel exports |
| Integration & Testing | Module integration and testing |


## 7. Development Priorities

**Phase 1 — Research**
- Explore existing solutions and technologies.
- Establish feasibility and project scope.
- Cahier des Charges *(Technical Spec)*
- Mockups
- DB Schema



**Phase 2 — Core Development**
- Authentication and account management.
- Classes and student management.
- Sessions
- Manual attendance.


**Phase 3 — Smart Features**

- Facial and/or recognition.
- Statistics and reporting.
- Student Complaints

**Phase 5 — Integration & Testing**
- Integrate modules.
- Test all workflows.
- Verify automated and manual attendance.

---

## 8. Installation locale et tests

### 8.1 Prérequis

| Outil | Version | Pour |
|---|---|---|
| Flutter / Dart | Flutter 3.50.2, Dart 3.14.2 (versions utilisées par l'équipe) | application mobile (`mobile/app`) |
| Node.js | 20 ou plus (les avertissements `EBADENGINE` de `firebase-tools` sont sans conséquence en Node 20) | tests des règles, seed, migration |
| JDK | 21 (l'émulateur Firestore le requiert ; `firebase-tools` 16 annonce Java 25) | émulateur Firestore |
| Android SDK / Xcode | Android Studio ; Xcode récent sur Mac pour iOS | exécution sur appareil |

### 8.2 Récupérer le code

```bash
git clone https://github.com/<fork-ou-upstream>/mobile-minip.git
cd mobile-minip
git switch fix/profile-access-classeid    # ou review/firebase-integration
```

### 8.3 Tests (aucun accès au cloud, aucune donnée réelle)

```bash
# Règles Firestore + migration (émulateur officiel téléchargé au premier lancement)
cd firebase && npm install && npm test          # 9 + 54 tests

# Application Flutter
cd ../mobile/app
flutter pub get
flutter analyze                                  # 17 infos « deprecated_member_use » attendues, 0 erreur
flutter test                                     # 65 tests
dart format --output=none lib test               # 3 fichiers hérités sont déjà non formatés
```

Résultats de référence et lacunes : [`docs/firebase-profile-access-report.md`](docs/firebase-profile-access-report.md)
et [`reports/04-firebase-integration/FIREBASE_REPORT.md`](reports/04-firebase-integration/FIREBASE_REPORT.md).

### 8.4 Lancer l'application

`mobile/app/lib/firebase_options.dart` pointe vers le projet **réel** `besquare-smart-attendance`.
**Pour développer, utiliser un projet Firebase de développement** :

```bash
dart pub global activate flutterfire_cli
cd mobile/app && flutterfire configure --project=<id-du-projet-de-dev>   # ne pas commiter ce fichier modifié
flutter run
```

Données de démonstration (projet de dev uniquement, `--reset` vide six collections) :

```bash
DEMO_PASSWORD='<mot-de-passe-de-demo>' node firebase/seed.mjs ~/cle-dev.json
```

Comptes créés : `admin@example.ma` (admin), `prof@example.ma` (enseignant, deux classes),
`benbrahim@example.ma` (enseignant, une classe), `salmane@example.ma` (étudiant).

---

## 9. Configuration Firebase et IAM

> Les noms de rôles IAM sont issus de la documentation Firebase / Google Cloud et sont **à confirmer dans la
> console** avant usage. Guide détaillé et commandes `gcloud` : [`docs/SETUP_ET_IAM.md`](docs/SETUP_ET_IAM.md).

### 9.1 Principes

- IAM = qui **administre** le projet Google / Firebase. Les rôles applicatifs (`admin`, `prof`, `etudiant`)
  sont dans `users/{uid}.role` et appliqués par `firebase/firestore.rules`.
- Les règles Firestore ne s'appliquent pas aux comptes de service : une clé JSON contourne la sécurité de l'app.
- Un projet de **développement** pour tout ce qui écrit ; le projet réel n'est modifié qu'après revue.

### 9.2 Checklist pour configurer vite (projet de dev)

| # | Action | Où |
|---|---|---|
| 1 | Créer le projet, définir un budget et des alertes | console Firebase / GCP |
| 2 | Activer les APIs Cloud Firestore et Identity Toolkit | APIs et services |
| 3 | Authentication : activer Email / Mot de passe | Firebase → Authentication |
| 4 | Créer la base Firestore `(default)` en mode production | Firebase → Firestore |
| 5 | Enregistrer l'app Android `com.fstmarrakech.smart_absence` (+ SHA-1 / SHA-256) | paramètres du projet |
| 6 | Enregistrer l'app iOS `com.fstmarrakech.smartAbsence` (identifiant différent de l'Android) | paramètres du projet |
| 7 | `flutterfire configure --project=<dev>` | `mobile/app` |
| 8 | Créer les comptes de service `besquare-seed` et `besquare-migrate` (rôles ci-dessous) | IAM |
| 9 | Déployer les règles sur le projet de dev : `cd firebase && npx firebase deploy --only firestore:rules --project <dev>` | CLI |
| 10 | Lancer le seed, se connecter avec les 4 comptes, dérouler les scénarios de `docs/SETUP_ET_IAM.md` §7 | app |
| 11 | Restreindre la clé API (apps Android / iOS, APIs Firebase uniquement) | GCP → Identifiants |

### 9.3 Rôles IAM minimaux

| Profil / compte | Rôles IAM |
|---|---|
| Développeur (émulateur seulement) | aucun |
| Lecteur de la console | `roles/firebase.viewer` |
| Mainteneur des règles | `roles/firebaserules.admin` + `roles/firebase.viewer` |
| Support données | `roles/datastore.user` (ou `roles/datastore.viewer`) |
| Support comptes Auth | `roles/firebaseauth.admin` |
| `besquare-seed` (compte de service) | `roles/datastore.user` + `roles/firebaseauth.admin` |
| `besquare-migrate` (compte de service) | `roles/datastore.user` |
| Propriétaire | `roles/owner` pour 1 à 2 personnes seulement |

Clés JSON : créées pour une opération, supprimées juste après, **jamais** dans Git, un chat ou un ticket.

### 9.4 Migration et déploiement sur le projet réel (non exécuté à ce jour)

Ordre impératif : app mise à jour → `node firebase/migrate-classe-id.mjs <cle>` (simulation) → correction des cas non
résolus → `--apply --confirm-project=<id>` → nouvelle simulation (0 écriture) → revue → déploiement des règles.
Sans `classeId`, un enseignant ne voit plus ses étudiants. Détails : `reports/04-firebase-integration/FIREBASE_REPORT.md` §8.

---

## 10. Carte de la documentation

| Besoin | Document |
|---|---|
| Comprendre l'état du projet (humain ou agent IA) | [`MOBILE_MINIP_AI_SUPERVISOR_HANDOVER.md`](MOBILE_MINIP_AI_SUPERVISOR_HANDOVER.md) |
| Ce qui a été testé et modifié sur la branche Firebase | [`reports/04-firebase-integration/FIREBASE_REPORT.md`](reports/04-firebase-integration/FIREBASE_REPORT.md) |
| Intégrer iOS | [`docs/IOS_INTEGRATION.md`](docs/IOS_INTEGRATION.md) |
| Produire le rapport d'avancement LaTeX et savoir quoi capturer | [`reports/PROGRESS_REPORT_LATEX_GUIDE.md`](reports/PROGRESS_REPORT_LATEX_GUIDE.md) |
| Démarrage détaillé et IAM | [`docs/SETUP_ET_IAM.md`](docs/SETUP_ET_IAM.md) |
| Politique d'accès aux profils | [`docs/firebase-profile-access-report.md`](docs/firebase-profile-access-report.md) |
| Architecture validée | [`docs/superpowers/specs/2026-12-05-flutter-firebase-design.md`](docs/superpowers/specs/2026-12-05-flutter-firebase-design.md) |
| Cahier des charges | [`docs/cahier_des_charges.md`](docs/cahier_des_charges.md) |

---

## 11. Règles de contribution

- Architecture approuvée : **Provider + `AppState` + `ChangeNotifier`**. Pas de couche Repository, pas de réécriture.
- Aucun secret dans Git (clés de compte de service, mots de passe, jetons). Aucune donnée personnelle réelle.
- Aucun commit, push, déploiement de règles ni migration sans accord explicite du responsable.
- Toute modification des règles Firestore s'accompagne de tests (`firebase/tests/`) exécutés sur l'émulateur.
- Distinguer dans les rapports : **vérifié** (exécuté, avec sortie), **historique** (d'après Git), **recommandation**.

