# Native Android — Development Progress

This file is updated at each meaningful implementation milestone. Status describes repository work only; a task is not considered validated until its stated test has actually passed.

## Overall status

- Current phase: **Phase 1 — Native project foundation**
- Implementation: **Initial scaffold committed to the working branch**
- Build validation: **Pending local Android Studio / SDK build**
- Flutter application: **Preserved in `mobile/app/`**

## Phase 1 — Project foundation

### Completed in this milestone

- [x] Added a standalone Gradle Android project under `mobile/native-android/`.
- [x] Added Kotlin as the application language.
- [x] Added an XML-based launcher screen and Android resource structure.
- [x] Added a separate application ID so Flutter and native variants can coexist.
- [x] Added native project setup documentation.
- [x] Added this progress log and linked both implementation tracks from the root README.
- [x] Added the Gradle 9.5 wrapper scripts, wrapper JAR, and distribution configuration.

### Pending

- [ ] Open and sync the project in Android Studio.
- [ ] Run `assembleDebug` with the local Android SDK.
- [ ] Confirm the generated APK installs and launches on an Android device.

### Flutter vs Native — Phase 1

- **Flutter:** The app starts from Dart code and uses Flutter's Gradle integration for Android packaging.
- **Native Android:** The app starts from a Kotlin `Activity` and uses its own Gradle configuration.
- **Flutter:** Screen layouts are built with Dart widgets.
- **Native Android:** The first screen is described in an XML layout and displayed by an Android Activity.
- **Flutter:** Dependencies are declared in `pubspec.yaml`.
- **Native Android:** Android build plugins and dependencies are declared in Gradle Kotlin DSL files.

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
| 2026-12-12 | Initial native foundation, Gradle wrapper, and documentation | Files added; local build validation pending |

## Validation record

No native build or device test is recorded as passed yet. Add the exact command, environment, and result here after local verification.
