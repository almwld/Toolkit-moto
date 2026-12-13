# Implementation notes

## Product direction

The primary target is the physical SIM installed in the Android handset. USB OTG and external smart-card readers are out of scope for the current product path.

## Android telephony bridge

Flutter communicates with the Android host over the MethodChannel:

- Channel: `com.toolkitmoto/telephony`
- `getSimDiagnostics`: returns SIM presence, SIM state, service registration state, Android-reported data network type, active carrier name, slot index, UICC visibility, and permission state.
- `requestPhoneStatePermission`: requests Android `READ_PHONE_STATE` at runtime.

Native implementation:
`android/app/src/main/kotlin/com/toolkitmoto/toolkit_moto/MainActivity.kt`

Manifest permission:
`android.permission.READ_PHONE_STATE`

The bridge intentionally does not return ICCID, IMSI, phone number, IMEI, Ki, OPc, PIN, PUK, or authentication challenge material. These values are sensitive and/or restricted by Android. Carrier privileges and privileged system permissions are not granted merely by declaring a manifest permission.

## Status semantics

- SIM state `READY`: card is ready for the handset; not proof of operator registration.
- Service state `IN_SERVICE`: Android reports service registration.
- `OUT_OF_SERVICE`: not registered for normal service.
- `EMERGENCY_ONLY`: emergency service only.
- `POWER_OFF`: radio is off.

## Not implemented / requires authorization

- Writing or changing subscriber identity or authentication material.
- Raw APDU/UICC file access and proprietary SIM STK control.
- Carrier provisioning, SIM activation, or network-lock changes.
- 5G/CDMA mode forcing; handset and operator support must be confirmed from actual radio capabilities.
- Live STK menu interception. Android owns the SIM Toolkit interaction flow unless a documented, authorized carrier/OEM API is available.

## Build integration caveat

This branch keeps the Kotlin bridge, manifest, and custom launcher resources as source. CI generates a standard Flutter Android host, restores these native files and resources, and compiles debug/release APKs. The generated host is currently a CI build product rather than a committed Gradle project.


## LTE / VoLTE verification

The bridge reports Android's current data network type (for example LTE/4G or NR/5G) separately from service registration. This is not equivalent to IMS registration and must not be displayed as proof that VoLTE is active. IMS status is not queried because access is carrier/system privileged on many Android builds. Confirm VoLTE with the operator and the handset's supported IMS configuration.

## Android build pipeline

GitHub Actions generates the standard Flutter Android host during CI, restores the committed Kotlin bridge, manifest, and custom vector launcher assets, then builds split-ABI debug and release APKs. APKs are uploaded as the `toolkit-moto-android-apks` workflow artifact. A successful CI build confirms compilation, not device-specific carrier provisioning or live VoLTE behavior.

## Branding assets

- Editable vector source: `assets/branding/toolkit_moto_icon.svg`.
- Android adaptive icon: `mipmap-anydpi-v26/ic_launcher.xml` and `ic_launcher_round.xml`.
- Pre-Android 8 fallback: vector drawables under `mipmap/`.
- CI removes generated scaffold PNG launcher defaults after restoring the custom resources, so the app uses the Toolkit Moto mark.

## SIM recovery center

The Flutter app exposes a guided recovery section with per-logical-slot card presence/state, safe troubleshooting advice for absent cards, card I/O errors, PIN/PUK prompts, network lock, and out-of-service states. Native MethodChannel actions open Android SIM settings, network-operator selection, APN settings, and wireless settings. Diagnostics refresh automatically when the app resumes from Settings.

These are user-mediated system-settings actions, not privileged radio or UICC writes. Direct network-selection changes, APN writes, IMS provisioning, SIM unlock, and secure-element commands remain unavailable to an ordinary app unless the OS grants the required privileged/carrier permissions. Physical card/reader faults and carrier-side suspension require service intervention.


## ICCID Mode configuration gate

The app presents the vendor-style seven-digit IMSI-prefix dialog and a Configure action. The native bridge validates the input, then returns an explicit `INTERPOSER_PROTOCOL_UNAVAILABLE` result until the exact interposer model has a verified vendor SDK/protocol and supported Android transport. No guessed APDU, subscriber-identity write, modem/NV command, or simulated activation is performed. A successful configuration must be followed by a fresh Android service-registration check; SIM READY alone is not network registration.
