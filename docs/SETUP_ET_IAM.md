# BeSquare — mise en place, tests et IAM

Guide pour configurer l'environnement du projet **Mobile MiniP / BeSquare**.
Identifiants repris du code : projet Firebase `besquare-smart-attendance` (n° 766579304729),
application `com.fstmarrakech.smart_absence` (Android et iOS dans `lib/firebase_options.dart`).

> Statut : les commandes Flutter/Firebase/gcloud ci-dessous n'ont **pas** été exécutées par l'auteur
> du guide (pas d'accès au SDK ni au projet). Les noms de rôles IAM sont à confirmer dans la console
> (§5.5). Ne jamais coller une clé de compte de service dans un chat, un ticket ou Git.

---

## 1. Règles d'or

1. **Un projet Firebase de développement distinct** pour tout ce qui écrit (seed, migration, essais).
   `besquare-smart-attendance` est traité comme le projet réel : on n'y lance ni `seed.mjs --reset`
   (il vide six collections), ni migration, ni déploiement de règles sans revue.
2. Les rôles applicatifs (`admin`, `prof`, `etudiant`) vivent dans `users/{uid}.role`. Ce ne sont
   **pas** des rôles IAM : IAM décide qui peut administrer le projet Google/Firebase.
3. Les règles Firestore ne s'appliquent pas aux comptes de service : une clé de compte de service
   contourne toute la sécurité de l'app. Elle reste hors du dépôt (`*firebase-adminsdk*.json` est dans
   `.gitignore`), à durée de vie courte, supprimée après usage.

## 2. Outils

| Outil | Version | Pour |
|---|---|---|
| Flutter | une version dont le Dart satisfait `sdk: ^3.14.2` (`pubspec.yaml`) | app |
| Node.js | ≥ 20 | tests de règles, seed, migration |
| JDK | 21 recommandé (la CLI le signale si une version plus récente est exigée) | émulateur Firestore |
| Firebase CLI | installée par `npm install` dans `firebase/` (`npx firebase …`) | émulateur, déploiement |
| gcloud (optionnel) | récente | IAM en ligne de commande |

## 3. Récupérer le travail

```bash
git switch review/firebase-integration
git status                      # rien de non commité à écraser ?
git apply --check ../firebase-profile-access.patch && git apply ../firebase-profile-access.patch
git status                      # relire le diff avant tout commit
```

Si `--check` échoue, la branche a divergé de l'archive analysée : ne pas forcer, envoyer l'erreur.

## 4. Tests (aucun accès au cloud)

```bash
# 1) Règles Firestore sur l'émulateur — le contrôle le plus important, jamais exécuté jusqu'ici
cd firebase
npm install
npm test            # = tests de migration (9) puis tests des règles (54)

# 2) Flutter
cd ../mobile/app
flutter pub get
dart format --output=none lib test   # 3 fichiers déjà non formatés à l'origine : app_theme, classe_test, reclamation_test
flutter analyze
flutter test
```

À l'échec des règles, noter **le nom du test** : trois points sont à surveiller (compilation des règles,
requête de liste de l'enseignant, refus sans filtre `role`) — voir `firebase-profile-access-report.md` §5.
Ne rien déployer tant que `npm test` n'est pas vert.

## 5. IAM

### 5.1 Profils de personnes

| Profil | Besoin | Rôles IAM (à poser sur le projet) |
|---|---|---|
| Développeur | code, émulateur, tests | **aucun** (tout est local) |
| Lecteur | voir console, règles, utilisateurs | `roles/firebase.viewer` |
| Mainteneur règles | déployer `firestore.rules` | `roles/firebaserules.admin` (+ `roles/firebase.viewer`) |
| Support données | lire/écrire des documents à la main | `roles/datastore.user` (ou `roles/datastore.viewer` en lecture seule) |
| Support comptes | créer/désactiver des comptes Auth | `roles/firebaseauth.admin` |
| Propriétaire | facturation, IAM, suppression | `roles/owner` — 1 ou 2 personnes au plus |

Principe : ne donner que ce qu'une tâche exige, sur le **projet de dev** d'abord. Éviter
`roles/editor` / `roles/owner` pour un collaborateur.

### 5.2 Comptes de service (scripts)

| Compte | Sert à | Rôles |
|---|---|---|
| `besquare-seed` | `firebase/seed.mjs` (crée les comptes Auth **et** écrit Firestore) | `roles/datastore.user` + `roles/firebaseauth.admin` |
| `besquare-migrate` | `firebase/migrate-classe-id.mjs` (Firestore seulement) | `roles/datastore.user` |

Deux comptes distincts : la migration n'a pas besoin du droit sur Auth.

### 5.3 Commandes (projet de dev uniquement)

```bash
export PROJECT_ID=<id-du-projet-de-dev>
export COLLAB=prenom.nom@exemple.com

# Personne : mainteneur de règles
gcloud projects add-iam-policy-binding $PROJECT_ID \
  --member="user:$COLLAB" --role="roles/firebaserules.admin"
gcloud projects add-iam-policy-binding $PROJECT_ID \
  --member="user:$COLLAB" --role="roles/firebase.viewer"

# Comptes de service
gcloud iam service-accounts create besquare-seed    --project=$PROJECT_ID --display-name="BeSquare seed"
gcloud iam service-accounts create besquare-migrate --project=$PROJECT_ID --display-name="BeSquare migration"

SEED=besquare-seed@$PROJECT_ID.iam.gserviceaccount.com
MIGR=besquare-migrate@$PROJECT_ID.iam.gserviceaccount.com
for R in roles/datastore.user roles/firebaseauth.admin; do
  gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:$SEED" --role="$R"
done
gcloud projects add-iam-policy-binding $PROJECT_ID --member="serviceAccount:$MIGR" --role="roles/datastore.user"

# Clé pour un usage ponctuel (le script exige un fichier JSON) — à garder hors du dépôt
gcloud iam service-accounts keys create ~/besquare-seed-key.json --iam-account=$SEED
# … utiliser le script …
gcloud iam service-accounts keys list   --iam-account=$SEED   # repérer l'identifiant
gcloud iam service-accounts keys delete <KEY_ID> --iam-account=$SEED
rm ~/besquare-seed-key.json
```

Alternative sans fichier de clé : donner à la personne le droit d'emprunter l'identité du compte
(`roles/iam.serviceAccountTokenCreator` sur ce compte seulement) ; les scripts actuels lisent une clé
JSON, il faudrait donc les adapter.

### 5.4 À configurer côté Firebase / Google Cloud

- **APIs activées** : Cloud Firestore API, Identity Toolkit API (Authentication).
- **Authentication** : fournisseur *Email/Mot de passe* activé.
- **Firestore** : base `(default)` créée ; règles déployées depuis `firebase/firestore.rules` seulement
  après `npm test` vert et migration appliquée.
- **Clé API** (`apiKey` de `firebase_options.dart`) : publique par conception, mais à restreindre dans
  *Google Cloud → APIs et services → Identifiants* : applications Android (package
  `com.fstmarrakech.smart_absence` + empreinte SHA-1) et iOS (bundle id), et APIs Firebase uniquement.
- **Premier administrateur** : seuls les administrateurs créent des profils ; le premier est créé par
  `seed.mjs` (démo) ou à la main dans la console (compte Auth + document `users/{uid}` avec
  `role: 'admin'`, `classeId: null`, `groupe: null`, `biometricConsent: false`).
- **Budget / alertes de facturation** sur le projet.

### 5.5 À vérifier dans la console

Les noms de rôles ci-dessus viennent de la documentation Firebase/GCP et n'ont pas été testés ici.
Contrôle : *IAM et administration → Rôles*, chercher chaque nom ; s'il manque une permission au
déploiement des règles, le message de la CLI nomme la permission (ex. `firebaserules.*`) à ajouter.

## 6. Un projet de dev pour tester l'app complète

L'app lit `lib/firebase_options.dart` (projet réel). Pour la pointer vers un projet de dev :

1. Créer le projet (console Firebase), activer Auth Email/Mot de passe et Firestore.
2. `dart pub global activate flutterfire_cli` puis, dans `mobile/app` :
   `flutterfire configure --project=<id-dev>` → régénère `lib/firebase_options.dart`.
   **Ne pas commiter ce fichier modifié sur la branche partagée** (ou travailler sur une branche locale).
3. Déployer les règles sur le projet de dev : `cd firebase && npx firebase deploy --only firestore:rules --project <id-dev>`.
4. Seed : `DEMO_PASSWORD='mot2passe' node firebase/seed.mjs ~/cle-dev.json` (`--reset` seulement sur le projet de dev).
5. `flutter run`.

Comptes créés par le seed (mot de passe = `DEMO_PASSWORD`) :
`admin@example.ma` (admin), `prof@example.ma` (u1 : classes L3 Info **et** L3 Math),
`benbrahim@example.ma` (u2 : L3 Math seulement), `salmane@example.ma` (e1, étudiant L3 Info).

## 7. Scénarios à dérouler à la main (app + projet de dev)

| # | Action | Résultat attendu |
|---|---|---|
| 1 | Connexion `prof@example.ma` | les 8 étudiants visibles |
| 2 | Connexion `benbrahim@example.ma` | seulement les 3 étudiants de L3 Math |
| 3 | Connexion `salmane@example.ma` | son profil ; aucun autre étudiant ni enseignant |
| 4 | Admin : déplacer e1 de L3 Info vers L3 Math | `benbrahim` voit e1 sans recharger ; `prof` le voit toujours |
| 5 | Admin : retirer `prof` de L3 Math | ses étudiants L3 Math disparaissent sans écran de chargement |
| 6 | Admin : créer un étudiant avec une classe | profil créé, `classeId` + `groupe` renseignés (console Firestore) |
| 7 | Étudiant : activer/désactiver le consentement biométrique | accepté ; toute autre modification refusée |
| 8 | Enseignant sans classe affectée | liste vide, pas d'erreur |

Attendu aussi : le nom de l'enseignant n'apparaît plus dans la vue de séance de l'étudiant (limite connue).

## 8. Migration d'un projet qui a déjà des profils (pas pour le dev neuf)

```bash
node firebase/migrate-classe-id.mjs ~/besquare-migrate-key.json            # simulation, n'écrit rien
node firebase/migrate-classe-id.mjs ~/besquare-migrate-key.json --apply --confirm-project=<id>
node firebase/migrate-classe-id.mjs ~/besquare-migrate-key.json            # doit annoncer 0 écriture
```

Répétition sans clé sur l'émulateur : `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 node firebase/migrate-classe-id.mjs --project=demo-besquare`.
Ordre complet et retour arrière : `firebase-profile-access-report.md` §7.

## 9. Dépannage

| Symptôme | Piste |
|---|---|
| `npm test` : échec au démarrage de l'émulateur | JDK absent ou trop ancien ; port 8080 occupé |
| `EBADENGINE` à `npm install` | Node < 20 |
| Enseignant connecté sans aucun étudiant | profils sans `classeId` (migration non faite) ou règles non déployées sur le bon projet |
| `permission-denied` dans la console de débogage Flutter | requête de liste sans filtre `role` + `classeId`, ou enseignant absent de `profIds` |
| Création d'un utilisateur : « Cette classe n'existe plus » | liste des classes périmée ; rouvrir l'écran |
