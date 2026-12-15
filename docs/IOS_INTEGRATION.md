# Intégration iOS — guide pour Walid et son agent

**Statut au 14/12/2026 : le projet iOS existe mais n'a été ni construit ni exécuté par l'équipe.**
Les faits ci-dessous sont lus dans les fichiers ; les risques sont des points connus à tester, pas des constats.
Étiquettes : [VÉRIFIÉ] lu dans le dépôt · [À TESTER] hypothèse à confirmer sur Mac · [INCONNU].

## 1. Ce qui existe déjà [VÉRIFIÉ]

| Élément | Valeur | Source |
|---|---|---|
| Plateforme iOS ajoutée | commit `8891b7f` « Add the iOS platform to the Flutter app » | historique Git |
| Bundle iOS (app) | `com.fstmarrakech.smartAbsence` | `ios/Runner.xcodeproj/project.pbxproj` |
| Bundle iOS (tests) | `com.fstmarrakech.smartAbsence.RunnerTests` | idem |
| Identifiant Android | `com.fstmarrakech.smart_absence` — **différent** du bundle iOS | `android/app/build.gradle.kts` |
| Options Firebase iOS | `iosBundleId: 'com.fstmarrakech.smartAbsence'`, `appId: '1:766579304729:ios:8b07ca829a6e8fa2bc3d88'`, projet `besquare-smart-attendance` | `lib/firebase_options.dart` |
| Cible de déploiement | iOS **15.0** (trois occurrences) | `project.pbxproj` |
| Swift / signature | Swift 5.0, signature automatique, **aucune équipe de développement définie**, Bitcode désactivé | `project.pbxproj` |
| Scènes UIKit | `UIApplicationSceneManifest`, `SceneDelegate.swift` | `Info.plist`, `ios/Runner/` |
| Absents | `GoogleService-Info.plist`, fichier `.entitlements`, `Podfile` (non versionné), toute clé `NS…UsageDescription`, exception ATS | `ios/` et `Info.plist` |

La configuration Firebase passe par `firebase_options.dart` (FlutterFire) : **le `GoogleService-Info.plist` n'est pas requis**
tant que `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` est utilisé. [À TESTER] le confirmer au premier lancement.

## 2. Matrice de compatibilité Android / iOS

| Fonction | Android | iOS | Remarque |
|---|---|---|---|
| Firebase Auth e-mail / mot de passe | utilisé | à tester | voir risque R2 |
| Cloud Firestore (écoutes par rôle, requêtes `role` + `classeId`) | testé en émulateur et tests Flutter | à tester | aucune différence attendue côté règles |
| Création de compte par l'admin (app secondaire `account-creation`) | à tester sur appareil | à tester | risque R3 |
| Retour haptique (`HapticFeedback`, 14 usages) | disponible | disponible | |
| Permission réseau | **`INTERNET` absente du manifeste `main`** (présente en debug et profile) | aucune permission requise | corriger Android avant l'APK de release |
| Service IA en HTTP local | bloqué par défaut (cleartext, API 28+) | bloqué par ATS | utiliser HTTPS ou une exception limitée au développement |
| Caméra / micro (futur agent de vision et voix) | `CAMERA`, `RECORD_AUDIO` à déclarer | `NSCameraUsageDescription`, `NSMicrophoneUsageDescription`, `NSSpeechRecognitionUsageDescription` à ajouter | rien n'est déclaré aujourd'hui |
| Notifications push | non implémentées | non implémentées | hors périmètre actuel |

## 3. Risques à traiter [À TESTER]

| # | Risque | Test et remède |
|---|---|---|
| R1 | Cible iOS 15.0 inférieure au minimum d'une dépendance Firebase | construire ; si `pod install` ou Xcode signale un minimum plus élevé, relever `IPHONEOS_DEPLOYMENT_TARGET` partout. Minimum exact : [INCONNU] |
| R2 | `keychain-error` de Firebase Auth sur simulateur ou sans partage de trousseau | connexion ; si l'erreur apparaît, ajouter la capacité « Keychain Sharing » dans Xcode (crée un `.entitlements`) |
| R3 | La seconde instance Firebase utilisée pour créer un compte (`_createAccount`, `lib/state/app_state.dart:527`) remplace la session de l'admin ou ne se supprime pas proprement | connecté en admin, créer un utilisateur ; l'admin doit rester connecté, l'utilisateur créé doit pouvoir se connecter |
| R4 | La clé API restreinte refuse le bundle iOS | ajouter `com.fstmarrakech.smartAbsence` aux applications autorisées de la clé (README §9.2, point 11) |
| R5 | L'app iOS n'est pas enregistrée dans le projet Firebase utilisé | vérifier la page « Vos applications » ; sinon l'enregistrer avec ce bundle exactement, puis relancer `flutterfire configure` |
| R6 | Signature impossible sans équipe | choisir une équipe dans Xcode (Apple ID gratuit : appareil de test, durée limitée) |
| R7 | Mise en page : encoche, zone sûre, clavier | passer chaque écran sur un iPhone avec encoche |
| R8 | Le service IA joint par HTTP sur le réseau local est bloqué | HTTPS, ou exception ATS temporaire et documentée (`NSAppTransportSecurity`) |

## 4. Procédure sur Mac

Prérequis : macOS avec Xcode récent, Flutter 3.50.2, CocoaPods si le projet l'utilise (selon la version de Flutter, le
`Podfile` est généré ou Swift Package Manager est employé : [INCONNU], le constater).

```bash
git switch fix/profile-access-classeid
cd mobile/app
flutter doctor -v
flutter pub get
flutter analyze && flutter test          # 65 tests attendus
flutter build ios --no-codesign          # première construction (T12)
open ios/Runner.xcworkspace              # Xcode : choisir l'équipe de signature (R6)
flutter run -d <simulateur-ou-iphone>
```

À utiliser avec un **projet Firebase de développement** (`flutterfire configure --project=<dev>`), jamais le projet réel
pour les essais d'écriture.

## 5. Recette iOS (à joindre au rapport)

| # | Scénario | Résultat attendu | Capture |
|---|---|---|---|
| 1 | Ouverture de l'app, écran de connexion | s'affiche sans erreur | S16 |
| 2 | Connexion `prof@example.ma` | tableau de bord, 8 étudiants | S02 / S03 |
| 3 | Connexion `benbrahim@example.ma` | 3 étudiants | S04 |
| 4 | Connexion `salmane@example.ma` | son profil seulement | S05 |
| 5 | Admin crée un utilisateur | l'admin reste connecté (R3) | — |
| 6 | Admin transfère un étudiant | l'enseignant concerné le voit apparaître | S07 / S08 |
| 7 | Coupure réseau puis retour | l'app se resynchronise | — |

Consigner dans `reports/progress/assets/` : T12 (construction), S16 (écrans) et la sortie de `flutter doctor -v`.

## 6. Client IA côté iOS

Le client IA est en place (branche `ai-models`) : `image_picker` pour les photos de la salle et du visage, `speech_to_text`
pour l'appel vocal. `Info.plist` déclare l'appareil photo, la photothèque, le micro, la reconnaissance vocale et le réseau
local, avec des textes en français. Les photos sont effacées du téléphone après l'envoi, et la présence n'est écrite qu'après
validation de l'enseignant. Seul écart : pour la démo, le service tourne en HTTP sur le réseau local
(`NSAllowsLocalNetworking`). Il faudra passer en HTTPS dès qu'il sera hébergé ailleurs.

## 7. Hors périmètre

TestFlight et App Store (Apple Developer Program payant), notifications push (APNs), connexion Apple / Google.
