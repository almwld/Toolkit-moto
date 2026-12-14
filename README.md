# Toolkit Moto

Android SIM diagnostics companion for a Yemen Mobile 4G/VoLTE SIM installed in the phone. The primary workflow uses the handset's internal SIM slot; no USB OTG reader is required.

## Target device and network

- Initial handset target: Motorola XT2413V (moto g play 2024).
- Operator profile: Yemen Mobile 4G LTE and VoLTE.
- The app reads only information exposed by the Android build and active subscription. LTE capability does not by itself prove that Yemen Mobile VoLTE is provisioned or enabled on this handset.

## Yemen Mobile 4G settings

Yemen Mobile's published 4G guide lists these APN values:

| Setting | Value |
| --- | --- |
| APN | `ymdata` |
| Username | `ymdata` |
| Password | `ymdata` |

If needed, enter them manually under Android Settings > Network & internet / SIMs > Access Point Names. Menu wording varies by Android build. This app does not silently change carrier APN settings.

Yemen Mobile states that customers can request VoLTE activation by sending `VoLTE` to `123` free of charge. Availability also depends on 4G coverage, a 4G-capable SIM, carrier provisioning, and handset firmware support.

## Current implementation

- Four Flutter sections: modes, configuration, diagnostics, and guided SIM recovery.
- Original Toolkit Moto SVG brand mark plus Android adaptive and legacy vector launcher icons.
- SIM visibility recovery guidance with per-slot SIM state. Independent Dual SIM Settings, IMS Settings, and APN Settings actions are provided; APN launch passes the selected active subscription and slot where Android supports those extras. The app refreshes diagnostics when returning from system settings.
- Kotlin Android telephony bridge.
- Hardware identity screen reads handset manufacturer, brand, model, board, hardware name, Android version, SDK, and radio/baseband version exposed by Android.
- Reads SIM presence/state and network service registration per active subscription where Android permits.
- Shows registered operator name/code, voice/data network types, and roaming status for each active SIM.
- Includes a dedicated Android permission center that checks the actual grant state for READ_PHONE_STATE, optional approximate location, APN-write authorization, carrier privileges, and Device Owner status.
- Requests READ_PHONE_STATE separately from optional approximate location; denying the optional location permission does not block the core SIM diagnostics.
- Uses only permissions tied to implemented features. It does not request broad file access, contacts, microphone, or unrelated privileges. Root and bootloader unlocking are not required.
- Reports carrier privileges and UICC visibility where available.
- Displays the published Yemen Mobile APN profile and VoLTE activation instructions.
- ICCID Mode accepts a seven-digit IMSI prefix, but does not alter subscriber identity or claim activation when the interposer protocol is unavailable.
- Hardware support is designed around per-device adapters; there is no assumed universal Configure command.

## Hardware adapter support

See [Hardware Adapter Registry](docs/HARDWARE_ADAPTER_REGISTRY.md). Each interposer requires its own verified identity, supported Android transport, vendor SDK or authorized protocol specification, command/response parser, and independent network-registration verification.

The app now includes a Hardware screen that reads the handset manufacturer/model and radio version from Android. The marking `ZL8322XBG3` is displayed as user-reported hardware information, not as a verified complete interposer model. The accessory manufacturer and full commercial model remain unknown: Android's ordinary telephony API cannot identify a passive SIM interposer through the internal SIM slot. Its vendor/product mapping and protocol are not yet established, so Configure remains safely disabled for it. This prevents a guessed APDU or unrelated device command from being sent.

## Configuration catalog

The Hardware screen catalogs the supported diagnostic/configuration areas: SIM/UICC/eUICC visibility, network registration and operator, data/voice network type, APN guidance, VoLTE/IMS guidance, Android SIM Toolkit (STK), and vendor-specific adapter Configure. Read-only diagnostics and user-mediated Android settings are distinguished from privileged writes. APN values are shown for manual entry; the app does not silently alter carrier settings or force radio modes.

## Android and SIM limitations

- A SIM reporting READY means the card is ready for the handset; it does not prove that the operator has registered the line.
- Android does not expose the exact network registration reject cause, all radio, IMS, UICC, or SIM application details to ordinary third-party apps.
- ICCID, IMSI, authentication keys, raw UICC files, and privileged SIM commands may require carrier privileges or system permissions.
- The app does not write subscriber identities, authentication secrets, or carrier provisioning data; it does not clone a SIM or bypass network restrictions.
- VoLTE must be verified from the carrier's provisioning and the handset's actual IMS registration state. A visible LTE icon alone is not proof of VoLTE.

## Build status

GitHub Actions generates the Android host project, restores the committed Kotlin telephony bridge, manifest, and native resources, then builds debug and release APKs split by ABI. A downloadable APK is available only after the latest workflow run succeeds and publishes its artifact. Compilation does not verify carrier provisioning or device-specific VoLTE behavior. An ordinary third-party app cannot directly toggle protected radio settings, force SIM registration, write carrier profiles, unlock a SIM, or repair physical card/reader faults; the recovery center guides the user through supported Android settings and safe physical checks.

## Development checks

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
```


## Activation Intelligence Engine

The app includes an evidence-based activation assistant that evaluates SIM readiness, cellular registration, and mobile-data state independently. It deliberately does not recommend APN changes to fix a failed cellular registration. The assistant can refresh diagnostics and open supported Android settings pages; carrier provisioning, privileged radio changes, IMS internals, and SIM identity writes remain blocked unless the OS/vendor/carrier explicitly authorizes them.

Android platform capability reporting is version-aware and reports telephony/subscription availability, settings entry points, carrier privileges, and whether the app has APN-write authorization. The app does not attempt hidden API or root workarounds.


## Permission model

Toolkit Moto is designed to operate without Root on ordinary Android devices. It requests runtime permissions separately and only when their related feature is used. READ_PHONE_STATE is the core SIM-diagnostics permission; approximate location is optional and is requested separately for additional network diagnostics where the Android release requires it. APN write access and carrier privileges are reported as system/carrier grants, not treated as runtime permissions that the app can award itself.

Device Owner is reported only when Android has actually provisioned the app in that management role. The app does not silently enable Accessibility, request broad storage access, or claim that Shizuku/shell access is Root. Protected radio, IMS, UICC, and system-file operations remain unavailable unless the OS, OEM, or carrier explicitly authorizes them.
