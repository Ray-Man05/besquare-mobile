# Mobile MiniP — Native Android

This directory contains the independent native Android implementation. It is deliberately separate from `mobile/app/`, which remains the Flutter application.

## Technology

- Kotlin
- Android SDK
- XML layouts and Android resources
- Gradle Kotlin DSL
- Android Views (no Jetpack Compose in this project)

## Open in Android Studio

1. Clone the repository.
2. Open Android Studio.
3. Select **Open** and choose `mobile/native-android/`.
4. Allow Android Studio to synchronize the Gradle project.
5. Select the `app` run configuration and an Android device or emulator.

The native application uses its own Gradle project. It does not depend on the Flutter SDK or Flutter's Gradle plugin.

## Current implementation status

The first commit establishes the native project structure, application entry point, a basic XML-based screen, and the initial BeSquare color palette. It is a foundation only; authentication, navigation, backend integration, and feature screens are not implemented yet.

See [`PROGRESS.md`](PROGRESS.md) for phase-by-phase status and short Flutter/native comparisons.

## Build

Once Gradle synchronization is complete in Android Studio, run the `assembleDebug` task from the Gradle tool window, or use the Gradle wrapper if it is present in the checked-out project.

> **Validation note:** This initial remote setup has not been compiled in a local Android SDK environment. Do not treat the build as verified until `assembleDebug` succeeds locally.

## Application identity

- Namespace: `com.fstmarrakech.mobileminip.nativeapp`
- Application ID: `com.fstmarrakech.mobileminip.nativeapp`

The native application ID is intentionally distinct from the Flutter application's ID so both variants can be installed side by side.

## Scope rules

- Functional requirements must be verified against the official *Cahier des Charges*.
- This project reproduces validated Flutter screens and behavior in native Android; it must not invent or remove business rules.
- Flutter mock data is reference material for UI exploration, not a production backend contract.
- Biometric features require explicit scope, privacy, consent, and human-validation decisions before implementation.
