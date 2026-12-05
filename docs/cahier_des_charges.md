# Cahier des Charges — Système Intelligent de Gestion des Absences

**Université Cadi Ayyad — Faculté des Sciences et Techniques de Marrakech**  
**Année universitaire 2026–2027**  
**Version 1.2 — 5 décembre 2026**  
**Équipe:** ELOUZI Salmane, HACH Mohamed Aniss, IDRISSI LABKHATI Walid, JAOUHARI Rayane, LUWI Mafuleti

> **Mise à jour majeure (5 décembre 2026).** La partie mobile est développée obligatoirement avec **Flutter et Dart**. Les données applicatives passent par **Firebase (Authentication + Cloud Firestore)** et un **service API d'intelligence artificielle** (FastAPI). Le planning est aligné sur les quatre semaines fixées par le professeur : 7, 14, 21 et 28 décembre 2026.

---

## 1. Présentation du projet

Le Système Intelligent de Gestion des Absences est une application destinée à la gestion de la présence et de l'absence des étudiants. Elle repose sur trois principaux types d'utilisateurs :

- **Administrateur** : Gère les comptes utilisateurs, les rôles, les classes ainsi que l'administration générale de la plateforme.
- **Enseignant** : Gère les classes, effectue les appels, enregistre les absences et traite les réclamations des étudiants.
- **Étudiant** : Consulte son historique de présence, reçoit des notifications en cas d'absence et soumet des réclamations lorsqu'il est incorrectement marqué absent.

### 1.1 Objectif principal

L'objectif principal est de développer un système classique de gestion des absences, enrichi par des fonctionnalités intelligentes permettant d'automatiser et de simplifier le processus de pointage.

### 1.2 Contrainte imposée le 5 décembre 2026

Le professeur a imposé le cadre suivant pour la partie mobile et le planning de fin de semestre :

- **Framework : Flutter** ; **langage : Dart** (les deux chapitres fournis, `docs/chapitre_Dart.pdf` et `docs/chapitre_Flutter.pdf`, servent de référence).
- **Base de données : Firebase** (Authentication et Cloud Firestore) **et API** pour le module d'intelligence artificielle.
- **Quatre semaines de travail** avant la démonstration finale.

| Semaine | Date | Consigne du professeur | Livrable attendu |
|---------|------|------------------------|------------------|
| 1 | 7 décembre | Conception et réalisation des maquettes avec Flutter | Application Flutter avec les cinq écrans, la navigation et le thème |
| 2 | 14 décembre | Intégration des bases de données (Firebase et API) et du module d'IA | Authentification Firebase, Firestore, séances, pointage, réclamations, service IA |
| 3 | 21 décembre | Finalisation et test des différentes fonctionnalités | Parcours complet testé, APK, rapport Dart/Flutter |
| 4 | 28 décembre | Présentation et démonstration des projets | Démonstration live et support de présentation |

Cette contrainte remplace le planning initial de 9–10 semaines. Le périmètre de la démonstration est réduit en conséquence (voir §10).

---

## 2. Fonctionnalités principales

### 2.1 Administrateur
- Créer, modifier et supprimer des comptes.
- Gérer les étudiants, les enseignants et les classes.
- Attribuer les rôles et les autorisations.

### 2.2 Enseignant
- Consulter les classes qui lui sont affectées et leurs listes d'étudiants.
- Créer des séances de présence.
- Marquer manuellement les étudiants comme présents, absents ou en retard.
- Modifier les enregistrements de présence.
- Consulter et traiter les réclamations des étudiants.
- Consulter l'historique des présences et les statistiques.

### 2.3 Étudiant
- Consulter son historique personnel de présence.
- Recevoir des notifications lorsqu'il est marqué absent.
- Soumettre des réclamations concernant ses absences.
- Suivre l'état de ses réclamations et les décisions prises.

### 2.4 Gestion des réclamations

Le traitement des réclamations suit les étapes suivantes :

1. L'enseignant marque un étudiant comme absent.
2. L'étudiant reçoit une notification.
3. L'étudiant soumet une réclamation en expliquant sa situation.
4. L'enseignant examine la réclamation et l'accepte ou la rejette.
5. L'enregistrement de présence est corrigé si la réclamation est acceptée.

### 2.5 Gestion des séances de présence

La gestion des présences repose sur la création de séances.

- L'enseignant crée une séance à l'aide d'un formulaire contenant l'heure de début et la durée.
- Une séance peut également rester ouverte jusqu'à ce que l'enseignant décide de l'arrêter manuellement, avec une durée maximale prédéfinie.
- Chaque enregistrement de présence est associé à un horodatage.
- Ces horodatages permettent notamment de détecter et de gérer les retards.
- L'enseignant peut consulter les profils des étudiants ainsi que les statistiques de présence.

---

## 3. Fonctionnalités intelligentes et automatisation

Deux méthodes sont considérées pour n'en garder que la plus applicable :

### 3.1 Reconnaissance faciale (Caméra)

La reconnaissance faciale permet d'identifier plusieurs étudiants simultanément.

1. Les étudiants enregistrent plusieurs photographies de leur visage lors de la création de leur compte.
2. L'enseignant active la caméra pour scanner la salle de classe.
3. Le système détecte les visages et les compare aux données faciales des étudiants enregistrés.
4. Les étudiants identifiés sont proposés comme présents.
5. L'enseignant vérifie et valide les résultats.

**Contraintes :** Pas de stockage des photos brutes. Les empreintes (embeddings) sont stockées avec le consentement de l'étudiant. L'étudiant peut refuser la reconnaissance faciale et utiliser le pointage manuel ou QR. Chaque proposition du modèle doit être **confirmée par l'enseignant** avant l'écriture de la présence (`checked_by_human = true`).

### 3.2 Reconnaissance vocale (Microphone)

La reconnaissance vocale constitue une méthode alternative pour s'assurer de la présence effective d'un étudiant.

1. L'enseignant active le mode microphone.
2. Le système appelle les étudiants par leurs noms complets.
3. La technologie de reconnaissance vocale convertit les réponses en texte (par exemple : « Présent »).
4. Les réponses sont associées aux étudiants correspondants dans la base de données.
5. La présence est enregistrée après validation par l'enseignant.

**Contraintes :** Pas de stockage de l'audio brut après transcription. Le système propose, l'enseignant dispose.

### 3.3 Autres fonctionnalités proposées

- **Code QR** : Les étudiants scannent un code QR propre à chaque séance pour enregistrer leur présence.
- **Statistiques** : Calcul des taux d'absence, suivi des tendances de présence et génération de rapports individuels.
- **Détection d'anomalies** : Identification des absences fréquentes et des retards répétés.
- **Rapports PDF** : Génération automatique de rapports de présence.

---

## 4. Recherche et étude de faisabilité

### 4.1 Axes de recherche

- Les systèmes existants de gestion des absences.
- Les bibliothèques et API de détection et de reconnaissance faciale.
- Les technologies de reconnaissance vocale et de conversion de la parole en texte.
- Les bibliothèques et services de notification disponibles.

### 4.2 Étude de la faisabilité

Cette recherche a pour but de déterminer :

- Les solutions déjà disponibles.
- Les technologies pouvant être réutilisées.
- Les fonctionnalités réalisables dans les délais prévus pour le projet.
- Les contraintes et les limites techniques de chaque fonctionnalité proposée.

**Résultat :** Toutes les fonctionnalités du MVP sont réalisables. Voir `docs/research/feasibility.html`.

### 4.3 Confidentialité et protection des données

Une attention particulière doit être accordée à la confidentialité des données et au consentement des utilisateurs, notamment lors de la collecte et du traitement des données biométriques telles que les photographies faciales et les enregistrements vocaux.

- Les empreintes faciales (embeddings) sont stockées, pas les photos brutes.
- Les embeddings sont conservés dans le service IA (SQLite), jamais exposés au client Flutter ni stockés dans Firestore.
- L'audio est supprimé après transcription.
- Le consentement est spécifique et révocable.
- Un étudiant peut refuser la reconnaissance faciale et/ou vocale.
- Aucune présence n'est écrite à partir d'une sortie de modèle seule ; l'enseignant valide.
- Le traitement respecte la loi 09-08 et la délibération CNDP n° 478-2013 : la biométrie est optionnelle, proportionnée et documentée.

---

## 5. Maquettes et Diagrammes

### 5.1 Maquettes

Les maquettes HTML de `mobile/mockups/` restent la référence visuelle :

- Figure 5.1 — Page de login
- Figure 5.2 — Dashboard enseignant avec deux listes (présents / absents)
- Figure 5.3 — Détails d'un étudiant avec statistiques de taux d'absence
- Figure 5.4 — Historique des sessions d'un professeur
- Figure 5.5 — Détails d'une session avec taux de participation et liste des présents

Leur **réalisation en Flutter** est le livrable de la semaine du 7 décembre. Le projet Flutter est créé dans `mobile/app/` ; les maquettes HTML ne sont pas supprimées, elles servent de comparaison visuelle et de figures pour le rapport.

### 5.2 Diagrammes

#### 5.2.1 Diagramme de classes

Voir `class_diagram.md` pour le modèle conceptuel et `docs/firestore_schema.md` pour la persistance réelle.

Classes : User (mère), Administrateur, Professeur, Étudiant, Vidéo, Réclamation, Séance, Présence, Notification, FaceTemplate.

**Persistance Firestore :** collections `users`, `classes`, `sessions`, `attendance`, `complaints`, `notifications`. Les embeddings faciaux ne sont pas dans Firestore : ils restent dans la base SQLite du service IA. `backend/app/models.py` est conservé comme référence SQL historique et comme support du diagramme, mais n'est plus le schéma d'exécution.

#### 5.2.2 Diagramme de cas d'utilisation

Voir `mobile/mockups/` pour le diagramme des cas d'utilisation.

---

## 6. Organisation de l'équipe et répartition des modules

| Module | Responsabilités |
|--------|----------------|
| Application mobile Flutter | Écrans, navigation, thème navy/gold, intégration Firebase et API IA. |
| Authentification et utilisateurs | Gestion des comptes Firebase, des rôles et des autorisations Firestore. |
| Gestion académique | Gestion des étudiants, des enseignants et des classes. |
| Gestion des présences | Gestion des séances, pointage manuel et enregistrement des absences. |
| Réclamations et notifications | Gestion des réclamations et notifications in-app (Firestore, FCM optionnel). |
| Reconnaissance vocale et faciale | Caméra Flutter, service FastAPI, détection faciale, embeddings, microphone et conversion de la parole en texte. |
| Statistiques et rapports | Analyse des données et exportation CSV (PDF différé). |
| Intégration et tests | Intégration des différents modules et réalisation des tests. |

---

## 7. Planning de développement (imposé)

Le professeur a fixé quatre jalons hebdomadaires. Le travail est organisé en **sprints verticaux Flutter** : chaque semaine produit quelque chose qui se lance et se démontre.

| Semaine | Dates | Objectif | Livrable vérifiable |
|---------|-------|----------|---------------------|
| 1 | 7–13 déc. | Maquettes Flutter | Projet Flutter `mobile/app/`, thème navy/gold, cinq écrans, navigation, données fictives. L'application tourne sur le téléphone Android. |
| 2 | 14–20 déc. | Firebase + API + IA | Auth Firebase, Firestore (classes, séances, présences, réclamations, notifications), service FastAPI (enrôlement + scan facial), STT vocal, validation enseignant. |
| 3 | 21–27 déc. | Finalisation et tests | Parcours complet testé, données de démonstration, APK release, chapitres Dart/Flutter du rapport, script de démo. |
| 4 | 28 déc. | Présentation | Démonstration live et support de présentation. |

### 7.1 Correspondance avec les phases du cahier initial

| Phase initiale | Contenu conservé | Semaine(s) |
|----------------|------------------|------------|
| Phase 1 — Recherche et préparation | Recherche, cahier des charges, maquettes, schéma | Fait (documents) ; portage Flutter en semaine 1 |
| Phase 2 — Fonctionnalités de base | Auth, classes, séances, pointage manuel | Semaine 2 |
| Phase 3 — Fonctionnalités intelligentes | Reconnaissance faciale et vocale, réclamations, statistiques | Semaine 2 (IA) et semaine 3 (finition) |
| Phase 4 — Intégration et tests | Parcours complet, APK, tests, démo | Semaines 3 et 4 |

### 7.2 Règle de priorité

En cas de retard, l'ordre de sacrifice est : PDF → e-mail → détection d'anomalies → QR → push FCM. Le **parcours d'or** ne doit jamais être sacrifié : connexion → séance → pointage manuel/visuel → validation → réclamation → correction.

---

## 8. Stack technique (mise à jour du 5 décembre 2026)

| Composant | Choix | Justification |
|-----------|-------|---------------|
| Mobile | **Flutter 3.50.2 / Dart 3.14.2** | Obligatoire ; un seul code Android/iOS ; chapitres fournis par le professeur |
| Authentification | **Firebase Authentication** (e-mail/mot de passe) | Intégration Flutter directe ; pas de backend d'authentification à écrire |
| Base de données applicative | **Cloud Firestore** | Temps réel, cache hors-ligne, règles de sécurité ; plan Spark gratuit suffisant pour la démo |
| Service IA | **FastAPI + `face_recognition`** | Réutilise le prototype `face_test/` ; API HTTP simple appelée par Flutter |
| Embeddings faciaux | **SQLite côté service IA** | Séparation des données biométriques ; jamais exposés au client |
| Reconnaissance vocale | **`speech_to_text` sur l'appareil** (français), `faster-whisper` serveur en option | Pas d'audio brut conservé ; latence faible ; solution de repli manuelle |
| Notifications | **Firestore in-app + FCM** (optionnel) | La notification in-app est la source de vérité ; l'e-mail est différé |
| Rapports | CSV (PDF différé) | Le CSV couvre le besoin de démonstration sans dépendance lourde |
| Ancien backend SQL | `backend/app/models.py` conservé comme référence | Documentation du modèle conceptuel ; non utilisé à l'exécution |

### 8.1 Contraintes Firebase vérifiées (plan Spark, 5 décembre 2026)

- Firestore : 1 GiB stocké, 50 000 lectures/jour, 20 000 écritures/jour, 20 000 suppressions/jour.
- Authentication : services e-mail/mot de passe sans coût dans le plan Spark ; l'authentification par téléphone (SMS) est facturée et n'est pas utilisée.
- FCM : sans coût.
- Cloud Storage : non utilisé pour les visages ou l'audio bruts.

Sources : [Firebase pricing](https://firebase.google.com/pricing) ; [Flutter releases](https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json).

---

## 9. Livrables

- Spécification technique (ce document, v1.2)
- Maquettes HTML (référence) et application Flutter (`mobile/app/`)
- Schéma Firestore (`docs/firestore_schema.md`) et modèle conceptuel (`class_diagram.md`)
- Code source Flutter/Dart + service IA FastAPI
- APK de démonstration
- Chapitres Dart et Flutter du rapport, basés sur les PDF du professeur
- Rapport d'évaluation et de tests
- Script et support de démonstration

## 10. Périmètre de la démonstration et éléments différés

Le mini-projet doit être démontrable en trois semaines de développement. Le **parcours d'or** est prioritaire :

1. Connexion enseignant.
2. Création d'une séance et chargement de la liste.
3. Pointage manuel, puis proposition par reconnaissance faciale.
4. Validation par l'enseignant.
5. Connexion étudiant, consultation de l'absence, dépôt d'une réclamation.
6. Traitement par l'enseignant et correction de la présence.

Sont **différés** si le temps manque : rapports PDF, notifications e-mail, détection d'anomalies, QR code, notifications push FCM, reconnaissance faciale 100 % sur l'appareil, intégration Apogée/Massar. Ces éléments restent documentés comme évolutions possibles ; ils ne bloquent pas la démonstration.

---

*Document mis à jour le 5 décembre 2026. Basé sur le Cahier de Charges original, la recherche de faisabilité (`docs/research/`) et la consigne du professeur du 5 décembre 2026.*