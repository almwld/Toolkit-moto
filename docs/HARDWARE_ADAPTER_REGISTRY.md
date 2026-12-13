# Hardware adapter registry and command execution

## Goal

Toolkit Moto supports multiple SIM interposer/eSIM adapter families through a per-device adapter registry. There is deliberately no universal Configure command: each adapter owns its transport, protocol framing, command encoding, response parser, and supported capabilities.

## Device identification

Identification is evidence-based and must not infer a protocol from a printed chip marking alone.

| Reported marking / model | Identification state | Configure state | Required evidence |
| --- | --- | --- | --- |
| ZL8322XBG3 | User-reported marking; manufacturer/model mapping not verified | Disabled | Vendor identity, hardware revision, vendor SDK or protocol specification, transport details, and a known-good request/response trace |

A marking can identify a controller IC rather than the complete interposer product. Toolkit Moto must not claim that the adapter is supported until the complete board/model and revision are established.

## Adapter contract

Each supported adapter implementation must provide:

1. A stable vendor + product + hardware-revision identity.
2. A documented transport available to this app on the target phone. The current product path is the handset's internal SIM slot; USB OTG is not assumed.
3. A vendor SDK or authorized protocol specification, including command parameters and response/error codes.
4. Input validation and capability checks before any write/configuration operation.
5. A real response parser. A successful Android method call or successful byte write is not proof that the adapter accepted the configuration.
6. A post-configuration verification step that refreshes Android SIM/service state and reports network registration separately.
7. Safe failure behavior: unsupported, inaccessible, timeout, malformed response, rejected command, and verification-not-confirmed are distinct outcomes.

Suggested lifecycle:

`DISCOVERED -> IDENTIFIED -> TRANSPORT_READY -> PROTOCOL_VERIFIED -> CONFIGURING -> DEVICE_ACKNOWLEDGED -> NETWORK_VERIFIED`

The app must stop at the appropriate state when evidence or permissions are missing. It must never jump to `NETWORK_VERIFIED` based only on a local UI event.

## Android access boundaries

- Android's SIM Toolkit (STK) is normally managed by the platform and the SIM Toolkit application. A third-party app cannot simply impersonate the original STK application.
- Raw UICC/APDU access is restricted and depends on Android version, carrier privileges, system/OEM integration, and the actual hardware route.
- TelephonyManager diagnostics can report Android-exposed SIM and service state; they do not grant a raw command channel to the card.
- A MethodChannel is only an app-to-native-code bridge. It is not itself a modem, UICC, APDU, or interposer transport.
- No IMSI, ICCID, IMEI, Ki, OPc, authentication data, modem NV data, or carrier-lock state may be rewritten by this feature.

## Configure result semantics

The native bridge must return a typed result with at least:

- `UNSUPPORTED_DEVICE`
- `DEVICE_IDENTITY_UNVERIFIED`
- `TRANSPORT_UNAVAILABLE`
- `PROTOCOL_NOT_VERIFIED`
- `PERMISSION_DENIED`
- `INVALID_INPUT`
- `DEVICE_REJECTED`
- `DEVICE_ACKNOWLEDGED`
- `NETWORK_REGISTRATION_NOT_CONFIRMED`
- `NETWORK_VERIFIED`

Only `NETWORK_VERIFIED` may be presented as full success, and it requires a fresh independent service-registration read after the adapter acknowledges the command.

## Adding another device

Add a registry entry only after collecting its exact commercial model, hardware revision, controller marking, transport, vendor documentation/SDK, and a reproducible authorized request/response trace. Implement and test that device's adapter independently. Do not reuse another manufacturer's command set based on visual similarity or a shared chip family.
