# Implementation notes

## Product direction

The primary target is the physical SIM installed in the Android handset. USB OTG and external smart-card readers are out of scope for the current product path.

## Hardware identity screen

The native `getDeviceIdentity` method returns only Android-exposed handset fields: manufacturer, brand, model, device codename, product, board, hardware, radio/baseband version, Android release, and SDK level. These values identify the handset and its modem software; they do not identify an external/passive SIM interposer.

The Hardware screen lists SIM/UICC/eUICC, network registration, operator, APN, network-mode/VoLTE, STK, and adapter Configure categories with their access boundaries. The user-reported marking `ZL8322XBG3` is shown as unverified. Manufacturer and full commercial product model are explicitly shown as unknown rather than fabricated. Identifying that accessory requires a vendor-provided ID/SDK, an exposed USB/Bluetooth identity, or verified physical/product documentation.

## Official Android permission model

The Permission Center uses the native MethodChannel methods `getPermissionInventory`, `requestPhoneStatePermission`, and `requestNetworkDiagnosticsPermission`.

- `READ_PHONE_STATE` is requested on its own as the core SIM diagnostics permission.
- `ACCESS_COARSE_LOCATION` is optional and requested separately. Denying it does not make the core phone-state permission appear denied.
- APN write access and carrier privileges are inspected as system/carrier grants; declaring a manifest permission does not grant them.
- Device Owner is displayed only when Android reports that the app is already provisioned as device owner.
- Root and bootloader unlocking are not required for the standard feature set. No arbitrary shell or hidden-API fallback is used.

Only permissions tied to an implemented feature should be requested. Broad storage, contacts, microphone, notification, and Accessibility permissions are not requested without a concrete feature and user-facing explanation.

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

## ICCID Mode and hardware commands

The Flutter screen accepts exactly seven numeric characters as the IMSI prefix and invokes the native `configureIccidMode` method. The native method currently validates the input and returns `INTERPOSER_PROTOCOL_UNAVAILABLE`. It does not send a command and does not report success. This is intentional until a verified adapter implementation is available.

A MethodChannel only connects Flutter to Kotlin; it does not provide a transport to the modem, UICC, or interposer. Android STK handling is platform-owned in normal configurations. Raw APDU/UICC access and carrier configuration are restricted and may require carrier privileges, OEM/system integration, or a vendor-supported interface.

## Multi-device adapter architecture

Toolkit Moto uses a per-device adapter model, not a universal command string. Every supported interposer must have:
- Verified manufacturer, commercial model, and hardware revision.
- A transport that is actually reachable on the target phone.
- Vendor SDK or authorized protocol documentation.
- Device-specific command encoding, response parsing, and error mapping.
- Input/capability validation and independent post-command verification.

The reported marking `ZL8322XBG3` is recorded in [HARDWARE_ADAPTER_REGISTRY.md](HARDWARE_ADAPTER_REGISTRY.md) as unverified. It may identify a controller IC rather than the complete interposer. No protocol is inferred from the marking, and Configure remains blocked until the exact board/model and protocol are established.

For supported devices, the lifecycle is: discovered, identified, transport ready, protocol verified, configuring, device acknowledged, and independently network verified. A successful byte write or Android method call is not sufficient to claim configuration success.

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

The Flutter app exposes a guided recovery section with per-logical-slot card presence/state, safe troubleshooting advice for absent cards, card I/O errors, PIN/PUK prompts, network lock, and out-of-service states. Native MethodChannel actions expose three independent controls: Dual SIM Settings first tries the Android SIM settings action and falls back to wireless settings; IMS Settings tries the SIM preferences page (where Motorola may expose VoLTE/4G Calling) and falls back to wireless settings; APN Settings passes the selected active subscription ID and, on Android 11+, its SIM slot index. Android may ignore subscription extras on some OEM builds, so the APN screen's exact SIM targeting must be verified on-device. Diagnostics refresh automatically when the app resumes from Settings.

These are user-mediated system-settings actions, not privileged radio or UICC writes. Direct network-selection changes, APN writes, IMS provisioning, SIM unlock, and secure-element commands remain unavailable to an ordinary app unless the OS grants the required privileged/carrier permissions. Physical card/reader faults and carrier-side suspension require service intervention.


## Activation intelligence and Android platform capabilities

`ActivationIntelligenceEngine` evaluates read-only Android evidence in this order: permission and SIM availability, SIM lock state, radio/service registration, then mobile-data connectivity. APN guidance is shown only after cellular registration is confirmed. Each finding carries explicit next actions; the UI routes permitted actions to Android settings or a fresh diagnostic run.

`getPlatformCapabilities` reports Android release/API level, telephony and subscription-service availability, carrier privileges, APN-write authorization, and available settings entry points. It reports privileged radio/IMS/SIM-identity operations as unavailable to an ordinary app rather than attempting hidden APIs. Actual repair coverage varies by Android release, OEM firmware, SIM carrier privileges, and carrier provisioning.


### Root and system-file access boundary

The requestRootAccessStatus method is invoked only after the user presses the privilege-check button. It asks an existing su manager to authorize the harmless id identity check and separately reads Device Owner status. It does not accept shell commands, arbitrary paths, or file contents from Flutter. It does not install root, change bootloader state, or modify system partitions. Future file operations must use an explicit allowlist, user confirmation, backups, integrity checks, and a rollback path.
