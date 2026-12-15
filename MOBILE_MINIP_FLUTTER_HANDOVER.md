# Mobile MiniP (BeSquare) — handover Flutter / Firebase

> Ce fichier a été **recréé** : la version existante n'était pas dans l'archive reçue. À fusionner avec
> l'original. Détails, résultats de tests et limites : `docs/firebase-profile-access-report.md`.

## Où on en est

Branche `review/firebase-integration` : l'app Flutter (`mobile/app`) lit et écrit Cloud Firestore et
s'authentifie avec Firebase Auth. `AppState` reçoit `FirebaseAuth` et `FirebaseFirestore` par injection
(tests avec `fake_cloud_firestore`). Règles et scripts dans `firebase/`.

Dernière étape : **politique d'accès aux profils** (`users`) finalisée dans le code. Tests des règles sur
l'émulateur Firestore (54/54) et `flutter test` (65/65) verts sur le poste de développement. **Pas encore
testée dans l'app contre un projet Firebase de dev, pas déployée, pas migrée.**

## Politique d'accès aux profils

- Administration : tous les profils. Étudiant : le sien seulement (lecture par identifiant).
- Enseignant : le sien + les étudiants dont `classeId` désigne une classe où il est dans `profIds`.
- Écriture : l'administration écrit des profils complets et validés ; chacun ne modifie que son
  `biometricConsent`.
- `users.classeId` = référence de classe (base de l'accès) ; `users.groupe` = nom affiché, toujours égal
  au nom de la classe (imposé par les règles).

## Modèle de données `users/{uid}`

`nom, prenom, email, role ('admin'|'prof'|'etudiant'), groupe, classeId, matricule, biometricConsent`.
`groupe` et `classeId` sont nuls pour les non-étudiants. `classes/{id}` : `nom, code, profIds, studentIds,
createdAt` (`studentIds` = miroir tenu par l'administration).

## AppState — écoutes (`lib/state/app_state.dart`)

| Rôle | Écoute de `users` |
|---|---|
| admin | toute la collection |
| étudiant | le document `users/{uid}` |
| prof | son document + une requête `role == 'etudiant' && classeId == <id>` par classe affectée |

- Les écoutes par classe sont réconciliées à chaque snapshot de `classes` (`_reconcileClassFeeds`) :
  classe quittée → annulation + purge du cache ; classe ajoutée → ouverture ; accès refusé en cours
  d'écoute → écoute fermée, classe retentée au prochain changement de `classes`.
- `ready` ne repasse pas à faux après le premier chargement ; un changement de rôle rouvre les écoutes.
- Ne pas remplacer ces requêtes par un filtre `in` ni retirer le filtre `role` : les règles ne pourraient
  plus les démontrer.
- Les écrans n'ont pas changé ; `User.groupe` sert toujours à l'affichage.

## Tests

| Quoi | Commande | État |
|---|---|---|
| Règles `users` (émulateur) | `cd firebase && npm install && npm run test:rules` | 54/54 |
| Plan de migration | `cd firebase && npm run test:migration` | 9/9 |
| Modèles + accès aux profils | `cd mobile/app && flutter test` | 65/65 |
| Analyse | `cd mobile/app && flutter analyze` | 17 infos `deprecated_member_use` préexistantes (Flutter 3.50), 0 erreur |

Nouveaux fichiers de test : `firebase/tests/firestore.users.rules.test.mjs`,
`firebase/tests/migrate-classe-id.test.mjs`, `mobile/app/test/state/app_state_profile_access_test.dart`.
`test/models/user_test.dart` a été mis à jour (nouvelle carte `toMap`).

## Migration (à exécuter par un humain, dans cet ordre)

1. App mise à jour déployée, anciennes versions remplacées.
2. `node firebase/migrate-classe-id.mjs cle.json` (simulation) ; corriger les cas non résolus.
3. `… cle.json --apply --confirm-project=<project_id>` ; relancer la simulation (0 écriture).
4. Puis seulement : revue et `firebase deploy --only firestore:rules`.

## Reste à faire

- Dérouler les 8 scénarios manuels sur un projet Firebase de dev (`SETUP_ET_IAM.md` §7).
- Décider du périmètre des lectures `attendance` / `complaints` (visibles de tout enseignant) et du nom de
  l'enseignant dans les séances (invisible aux étudiants désormais).
- Faire valider les choix de rapport §6.3.
- Aucun commit ni push n'a été fait.
