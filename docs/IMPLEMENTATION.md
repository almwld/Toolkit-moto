# Implementation notes

## Current increment

The Flutter shell contains three connected destinations: Modes, Configuration, and Diagnostics. Selecting a mode opens its configuration page; local validation advances to diagnostics. The current SIM and reader indicators are explicitly demo placeholders.

## Android integration work

Implement a Kotlin platform-channel plugin in a generated Flutter Android host:

- Read only public/permission-authorized telephony state (SIM state, slot count, network registration where available).
- Do not claim access to raw SIM APDUs or privileged STK commands from an ordinary third-party app.
- Handle runtime permissions and Android-version differences; gracefully report unavailable APIs.
- Never infer carrier unlock state from SIM presence alone.

## External reader work

Start with USB device enumeration and reader identification. Add a PC/SC or vendor-specific transport only after the exact reader chipset, USB interface, command set, and licensing are known. Keep transport separate from card profiles.

## Card profile contract

A profile must declare:
- stable profile identifier and version;
- supported transport(s);
- supported read-only capabilities;
- required permissions and hardware;
- explicit unsupported operations.

Unknown cards remain in generic diagnostic mode. Do not send guessed commands.

## Subscriber identity safety

No UI or service in this baseline writes IMSI, Ki, OPc, or other authentication material, clones subscriber identity, or bypasses carrier restrictions. Test only with authorized lab cards and non-production data.

## Verification checklist

- Flutter format and analyze
- Widget tests for navigation and validation
- Android build on the target SDK
- Test SIM present/absent and dual-SIM devices
- USB reader attach/detach and unsupported-reader handling
- Confirm diagnostics never report success without a verified device response
