# Mobile MiniP / BeSquare — Handover pour superviseur IA et agents

Instantané du **14 décembre 2026**. Destinataires : l'agent IA superviseur et l'agent de Walid, qui doivent
comprendre l'ensemble de la PR Firebase pour (1) intégrer iOS et (2) brancher la version finale de l'agent de
vision par ordinateur pour la présence.

Étiquettes : **[VÉRIFIÉ]** exécuté ou lu dans les fichiers, **[HISTORIQUE]** d'après Git ou un document,
**[RECO]** recommandation, **[INCONNU]** non établi.

---

## 0. Mode d'emploi pour un agent

1. Lire §1 à §6, puis `docs/firestore_schema.md` s'il existe (voir §5, il manquait).
2. Source de vérité, par ordre : **code Dart et `firebase/firestore.rules`** > `reports/04-firebase-integration/FIREBASE_REPORT.md`
   > `docs/cahier_des_charges.md` > `docs/superpowers/specs/2026-12-05-flutter-firebase-design.md`.
   Le design (§6.2) diverge du schéma implémenté (§6 ci-dessous) : suivre le code.
3. Contraintes impératives : voir §10. En résumé : Provider + `AppState`, pas de Repository, aucun secret dans Git,
   aucun commit / push / déploiement / migration sans accord humain, pas de modification de règles sans tests.
4. Avant d'affirmer qu'une chose fonctionne, l'exécuter. Rapporter ce qui n'a pas pu l'être.

## 1. Le projet

Application mobile de gestion des absences pour la FST Marrakech (rôles `admin`, `prof`, `etudiant`) :
séances, pointage manuel, réclamations, notifications, et assistance IA (reconnaissance faciale, voix) où
**aucune présence n'est écrite sans validation humaine**.
Équipe : ELOUZI Salmane, HACH Mohamed Aniss, IDRISSI LABKHATI Walid, JAOUHARI Rayane, LUWI Mafuleti.
Jalons de l'enseignant [HISTORIQUE] : 07/12 maquettes Flutter ; **14/12 Firebase + API + module IA** ; 21/12 finalisation et tests ;
28/12 démonstration.

## 2. Architecture

```
Flutter (Provider + AppState + ChangeNotifier)
  ├─ Firebase Auth (email / mot de passe)
  ├─ Cloud Firestore (users, classes, sessions, attendance, complaints, notifications)
  └─ HTTPS + clé d'API ──► service FastAPI IA            [À CONSTRUIRE — n'existe pas]
                            ├─ face_recognition (embeddings 128-D)
                            ├─ SQLite (embeddings seulement, aucune image brute)
                            └─ faster-whisper (voix serveur, optionnel)
```

Versions [VÉRIFIÉ, `pubspec.yaml`] : Flutter 3.50.2 / Dart 3.14.2 ; `provider ^6.1.5+1`, `firebase_core ^5.2.0`,
`firebase_auth ^7.1.0`, `cloud_firestore ^7.2.0` ; dev : `fake_cloud_firestore ^4.5.0`, `mocktail ^1.0.5`.
Aucune dépendance `http`, `camera`, `speech_to_text` ni `image_picker` : le client IA n'existe pas.

## 3. Carte du dépôt

| Chemin | Rôle |
|---|---|
| `mobile/app/lib/models/` | `User`, `Classe`, `Seance`, `Presence`, `Reclamation`, `AppNotification` (`fromMap` / `toMap`) |
| `mobile/app/lib/state/app_state.dart` | auth, écoutes Firestore par rôle, écritures (injection `FirebaseAuth` / `FirebaseFirestore`) |
| `mobile/app/lib/screens/` | 11 fichiers d'écrans et dialogues, ≈ 5 400 lignes |
| `mobile/app/test/` | tests des modèles et d'`AppState` (voir §5) |
| `firebase/` | `firestore.rules`, `seed.mjs`, `migrate-classe-id.mjs`, `tests/`, `package.json` |
| `backend/app/models.py` | schéma SQLAlchemy **de référence uniquement** (non relié à l'app) |
| `face_test/face_recognition_demo.py` | prototype autonome webcam (OpenCV + `face_recognition`) |
| `reports/` | rapports académiques 01 à 06 (04 et 05 contiennent des passages périmés, §5) |
| `docs/` | cahier des charges, spec Firebase, rapports techniques, guides |

## 4. Lignée Git [HISTORIQUE, d'après les sorties reçues]

| Référence | Commit | Contenu |
|---|---|---|
| `origin/main` (fork Elouzi-art) | `8ced943` | fusion de la PR #4 (structure des rapports) |
| `upstream/integration/firebase-foundation` | `f0634cf` | fondation Firebase (Elouzi-art) |
| `upstream/firebase-integration` (Walid) | `bb1b9c8` | 8 commits du 12–13/12 : `f271e57` paquets et config, `5a68668` modèles Firestore, `f20b2e9` AppState, `1373377` bascule mock → Firebase, `75baf87` retrait des `copyWith` du mock, `6870ee7` règles, `ab40df9` seed, `bb1b9c8` doc |
| `origin/review/firebase-integration` | `84a7c75` | + « Prepare Firebase integration and AppState tests » (injection, tests) — **auteur [INCONNU]** |
| `fix/profile-access-classeid` | `281314d` | + 3 commits : `0c76dd9` règles / seed / migration / tests, `c0c6b9a` AppState, `281314d` docs |

`upstream/firebase-integration` est ancêtre de `review/firebase-integration` : une PR vers la branche de Walid
embarque aussi `84a7c75`, qu'il n'a pas sur sa branche.
`upstream/main` : empreinte non relevée. **L'audit comparatif `docs/FIREBASE_UPSTREAM_REVIEW.md` n'est pas encore écrit** ;
les exports `audit-meta.txt` / `audit-diff.patch` ont été produits en local mais ne sont pas encore analysés.

## 5. État par composant

| Composant | État | Preuve / remarque |
|---|---|---|
| Authentification Firebase (connexion, session, création de compte via app secondaire) | en place | `app_state.dart` ; tests `app_state_auth_test.dart` |
| Modèles Firestore | en place | tests `test/models/` |
| Écoutes par rôle (admin : tout ; étudiant : son profil ; enseignant : son profil + une requête par classe) | en place | `app_state_profile_access_test.dart` (29 tests) |
| Règles Firestore, politique d'accès aux profils | en place, testée sur émulateur | 54/54 [VÉRIFIÉ, 14/12] |
| Migration `groupe` → `classeId` | script prêt, **jamais exécuté** | 9/9 tests du planificateur |
| Seed de démonstration | en place, produit `classeId` | non rejoué sur un projet de dev |
| Écrans | portés sur Firebase, non modifiés par la politique d'accès | `flutter analyze` : 17 infos de dépréciation, 0 erreur |
| **Tests d'écrans** | **absents** | l'upstream décrit 5 fichiers (≈ 40 tests : `all_screens_test`, `widget_test`, `mock_app_state_test`, `student_navigation_test`, `detail_pages_test`) ; ils n'existent pas sur la branche de Walid [VÉRIFIÉ : `test/` ne contient que modèles + `app_state_auth_test`] |
| Face / voix / QR dans `session_details.dart` | **simulation d'interface** | scores simulés (`simulatedScores`), puis `applyBatchPresences(methode: 'face'…)` |
| Service FastAPI IA | **inexistant** | seulement `backend/app/models.py` (référence) et le prototype `face_test/` |
| iOS | projet présent, non construit ni testé | `docs/IOS_INTEGRATION.md` |
| Projet Firebase de développement + scénarios manuels | à faire | `docs/SETUP_ET_IAM.md` §6–7 |
| Android release | **risque** : permission `INTERNET` absente du manifeste `main` | [VÉRIFIÉ] présente seulement dans `debug` et `profile` |
| `docs/firestore_schema.md` | **manquant**, cité par le cahier des charges | [VÉRIFIÉ] |
| `reports/04` et `reports/05` | périmés : annoncent le `MockAppState` et « Firebase pending » | [VÉRIFIÉ] |
| Notifications push, e-mail, PDF, statistiques, QR réel | non commencés | hors golden path |

## 6. Modèle de données implémenté (suivre ceci, pas le design §6.2)

| Collection | Champs |
|---|---|
| `users/{uid}` | `nom, prenom, email, role, groupe, classeId, matricule, biometricConsent` |
| `classes/{id}` | `nom, code, profIds[], studentIds[], createdAt` (`studentIds` = miroir dénormalisé tenu par l'admin) |
| `sessions/{id}` | `titre, classeId, profId, debut, fin, dureeMinutes, maxDureeMinutes, statut ('ouverte'\|'fermee'), salle, ouverteJusquaArret` |
| `attendance/{seanceId}_{etudiantId}` | `etudiantId, seanceId, statut ('present'\|'absent'\|'retard'\|'excuse'), methode ('manuel'\|'qr'\|'face'\|'voice'), timestamp, checkedByHuman, score, modelVersion` |
| `complaints/{id}` | `etudiantId, seanceId, text, raison, statut ('pending'\|'accepted'\|'rejected'), dateReclamation, reviewedBy, reviewedAt, reviewReason` |
| `notifications/{id}` | `userId, type, title, body, entityId, read, createdAt` |

Écarts avec le design : noms en français (`classeId`, `debut`, `statut`…), pas de `consentVersion` / `consentDate`
(seulement le booléen `biometricConsent`), pas de `note`, `checkedBy` ni `attendanceId`.

## 7. Sécurité (résumé)

- Profils (`users`) : admin = tout ; étudiant = le sien, par identifiant ; enseignant = le sien + les étudiants dont
  `classeId` désigne une classe où il est dans `profIds`. Écriture : admin (profil complet validé), chacun son `biometricConsent`.
- **Contrat de requête de l'enseignant** : une requête par classe, `where('role','==','etudiant').where('classeId','==',id)`.
  Pas de `in`, pas de requête sans filtre `role` : les règles ne pourraient pas les démontrer.
- `validProfile` impose une **liste blanche de champs** : ajouter un champ à `users` (ex. `consentVersion`) exige de
  modifier `firebase/firestore.rules` et ses tests, sinon l'écriture admin est refusée.
- Hors périmètre, inchangé : tout enseignant lit `attendance` et `complaints` de **tous** les étudiants ; tout membre lit
  `sessions` et `classes`. L'étudiant ne lit plus le profil de l'enseignant (nom absent de sa vue de séance).
- Les règles ne protègent pas contre les comptes de service : IAM (voir `docs/SETUP_ET_IAM.md` §5).

## 8. Fonctionnement d'`AppState` à connaître

- Constructeur : `AppState({FirebaseAuth? auth, FirebaseFirestore? firestore})` (injection pour les tests).
- `ready` : faux jusqu'aux premières données, puis **ne repasse jamais à faux** (sinon spinner plein écran), sauf
  réouverture après un changement de rôle de l'utilisateur connecté.
- Enseignant : une écoute par classe affectée, réconciliée à chaque snapshot de `classes` ; un `permission-denied`
  ferme l'écoute de cette classe et purge ses étudiants.
- Écritures de profil : le groupe saisi (nom) désigne la classe ; `classeId` et `groupe` sont écrits ensemble ; un
  nom inconnu lève `ArgumentError` (avant toute création de compte Auth).
- Présences : `setPresence(...)` et `applyBatchPresences({seanceId, validatedStudentScores, methode, modelVersion})`.

## 9. Intégrations à réaliser

### 9.1 iOS — voir `docs/IOS_INTEGRATION.md`
Bundle iOS `com.fstmarrakech.smartAbsence` (≠ Android `com.fstmarrakech.smart_absence`), cible iOS 15.0, pas de
`GoogleService-Info.plist` (configuration par `firebase_options.dart`), aucune permission caméra / micro, ATS bloque le
HTTP clair vers un service IA sur le réseau local.

### 9.2 Agent de vision par ordinateur (présence)

Contrat visé [HISTORIQUE, design §6.3] : `GET /health` ; `POST /face/enroll` (`student_id`, `consent_version`, 3 à 5 images) ;
`POST /face/scan` (une image, `student_ids[]` → top-3 candidats par visage avec distance / confiance).

Points d'insertion [VÉRIFIÉ] :
- Remplacer les scores simulés de la feuille de scan (`session_details.dart`, autour de `simulatedScores`) par la réponse de `/face/scan`.
- Écrire la présence **uniquement après validation par l'enseignant** : `applyBatchPresences(methode: 'face', modelVersion: <version renvoyée>)`
  → `checkedByHuman: true` et `score` renseigné.
- `student_ids[]` = `state.studentsInClass(seance.classeId)` : le cache de l'enseignant ne contient que ses étudiants.
- Inscription faciale côté étudiant : conditionnée à `User.biometricConsent == true` ; envoyer `consent_version`
  (champ à créer, voir §7 pour l'impact sur les règles).

Contraintes [HISTORIQUE, design et cahier des charges] : embeddings seulement, aucune image brute conservée, aucune donnée
biométrique ni score dans les notifications, clé d'API du service hors du dépôt (`--dart-define=AI_BASE_URL=…`, clé idem),
Loi 09-08 et CNDP 478-2013 : conformité juridique **non vérifiée**.
À prévoir : `INTERNET` (Android release), `CAMERA`, `NSCameraUsageDescription` (iOS), HTTPS ou exception ATS.
Un client HTTP léger injecté dans `AppState` est une **décision à valider** (pas de Repository).

## 10. Règles pour les agents

1. Provider + `AppState` + `ChangeNotifier` : ne pas introduire de Repository ni réécrire l'architecture.
2. Ne rien commiter, pousser, fusionner, déployer ni migrer sans autorisation explicite.
3. Aucun secret ni donnée personnelle dans Git, les logs ou les captures.
4. Toute modification de `firestore.rules` : tests dans `firebase/tests/`, exécution sur l'émulateur, résultat consigné.
5. Ne jamais écrire une présence à partir d'une sortie de modèle seule.
6. Préserver les fichiers existants ; les corrections sont minimales et ciblées.

## 11. Backlog priorisé

| Prio | Tâche | Détail |
|---|---|---|
| P0 | Écrire l'audit `docs/FIREBASE_UPSTREAM_REVIEW.md` | à partir de `upstream/main...review/firebase-integration` |
| P0 | Ajouter `INTERNET` au manifeste Android `main` | sans cela l'APK de release n'accède pas à Firebase [RECO] |
| P0 | Projet Firebase de dev + 8 scénarios manuels | `docs/SETUP_ET_IAM.md` |
| P1 | Rétablir des tests d'écrans sur `AppState` + `fake_cloud_firestore` | l'upstream en avait ≈ 40 |
| P1 | Service FastAPI + client dans l'app + validation humaine | §9.2 |
| P1 | Construire et tester iOS | `docs/IOS_INTEGRATION.md` |
| P1 | Écrire `docs/firestore_schema.md`, mettre à jour `reports/04` et `05` | |
| P2 | Restreindre `attendance` / `complaints` aux classes de l'enseignant | nécessite un lien séance → classe dans la règle |
| P2 | Nom de l'enseignant visible côté étudiant | dénormaliser dans `sessions` |
| P2 | Fiabiliser `Classe.studentIds` | dérive possible |

## 12. Commandes de vérification

```bash
cd firebase && npm install && npm test                         # 9 + 54
cd mobile/app && flutter pub get && flutter test && flutter analyze   # 65 ; 0 erreur
git log --oneline --decorate --graph -12 --all
```

## 13. Non vérifié à ce jour

Application réelle contre un projet Firebase ; coupure d'une écoute en cours sur l'émulateur ; migration et déploiement
des règles ; iOS ; `flutter build apk --release` ; service IA ; conformité Loi 09-08 / CNDP ; index composites en production
(les requêtes sont en égalité seule : attendu sans index composite, à confirmer).
