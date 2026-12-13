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

- Three Flutter screens: modes, configuration, and diagnostics.
- Original Toolkit Moto SVG brand mark plus Android adaptive and legacy vector launcher icons.
- Kotlin Android telephony bridge.
- Reads SIM presence/state and network service registration where Android permits.
- Reports carrier privileges and UICC visibility where available.
- Displays the published Yemen Mobile APN profile and VoLTE activation instructions.

## Android and SIM limitations

- A SIM reporting READY means the card is ready for the handset; it does not prove that the operator has registered the line.
- Android does not expose all radio, IMS, UICC, or SIM application details to ordinary third-party apps.
- ICCID, IMSI, authentication keys, raw UICC files, and privileged SIM commands may require carrier privileges or system permissions.
- The app does not write subscriber identities, authentication secrets, or carrier provisioning data; it does not clone a SIM or bypass network restrictions.
- VoLTE must be verified from the carrier's provisioning and the handset's actual IMS registration state. A visible LTE icon alone is not proof of VoLTE.

## Build status

GitHub Actions generates the Android host project, restores the committed Kotlin telephony bridge, manifest, and custom launcher resources, then builds debug and release APKs split by ABI. A downloadable APK is available only after the latest workflow run succeeds and publishes its artifact. Compilation does not verify carrier provisioning or device-specific VoLTE behavior.

## Development checks

```bash
flutter pub get
dart format lib test
flutter analyze
flutter test
```
