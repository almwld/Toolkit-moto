# RS3 / SIM Interposer Compatibility Notes

## Verified behavior from the vendor tutorial

The SIMHUB RS3 tutorial describes two device-side modes:

- ICCID mode: enter and send a 20-digit ICCID value.
- TMSI mode: enter and send a 7-digit IMSI prefix; the device then opens a second GID input step, which the tutorial says may be left blank for profiles that do not require it.
- The tutorial's documented entry point is an emergency-call keypad interaction on supported iPhone models. It does not document an Android API, a USB protocol, or compatibility with Motorola handsets.

Reference: https://ecode.simhub.cn/en/tutorial/92

## What this means for Toolkit Moto

The observed dialog is not sufficient to identify the hardware protocol. The seven-digit field is a configuration input for a particular interposer firmware workflow; it is not proof that Android can write subscriber identity data or activate a SIM.

Toolkit Moto must not infer RS3 compatibility from a similar-looking menu or from a chip marking alone. No RS3 command transport, APDU sequence, firmware update protocol, or Motorola compatibility claim is currently verified for the user's external piece.

## Supported implementation boundary

Toolkit Moto can safely provide:

- Android-exposed SIM presence, SIM state, subscription, and service-registration diagnostics.
- Shortcuts to Android's supported SIM, operator-selection, and APN settings.
- SIM Toolkit visibility/status information only where the Android build exposes it.
- A clearly labelled, local UI mock/demo of the seven-digit dialog for interface testing, with no claim that it configures the interposer.
- Reader discovery only for documented reader interfaces and protocols.

It must not claim activation unless a supported device operation returns a verifiable result. It must not implement carrier-lock circumvention, subscriber-identity substitution, hidden modem/NV writes, or unauthorized changes to SIM authentication data.

## Next engineering gate

Before adding hardware-specific communication, obtain a public protocol/SDK or vendor documentation for the exact interposer model and its Android transport. Until then, report the external piece as **detected/unsupported/unknown**, not activated. Keep the Android telephony diagnostics independent from the interposer adapter so unsupported hardware cannot break the core app.
