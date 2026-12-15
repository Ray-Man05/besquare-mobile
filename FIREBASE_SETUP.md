# Créer son propre environnement Firebase pour BeSquare / Mobile MiniP

Guide pas à pas pour un collaborateur qui veut **tester l'application sur son propre projet Firebase**, du projet vide
jusqu'à l'application lancée avec des données de démonstration. Durée : 30 à 45 minutes.

> **Règle n°1.** Ne jamais tester sur le projet partagé de l'équipe (`besquare-smart-attendance`). Le dépôt y est configuré
> par défaut : chaque commande ci-dessous vise explicitement *votre* projet.

Vous aurez à la fin : un projet Firebase personnel (Authentication + Firestore), nos règles de sécurité déployées,
11 comptes de démonstration, et l'application Android connectée à ce projet.

## 0. Prérequis

| Outil | Version testée | Vérification |
|---|---|---|
| Flutter / Dart | 3.50.2 / 3.14.2 | `flutter --version` |
| Node.js | 20 ou plus | `node -v` |
| Android | téléphone en débogage USB ou émulateur | `adb devices` |
| Compte Google | propriétaire du projet que vous créez | — |
| Terminal | zsh ou bash | — |

Les messages `EBADENGINE` de `npm` sont des avertissements sans conséquence avec Node 20.

```bash
dart pub global activate flutterfire_cli
export PATH="$PATH:$HOME/.pub-cache/bin"        # à ajouter aussi à ~/.zshrc ou ~/.bashrc
cd firebase && npm install && cd ..              # installe aussi la CLI Firebase (npx firebase)
npx --prefix firebase firebase login
```

## 1. Créer le projet dans la console

1. `https://console.firebase.google.com` → **Ajouter un projet**. Désactivez Google Analytics (inutile ici).
2. Notez l'**ID du projet** (Paramètres du projet → Général). Il peut différer du nom affiché, par exemple avec des tirets
   multiples. Dans la suite : `<PROJECT_ID>`.
3. Contrôlez le sélecteur de projet en haut à gauche avant chaque action.

## 2. Activer Authentication

*Authentication* → **Commencer** → *Méthode de connexion* → **E-mail/Mot de passe** → activer → **Enregistrer**.
Le bouton *Commencer* est obligatoire : sans lui, le script de démonstration échoue avec `CONFIGURATION_NOT_FOUND`.

## 3. Créer la base Firestore

*Firestore Database* → **Créer une base de données** : édition **Standard**, ID **`(default)`**, région **`eur3`**
(Europe, **non modifiable ensuite**), mode **production** (jamais « test », qui ouvre la base à tous).
Attendre 1 à 2 minutes : l'écran « Données » doit s'afficher, vide.

## 4. Enregistrer l'application Android

*Paramètres du projet* → *Vos applications* → **Ajouter une application** → Android :
- nom du package : `com.fstmarrakech.smart_absence` (celui de `android/app/build.gradle.kts`) ;
- les empreintes SHA ne sont **pas** nécessaires pour la connexion e-mail / mot de passe ;
- ignorez le téléchargement de `google-services.json` : le projet configure Firebase par `lib/firebase_options.dart`.

L'étape 6 réutilise cette application ; la commande la crée aussi si elle n'existe pas.

## 5. Récupérer la clé de compte de service (pour le script de démonstration)

Cette clé donne un **accès administrateur** au projet. Elle ne sert qu'au script, jamais à l'application.

1. *Paramètres du projet* → *Comptes de service* → **Générer une nouvelle clé privée** (une seule fois).
2. Rangez-la hors du dépôt, protégez-la, **vérifiez son projet** :

```bash
mkdir -p ~/secrets && chmod 700 ~/secrets
ls -l ~/Downloads/*adminsdk*.json                       # un seul fichier attendu
mv ~/Downloads/<fichier>.json ~/secrets/besquare-dev-key.json
chmod 600 ~/secrets/besquare-dev-key.json
python3 -c "import json;print(json.load(open('$HOME/secrets/besquare-dev-key.json'))['project_id'])"
```

Le dernier résultat doit être **exactement** `<PROJECT_ID>`. Sinon, arrêtez-vous : une clé d'un autre projet écrirait ailleurs.
Chaque clic sur « Générer » crée une clé valide : supprimez les doublons dans Google Cloud → IAM → Comptes de service → Clés.

Règles : jamais dans Git, un chat ou un ticket ; supprimée en fin de test (§10).

## 6. Pointer l'application vers votre projet

Travaillez sur une **branche locale qui ne sera jamais poussée** : elle portera votre configuration personnelle.

```bash
git switch -c local/dev-firebase-test
printf '%s\n' mobile/app/android/app/google-services.json mobile/app/firebase.json >> .git/info/exclude
cd mobile/app
cp lib/firebase_options.dart ~/secrets/firebase_options.shared.dart       # sauvegarde de la config d'équipe
flutterfire configure --project=<PROJECT_ID> --platforms=android \
  --android-package-name=com.fstmarrakech.smart_absence --no-apply-gradle-plugins --yes
grep -n "projectId\|messagingSenderId" lib/firebase_options.dart
git status --short
```

Attendu : le bloc `android` contient votre `projectId`. Seul `lib/firebase_options.dart` est modifié (plus les fichiers
exclus ci-dessus). **Rien ne doit changer sous `android/`** : si c'est le cas, arrêtez-vous et demandez de l'aide.

Le bloc `ios` du fichier garde les identifiants de l'équipe : **ne lancez pas l'app sur iOS sur cette branche**.
Ne faites jamais `git add -A` ni `git add .` ici.

## 7. Déployer les règles de sécurité sur votre projet

```bash
cd firebase
npx firebase deploy --only firestore:rules --project <PROJECT_ID>
```

`--project` est **obligatoire** : le fichier `.firebaserc` cible le projet partagé par défaut.
Attendu : « rules file firestore.rules compiled successfully », « released rules », « Deploy complete! ».
Contrôle : console → Firestore → *Règles* → le texte contient `isAssignedStudent` et `validProfile`.

## 8. Créer les comptes et les données de démonstration

Depuis la racine du dépôt. Le mot de passe est saisi sans s'afficher ; choisissez-en un **jetable** (6 caractères minimum) :
11 comptes le partagent.

```bash
read -rs "DEMO_PASSWORD?Mot de passe de démo : "; echo; export DEMO_PASSWORD      # zsh
# bash : read -rsp 'Mot de passe de démo : ' DEMO_PASSWORD; echo; export DEMO_PASSWORD
node firebase/seed.mjs ~/secrets/besquare-dev-key.json
unset DEMO_PASSWORD
```

Pas de `--reset` sur une base neuve (il vide six collections). Le script est rejouable.
Attendu : `Projet <PROJECT_ID> : 11 comptes, 48 documents.` puis la liste des comptes.

| Rôle | E-mail | Classe |
|---|---|---|
| Administrateur | `admin@example.ma` | — |
| Enseignant | `prof@example.ma` | L3 Informatique **et** L3 Mathématiques |
| Enseignant | `benbrahim@example.ma` | L3 Mathématiques |
| Étudiants | `salmane@`, `aniss@`, `walid@`, `rayane@`, `mafuleti@example.ma` | L3 Informatique |
| Étudiants | `fatima@`, `youssef@`, `kenza@example.ma` | L3 Mathématiques |

Contrôle dans la console : Authentication → 11 comptes ; Firestore → 11 `users`, 2 `classes`, 5 `sessions`, 23 `attendance`,
3 `complaints`, 4 `notifications` ; `users/e1` contient `classeId: "cl1"` et `groupe: "L3 Informatique"`.

## 9. Lancer et vérifier l'application

```bash
cd mobile/app
flutter pub get
flutter devices
flutter run -d <ID-APPAREIL>          # premier lancement : plusieurs minutes de compilation
```

| Connexion | Résultat attendu |
|---|---|
| `prof@example.ma` | **8** étudiants |
| `benbrahim@example.ma` | **3** étudiants (L3 Mathématiques seulement) |
| `salmane@example.ma` | son profil et son historique, aucun autre profil |
| `admin@example.ma` | tous les profils ; peut transférer un étudiant de classe |

Test de la politique d'accès : connecté en administrateur, transférez `mafuleti` vers L3 Mathématiques.
`benbrahim` le voit apparaître sans recharger, `prof` en voit toujours 8.

## 10. Nettoyage

```bash
cp ~/secrets/firebase_options.shared.dart mobile/app/lib/firebase_options.dart      # config d'équipe rétablie
shred -u ~/secrets/besquare-dev-key.json                                            # clé locale détruite
git status --short && git diff --stat -- mobile/app/lib                             # le diff de lib doit être vide
```
Puis supprimez la clé dans Google Cloud → IAM → Comptes de service → *votre compte* → Clés : détruire le fichier ne
la révoque pas. Revenez à votre branche de travail avant tout commit.

## 11. Rôles IAM (si vous donnez accès à un collègue)

Les rôles applicatifs (`admin`, `prof`, `etudiant`) sont dans `users/{uid}.role`. **IAM** décide qui administre le projet.

| Besoin | Rôle IAM |
|---|---|
| Voir la console | `roles/firebase.viewer` |
| Déployer les règles | `roles/firebaserules.admin` + `roles/firebase.viewer` |
| Lire / écrire des documents | `roles/datastore.user` |
| Gérer les comptes Authentication | `roles/firebaseauth.admin` |
| Propriétaire | `roles/owner` (1 à 2 personnes) |

Ces noms viennent de la documentation Firebase / Google Cloud : à confirmer dans *IAM et administration → Rôles*.
Les règles Firestore ne s'appliquent pas à une clé de compte de service : seul IAM la protège.

## 12. Problèmes fréquents

| Symptôme | Cause et remède |
|---|---|
| `403 … Cloud Firestore API has not been used` | base non créée : étape 3 |
| `CONFIGURATION_NOT_FOUND` au seed | Authentication non initialisée : étape 2, bouton *Commencer* |
| `PERMISSION_DENIED` au seed | clé d'un autre projet : refaire le contrôle de l'étape 5 |
| `zsh: no such file or directory: <PROJECT_ID>` | un `<…>` a été recopié tel quel : le remplacer |
| `Project not found` | ID du projet mal copié (il diffère parfois du nom affiché) |
| `API key not valid` | `firebase_options.dart` ne correspond pas au projet : refaire l'étape 6 |
| Enseignant connecté sans étudiants | règles non déployées sur *ce* projet, ou seed non lancé |
| Écran de chargement permanent | lire les messages `Écoute Firestore … interrompue` dans `flutter run` |
| `unzip` / `mv` ne trouve pas la clé | le navigateur l'a rangée ailleurs : `find ~ -maxdepth 4 -iname '*adminsdk*'` |

## 13. Liste de contrôle

- [ ] Projet à moi, ID noté, aucun lien avec le projet partagé
- [ ] Authentication e-mail / mot de passe activée (*Commencer* cliqué)
- [ ] Firestore `(default)` créée en mode production
- [ ] Clé rangée dans `~/secrets`, droits `600`, `project_id` vérifié
- [ ] Branche `local/dev-firebase-test` créée, exclusions locales ajoutées
- [ ] `firebase_options.dart` pointe vers mon projet
- [ ] Règles déployées avec `--project <PROJECT_ID>`
- [ ] Seed : 11 comptes, 48 documents
- [ ] Application lancée : 8 / 3 / 1 profils visibles selon le compte
- [ ] Nettoyage fait : config d'équipe rétablie, clé détruite **et** révoquée

## 14. Statut de validation de ce guide

| Étapes | Statut |
|---|---|
| 1 à 7 | exécutées par l'auteur sur un projet de test, sorties conformes |
| 8 à 9 | à confirmer après exécution (seed et lancement) |
| iOS | non testé : ajouter `--platforms=android,ios --ios-bundle-id=com.fstmarrakech.smartAbsence` à l'étape 6 est une hypothèse |
