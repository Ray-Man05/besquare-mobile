# Accès aux profils Firestore — rapport de validation

Branche visée : `review/firebase-integration`. Rapport rédigé à partir de l'archive
`mobile-minip-review-firebase-integration.zip` (voir « Limites de la revue »).

## 1. Politique implémentée

| Acteur | Lecture de `users` | Écriture de `users` |
|---|---|---|
| Administration | tous les profils (liste et lecture directe) | création, suppression, mise à jour complète **validée** |
| Enseignant | son profil ; les étudiants dont `classeId` désigne une classe où il figure dans `classes/{id}.profIds` | uniquement son `biometricConsent` |
| Étudiant | son propre profil, par identifiant (jamais en liste) | uniquement son `biometricConsent` |
| Compte sans profil | son propre document (pour apprendre qu'il n'existe pas) | rien |

- `users.classeId` (référence de classe) est la base de l'accès. `users.groupe` reste le nom affiché ;
  les règles exigent `groupe == classes/{classeId}.nom`, donc les deux ne peuvent plus diverger.
- Un enseignant sans classe, ou une classe sans étudiant, donne un résultat vide, pas une erreur.
- Aucune règle `attendance`, `complaints`, `sessions`, `notifications`, `classes` n'a été modifiée.

Validation d'un profil écrit par l'administration (`validProfile`) : clés limitées à
`nom, prenom, email, role, groupe, classeId, matricule, biometricConsent` ; `nom/prenom/email` en
chaîne ; `role` ∈ {admin, prof, etudiant} ; `biometricConsent` booléen ; `classeId` et `groupe` tous
deux nuls, ou (étudiant, classe existante, `groupe` = nom de cette classe).

## 2. Compatibilité requêtes / règles

Un enseignant ne peut pas lister `users`. `AppState` ouvre **une requête par classe affectée** :
`users.where('role', '==', 'etudiant').where('classeId', '==', <id>)`. Les deux filtres sont
nécessaires : les règles utilisent `resource.data.role` et `resource.data.classeId`, que seules des
égalités rendent démontrables. Pas de filtre `in` (non démontrable de façon sûre). Deux égalités sur
des champs différents n'exigent pas d'index composite (hypothèse standard Firestore, non vérifiée ici).

## 3. Changements Flutter

- `User` : champ `classeId` (+ `copyWith`, `fromMap`, `toMap`).
- `AppState` :
  - administrateur : écoute de toute la collection ; étudiant : écoute du seul document `users/{uid}` ;
    enseignant : son document + une écoute par classe affectée, réconciliée à chaque snapshot de `classes`.
  - classe retirée : écoute annulée, étudiants purgés du cache ; classe ajoutée : écoute ouverte.
  - accès refusé en cours d'écoute (`permission-denied`) : écoute fermée, étudiants de la classe purgés,
    les autres classes continuent ; la classe sera retentée au prochain changement de `classes`.
  - transfert d'étudiant : suivi par les requêtes ; un étudiant présent dans deux écoutes n'apparaît qu'une fois.
  - `ready` ne repasse jamais à faux après le premier chargement (sinon `_AuthGate` afficherait le spinner
    plein écran à chaque changement d'affectation). Un changement de **rôle** de l'utilisateur connecté
    rouvre ses écoutes (spinner volontaire, un seul).
  - `addUser` / `updateUser` / `updateClassRoster` écrivent `classeId` et `groupe` ensemble ; un nom de
    classe inconnu lève une `ArgumentError` (avant la création du compte Auth pour `addUser`).
  - `studentsInClass` s'appuie sur `classeId` (repli sur `groupe` pour les profils non migrés).
- Écrans : **aucune modification** (déjà tolérants à un profil absent : `userById(...)?`, `prof != null`).

## 4. Résultats vérifiés en environnement restreint (avant l'exécution de l'équipe)

| Contrôle | Résultat | Outil / portée |
|---|---|---|
| `dart format` sur `lib` et `test` | fichiers touchés formatés ; 3 fichiers non touchés restent non formatés (déjà le cas à l'origine : `lib/widgets/app_theme.dart`, `test/models/classe_test.dart`, `test/models/reclamation_test.dart`) | Dart SDK 3.14.3 réel |
| Analyse statique de `lib/models`, `lib/state`, `test/state/app_state_profile_access_test.dart`, `test/models` | 0 problème | **analyseur Dart réel, mais contre des stubs** de `cloud_firestore`, `firebase_auth`, `firebase_core`, `flutter`, `flutter_test` (SDK Flutter et pub.dev inaccessibles) ; `flutter_lints` non appliqué |
| Tests modèles (6 fichiers, 31 tests) et `app_state_profile_access_test.dart` (29 tests) | tous passent | exécutés avec les stubs et un Firestore en mémoire écrit pour l'occasion — **pas** `flutter test`, **pas** `fake_cloud_firestore` |
| Simulation des règles (7 tests : requêtes d'AppState acceptées pour admin/enseignants/étudiant, coupure en cours d'écoute, absence d'écoute résiduelle, transfert) | tous passent | modèle Dart de **ma lecture** des règles, pas l'évaluateur Firestore ; banc ponctuel, non livré |
| Plan de migration `groupe → classeId` (9 tests) | passent | `node --test`, Node 22, sans réseau |
| Syntaxe de `seed.mjs`, `migrate-classe-id.mjs`, des tests de règles | OK | `node --check` |
| Jeu de données du seed | identique à l'ancien (mêmes `studentIds`), avec `classeId` | extraction et exécution du bloc de données |

## 5. Résultats exécutés par l'équipe (machine de développement)

Exécutés sur le poste du développeur (Node 20.19.2, JDK 21, Flutter 3.50.2 / Dart 3.14.2), sur l'archive
livrée, sans toucher au cloud :

| Contrôle | Résultat |
|---|---|
| `npm run test:migration` | 9/9 |
| **`npm run test:rules` — émulateur Firestore officiel v1.22.0** | **54/54** |
| `flutter test` | **65/65** (dont `app_state_auth_test.dart` existant) |
| `flutter analyze` | 17 infos `deprecated_member_use` (`package:flutter/material.dart`, déprécié par Flutter 3.50), 0 erreur, 0 avertissement ; fichiers concernés non modifiés par ce travail |

Levées par l'émulateur : compilation des règles (`profile.get`, `keys().hasOnly`, `let`), acceptation de la
requête de liste de l'enseignant (`role` + `classeId`, une requête par classe), refus sans filtre `role`,
transferts de classe et retrait d'affectation côté règles.

Encore non exécuté :

| Contrôle | Raison / commande |
|---|---|
| App réelle contre un projet Firebase de développement (8 scénarios, `SETUP_ET_IAM.md` §7) | à faire sur un projet de dev |
| Coupure d'une écoute **en cours** par le serveur sur l'émulateur | les règles sont testées en lecture ponctuelle et en refus à l'ouverture ; le comportement d'`AppState` face à une coupure n'est vérifié que par simulation |
| Migration sur données réelles / sur l'émulateur ; déploiement des règles | interdits sans décision humaine |
| `dart format` sur les 3 fichiers hérités non formatés | non touchés volontairement |

## 6. Problèmes restants (hors périmètre ou à décider)

1. **Fuites hors périmètre, inchangées** : tout enseignant lit `attendance` et `complaints` de *tous* les
   étudiants (`isStaff()`), et tout membre lit `sessions` et `classes`. La politique « profils » est donc
   plus stricte que celle des données qui en dépendent. Les réclamations d'un étudiant d'une autre classe
   s'affichent chez l'enseignant avec l'identifiant à la place du nom (le code gère déjà ce cas).
2. **Régression d'affichage assumée** : un étudiant ne lit plus le profil de l'enseignant ; le nom de
   l'enseignant disparaît de sa vue de séance. Correctif possible (hors périmètre) : dénormaliser le nom
   dans `sessions`.
3. **Décisions de ma part, à faire valider** : liste blanche de clés et types dans `validProfile` ;
   cohérence `groupe == nom de classe` ; l'enseignant ne lit ni les autres enseignants ni l'administration ;
   le consentement biométrique reste modifiable par tout rôle sur son propre profil (comportement
   existant) ; l'email n'est **pas** rendu immuable côté règles.
4. `Classe.studentIds` reste un miroir dénormalisé tenu par l'administration (règles `classes` inchangées) ;
   il peut dériver. `migrate-classe-id.mjs` le signale (`mirrorDrift`).
5. Anciennes versions de l'app : un enseignant/étudiant non mis à jour écoute encore toute la collection
   `users` ; après déploiement des règles, cette écoute est refusée (profils vides côté client).
6. Transfert d'étudiant chez un enseignant des deux classes : l'étudiant peut disparaître brièvement si
   l'écoute de l'ancienne classe est livrée avant celle de la nouvelle.
7. `deleteUser` : un lot Firestore plafonne à 500 écritures (limite déjà signalée dans le code).
8. `@firebase/rules-unit-testing` est fixé en 5.x / `firebase` 12.x (Node ≥ 20) ; la 6.x exige Node ≥ 24.12.

## 7. Migration et ordre de déploiement (rien n'a été exécuté)

Les profils existants n'ont que `groupe`. Sans `classeId`, un enseignant ne verrait plus aucun étudiant.

1. Livrer l'app mise à jour (elle tolère les profils non migrés côté administration) et attendre que les
   anciennes versions soient remplacées (point 5).
2. Simulation : `node firebase/migrate-classe-id.mjs cle.json` — lit `users` et `classes`, n'écrit rien,
   liste `unresolved` (groupe sans classe), `ambiguous` (noms de classe en double), `danglingClasseId`,
   `staffWithClass`, `mirrorDrift`. Corriger les cas non résolus à la main (l'écriture est refusée tant
   qu'il en reste, sauf `--allow-unresolved`).
3. Répétition sur l'émulateur : `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 node firebase/migrate-classe-id.mjs --project=demo-besquare`.
4. Application : `… cle.json --apply --confirm-project=<project_id>` (idempotente, `updateMask` limité à
   `classeId`/`groupe`, précondition « le document existe »).
5. Relancer la simulation : 0 écriture attendue.
6. Seulement ensuite : `firebase deploy --only firestore:rules` (revue humaine d'abord).
7. Retour arrière : redéployer l'ancien `firestore.rules` ; `classeId` est un champ ajouté, sans effet sur l'ancienne version.

Le script `seed.mjs` produit désormais des profils conformes (`classeId` + `groupe`).

## 8. Limites de la revue

- L'archive ne contient pas de dossier `.git` : remotes, branche, HEAD, statut, dernier commit portant
  l'injection Firebase et ses tests n'ont **pas pu être inspectés**. Le diff fourni compare l'archive
  d'origine à l'état final ; à appliquer sur la vraie branche (`git apply --check` d'abord) et à relire
  si elle a divergé de l'archive.
- `MOBILE_MINIP_FLUTTER_HANDOVER.md` n'était pas dans l'archive : le fichier livré est **recréé** et ne
  reprend aucun contenu antérieur ; à fusionner avec la version existante.
- Aucun commit, push, déploiement ni migration n'a été effectué.
