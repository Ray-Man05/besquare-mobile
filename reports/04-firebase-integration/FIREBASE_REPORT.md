# Rapport Firebase — ce qui a été modifié et testé sur la branche d'intégration de Walid

**Projet :** Mobile MiniP / BeSquare — FST Marrakech, 2026–2027
**Branche de travail :** `fix/profile-access-classeid` (3 commits au-dessus de `review/firebase-integration` `84a7c75`)
**Date de l'état :** 14 décembre 2026
**Étiquettes :** [VÉRIFIÉ] exécuté ou lu dans les fichiers · [HISTORIQUE] d'après Git · [RECO] recommandation · [NON FAIT]

> Les modifications de ce rapport ont été préparées avec l'assistance d'un agent IA, puis appliquées, exécutées et
> validées sur le poste du développeur. Les sorties de test citées proviennent de cette exécution.

## 1. Résumé

La branche de Walid fait passer l'application du `MockAppState` à Firebase (Auth + Firestore). Ce travail a ajouté une
**politique d'accès aux profils** : un enseignant ne lit que les étudiants de ses classes, un étudiant que son profil,
l'administration tout. Elle repose sur un nouveau champ `users.classeId`. Les règles ont été testées sur l'émulateur
Firestore officiel (54/54), l'application (65/65). **Rien n'est déployé ni migré ; l'app n'a pas été testée contre un
vrai projet Firebase.**

## 2. Contexte de la branche [HISTORIQUE]

| Commit | Contenu |
|---|---|
| `f271e57` … `bb1b9c8` (Walid, 12–13/12) | paquets Firebase, modèles, `AppState`, bascule mock → Firebase, règles, seed, doc |
| `84a7c75` | injection d'`FirebaseAuth` / `FirebaseFirestore` dans `AppState` + tests (auteur non confirmé) |
| `0c76dd9` | règles, seed, migration, tests des règles |
| `c0c6b9a` | `User.classeId`, `AppState`, tests Flutter |
| `281314d` | documentation |

## 3. Constat de départ [VÉRIFIÉ sur le contenu de `84a7c75`]

| Point | Constat |
|---|---|
| Lecture des profils | `allow read: if isSelf(uid) || isMember()` : **tout membre lisait tous les profils** |
| Écoute `users` | une seule écoute de toute la collection, pour tous les rôles |
| Lien étudiant–classe | par le **nom** (`users.groupe == classes.nom`), pas de référence stable |
| `ready` | repassait à faux à chaque nouvelle écoute |
| Tests d'écrans | absents de `mobile/app/test/` (modèles + `app_state_auth_test` seulement) |
| `docs/firestore_schema.md` | cité par le cahier des charges, absent |
| `INTERNET` Android | absent du manifeste `main` (présent en `debug` et `profile`) |

## 4. Modifications (17 fichiers, 3 commits)

| Fichier | Modification |
|---|---|
| `firebase/firestore.rules` | bloc `users` seul : lecture admin / soi / enseignant des classes affectées ; création et mise à jour admin validées (`validProfile`, `validClassLink`) ; chacun ne modifie que `biometricConsent` (booléen) ; fonctions `teachesClass`, `isAssignedStudent` |
| `firebase/firebase.json` | configuration de l'émulateur Firestore (port 8080) |
| `firebase/seed.mjs` | profils avec `classeId` + `groupe` cohérents ; effectifs dérivés de `classeId` |
| `firebase/lib/classe-id-migration.mjs` | planificateur pur de la migration `groupe → classeId` |
| `firebase/migrate-classe-id.mjs` | CLI : simulation par défaut ; `--apply` exige `--confirm-project` ; supporte l'émulateur |
| `firebase/package.json`, `package-lock.json` | tests (`@firebase/rules-unit-testing` 5.x, `firebase` 12.x, `firebase-tools` 15.x) |
| `firebase/tests/firestore.users.rules.test.mjs` | 54 tests de règles sur l'émulateur |
| `firebase/tests/migrate-classe-id.test.mjs` | 9 tests du planificateur |
| `mobile/app/lib/models/user.dart` | champ `classeId` (`copyWith`, `fromMap`, `toMap`) ; `groupe` reste le libellé affiché |
| `mobile/app/lib/state/app_state.dart` | écoutes par rôle ; une requête par classe affectée, réconciliée à chaque snapshot de `classes` ; purge sur retrait d'accès ; `ready` stable ; réouverture sur changement de rôle ; écritures `classeId` + `groupe` ensemble ; `studentsInClass` par `classeId` (repli sur `groupe` avant migration) |
| `mobile/app/test/models/user_test.dart` | adapté (`toMap` attendu avec `classeId`) + 3 tests |
| `mobile/app/test/state/app_state_profile_access_test.dart` | 29 tests d'accès, transferts, remplacement d'écoutes, écritures |
| `docs/…`, `MOBILE_MINIP_FLUTTER_HANDOVER.md`, `.gitignore` | documentation, `firebase/node_modules/` ignoré |

**Non modifiés :** les écrans (`lib/screens`, `lib/widgets`), `main.dart` ; les règles `attendance`, `complaints`,
`sessions`, `notifications`, `classes`.

## 5. Tests exécutés

Poste du développeur, 14/12/2026 : Node 20.19.2, JDK 21, Flutter 3.50.2 / Dart 3.14.2. Aucune donnée réelle, aucun cloud.

| Contrôle | Commande | Résultat |
|---|---|---|
| Planificateur de migration | `cd firebase && npm run test:migration` | **9/9** |
| Règles Firestore, émulateur officiel v1.22.0 | `npm run test:rules` | **54/54** |
| Flutter | `cd mobile/app && flutter test` | **65/65** (31 modèles, 29 accès aux profils, 5 auth existants) |
| Analyse | `flutter analyze` | 0 erreur, 17 infos `deprecated_member_use` (`package:flutter/material.dart`) |
| Formatage | `dart format` | fichiers touchés formatés ; 3 fichiers hérités non formatés |

Exécution répétée sur le clone après application des commits : mêmes résultats. Les messages `PERMISSION_DENIED` dans
les journaux de l'émulateur sont les refus provoqués volontairement par les tests.

**Ce que couvrent les tests de règles (54)** : lecture admin / étudiant / enseignant (autres classes, autres enseignants,
étudiant sans classe, enseignant sans classe) ; requêtes réelles d'`AppState` (une par classe acceptée, classe non affectée
refusée, sans filtre `role` refusée) ; transferts de classe et changements d'affectation ; compte sans profil ;
mises à jour (consentement booléen, champs interdits) ; création / suppression par l'admin ; non-régression sur
`classes` et `attendance`.

**Vérifications complémentaires en bac à sable** (modèle Dart de ma lecture des règles, pas l'évaluateur Firestore) :
7 tests confirmant qu'`AppState` n'émet que des requêtes acceptées et gère la coupure en cours d'écoute. Non livrées.

## 6. Décisions à faire valider [RECO]

1. Liste blanche de champs de `users` dans `validProfile` (tout nouveau champ exige une règle et un test).
2. `groupe` doit égaler le nom de la classe désignée par `classeId`.
3. L'enseignant ne lit ni les autres enseignants ni l'administration ; l'étudiant ne lit pas le profil de l'enseignant.
4. Le consentement biométrique reste modifiable par tout rôle sur son propre profil (comportement antérieur conservé).
5. L'e-mail n'est pas rendu immuable côté règles.

## 7. Problèmes ouverts

| # | Sévérité | Problème | Origine |
|---|---|---|---|
| 1 | haute | tout enseignant lit `attendance` et `complaints` de tous les étudiants | règles inchangées |
| 2 | haute | APK de release sans permission `INTERNET` | [VÉRIFIÉ] manifeste `main` |
| 3 | moyenne | tests d'écrans absents (≈ 40 tests décrits côté upstream) | branche de Walid |
| 4 | moyenne | anciennes versions de l'app : écoute de toute la collection `users`, refusée après déploiement | conséquence du changement |
| 5 | moyenne | nom de l'enseignant invisible côté étudiant | conséquence |
| 6 | basse | `Classe.studentIds` peut dériver de `users.classeId` | miroir dénormalisé |
| 7 | basse | disparition brève d'un étudiant lors d'un transfert entre deux classes d'un même enseignant | ordre de livraison des écoutes |
| 8 | info | `reports/04` et `reports/05` périmés ; `docs/firestore_schema.md` absent | documentation |

## 8. Migration et déploiement [NON FAIT]

Ordre impératif, projet de développement d'abord :
1. App mise à jour déployée, anciennes versions remplacées.
2. `node firebase/migrate-classe-id.mjs <cle.json>` (simulation) ; corriger `unresolved`, `ambiguous`, `danglingClasseId`.
3. `… --apply --confirm-project=<id>` ; relancer la simulation : 0 écriture.
4. Revue humaine de `firestore.rules`, puis `firebase deploy --only firestore:rules`.
5. Retour arrière : redéployer l'ancien fichier de règles ; `classeId` est un champ ajouté, sans effet sur l'ancienne version.

## 9. Reste à faire

- Projet Firebase de développement et scénarios manuels (8 scénarios, `docs/SETUP_ET_IAM.md` §7).
- Audit comparatif à `upstream/main` (`docs/FIREBASE_UPSTREAM_REVIEW.md`) — en attente d'analyse des exports.
- iOS (`docs/IOS_INTEGRATION.md`), service IA, tests d'écrans, correction de la permission Android.

## 10. Reproduire

```bash
cd firebase && npm install && npm test
cd ../mobile/app && flutter pub get && flutter analyze && flutter test
git log --oneline --decorate --graph -12 --all
```
