# Native Android — Development Progress

This file is updated at each meaningful implementation milestone. Status describes repository work only; a task is not considered validated until its stated test has actually passed.

## Overall status

- Current phase: **Phase 1 — Native project foundation**
- Implementation: **Initial scaffold and build configuration committed to the working branch; local build compatibility correction pending commit**
- Build validation: **Debug build successful with Gradle 9.5.0 and the local Android SDK**
- Device validation: **APK installation successful; launch event sent through ADB**
- Flutter application: **Preserved in `mobile/app/`**

## Phase 1 — Project foundation

### Completed in this milestone

- [x] Added a standalone Gradle Android project under `mobile/native-android/`.
- [x] Added Kotlin as the application language using AGP 9 built-in Kotlin support.
- [x] Added an XML-based launcher screen and Android resource structure.
- [x] Added a separate application ID so Flutter and native variants can coexist.
- [x] Added native project setup documentation.
- [x] Added this progress log and linked both implementation tracks from the root README.
- [x] Added the Gradle 9.5 wrapper scripts, wrapper JAR, and distribution configuration.
- [x] Migrated the build configuration to AGP 9 built-in Kotlin support.
- [x] Successfully executed `./gradlew clean assembleDebug`.
- [x] Generated `app/build/outputs/apk/debug/app-debug.apk`.
- [x] Successfully installed the debug APK on a connected Android device using ADB.
- [x] Sent a launch event to the application using Android Monkey.

### Pending

- [ ] Open and sync the project in Android Studio.
- [ ] Visually confirm that the launcher screen displays correctly on the Android device.
- [ ] Verify runtime stability and check for application crashes.
- [ ] Add and execute dedicated automated tests.

### Flutter vs Native — Phase 1

- **Flutter:** The app starts from Dart code and uses Flutter's Gradle integration for Android packaging.
- **Native Android:** The app starts from a Kotlin `Activity` and uses its own Gradle configuration.
- **Flutter:** Screen layouts are built with Dart widgets.
- **Native Android:** The first screen is described in an XML layout and displayed by an Android Activity.
- **Flutter:** Dependencies are declared in `pubspec.yaml`.
- **Native Android:** Android build plugins and dependencies are declared in Gradle Kotlin DSL files.
- **Flutter:** Android packaging relies on Flutter's Gradle integration.
- **Native Android:** Kotlin is supported through AGP 9 built-in Kotlin support, without the external Kotlin Android Gradle plugin.

## Phase 2 — Design system

- [ ] Port the validated BeSquare color palette.
- [ ] Add typography assets after checking their licenses and source files.
- [ ] Implement light and dark themes.
- [ ] Create reusable native UI components.

### Flutter vs Native — Phase 2

- **Flutter:** Colors and typography are configured through Dart `ThemeData`.
- **Native Android:** Colors, strings, and styles are stored in Android resources; screen behavior remains in Kotlin.

## Phase 3 — Screen parity

- [ ] Inventory the existing Flutter screens and their navigation.
- [ ] Map each screen to the requirements confirmed by the *Cahier des Charges*.
- [ ] Reproduce the validated screens in Kotlin/XML.
- [ ] Compare layouts and behavior against the Flutter reference.

### Flutter vs Native — Phase 3

- **Flutter:** Navigation and screen composition use Flutter widgets and routes.
- **Native Android:** Navigation uses Android Activities/Fragments and native views, according to the architecture selected for this project.

## Phase 4 — Behavior and data

- [ ] Separate UI state from business logic.
- [ ] Define native domain models from validated requirements.
- [ ] Select and document the backend integration approach.
- [ ] Implement validated workflows without treating demo data as production data.

### Flutter vs Native — Phase 4

- **Flutter:** The current prototype uses Dart models and mock application state.
- **Native Android:** Equivalent native models and state handling will be implemented in Kotlin; the mock implementation will not be mistaken for a real backend.

## Phase 5 — Testing and delivery

- [ ] Add Kotlin unit tests.
- [ ] Add Android UI/instrumentation tests for critical workflows.
- [ ] Verify build, installation, and runtime behavior.
- [ ] Document known limitations and prepare the native implementation for review.

### Flutter vs Native — Phase 5

- **Flutter:** Widget and unit tests run with Flutter's test tooling.
- **Native Android:** Kotlin unit tests and Android instrumentation tests use the Android/Gradle testing toolchain.

## Change log

| Date | Milestone | Result |
|---|---|---|
| 2026-12-12 | Initial native foundation, Gradle wrapper, and documentation | Project scaffold and documentation added. |
| 2026-12-12 | AGP 9 built-in Kotlin migration | Removed the incompatible external Kotlin Android plugin configuration. |
| 2026-12-12 | Local native build validation | `clean assembleDebug` successful; debug APK generated. |
| 2026-12-12 | Android device installation | ADB installation successful; launch event sent through Android Monkey. |

## Validation record

| Check | Command | Result |
|---|---|---|
| Gradle version | `./gradlew --version` | Gradle 9.5.0; OpenJDK 21 |
| Debug build | `./gradlew clean assembleDebug` | BUILD SUCCESSFUL |
| APK generation | `find app/build/outputs/apk/debug -type f -name "*.apk"` | Debug APK found |
| Device installation | `adb install -r app/build/outputs/apk/debug/app-debug.apk` | Success |
| Launch event | `adb shell monkey -p com.fstmarrakech.mobileminip.nativeapp 1` | One event injected |
| Package verification | `adb shell pm list packages` | Application package found |

**Validation limitations:** The launch event confirms that a launch request was sent, not that the UI was visually inspected or that the application is crash-free. Android Studio synchronization and automated tests have not yet been recorded as passed.
