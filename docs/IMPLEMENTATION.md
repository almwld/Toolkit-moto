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

This branch started without a generated Android host project. The Kotlin bridge and manifest are committed as integration sources, but the Flutter Android Gradle host and wrapper still need to be generated with Flutter tooling before APK compilation. The CI workflow currently validates Dart source and widget tests only; it does not claim an Android APK build.


## LTE / VoLTE verification

The bridge reports Android's current data network type (for example LTE/4G or NR/5G) separately from service registration. This is not equivalent to IMS registration and must not be displayed as proof that VoLTE is active. IMS status is not queried because access is carrier/system privileged on many Android builds. Confirm VoLTE with the operator and the handset's supported IMS configuration.

## Android build pipeline

GitHub Actions generates the standard Flutter Android host during CI, restores the committed Kotlin bridge and manifest, then builds split-ABI debug and release APKs. APKs are uploaded as the `toolkit-moto-android-apks` workflow artifact. A successful CI build confirms compilation, not device-specific carrier provisioning or live VoLTE behavior.
