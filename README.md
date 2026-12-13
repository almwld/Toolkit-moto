# Toolkit Moto

Android SIM diagnostics and SIM Toolkit companion focused on the SIM already installed in the phone. No USB OTG reader is part of the primary workflow.

## Current implementation

- Three connected Flutter screens: modes, configuration, and diagnostics.
- Android native bridge source in `android/app/src/main/kotlin/com/toolkitmoto/toolkit_moto/MainActivity.kt`.
- Reads SIM presence and SIM state through Android `TelephonyManager`.
- Reads service registration state and active subscription carrier/slot when Android grants `READ_PHONE_STATE`.
- Requests the runtime phone-state permission from the user.
- CI checks Dart formatting, static analysis, and widget tests.

## Important Android limitations

- A SIM reporting `READY` means the card is ready for the handset; it does **not** prove that the operator has registered the line.
- Network registration is reported separately from SIM readiness.
- ICCID, IMSI, authentication keys, raw UICC files, and privileged SIM commands are not generally available to ordinary third-party apps. Some access requires carrier privileges or system-level permissions.
- This app does not write subscriber identities, authentication secrets, or carrier provisioning data; it does not bypass a network lock.
- STK menus and proactive commands are normally mediated by Android and the SIM. The app must not claim control of them unless the handset exposes a documented API and the app is authorized.

## Target device

Initial target: Motorola XT2413V. The app reports capabilities exposed by the actual Android build and active subscription; it does not assume 5G or CDMA support based on a menu label.

## Build status

The repository contains Flutter UI and the Kotlin telephony bridge source. The Android host project/Gradle wrapper has not yet been generated in this branch, so an installable APK and on-device hardware verification are **not yet available**. Generate the Android host with:

```bash
flutter create --platforms=android --org com.toolkitmoto --project-name toolkit_moto .
```

Then retain the custom `MainActivity.kt` and manifest integration, run `flutter pub get`, `flutter analyze`, and `flutter test`, and build/test on the XT2413V.

## Development checks

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
```
