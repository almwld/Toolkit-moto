# Toolkit Moto

Universal SIM Toolkit companion for Android, with optional external smart-card reader support.

## Product scope

The app is organized into three connected screens:

1. **Modes** — discover available SIM/STK capabilities and present only modes reported by the active card or system.
2. **Configuration** — collect mode-specific, validated parameters. Sensitive subscriber credentials are never requested or stored by default.
3. **Status & Diagnostics** — show card detection, Android telephony state, reader connectivity, supported operations, and verified results.

## Compatibility architecture

- Android integration: Android Telephony and SIM Toolkit APIs where exposed by the device and OS.
- External readers: USB host/OTG reader abstraction; concrete drivers are added only for documented, supported reader protocols.
- Card profiles: capability-based adapters, not assumptions based on brand names.
- Unsupported operations must be reported as unsupported; the UI must never display a successful activation unless a real response verifies it.

## Security and carrier boundaries

This project is for legitimate SIM/STK diagnostics and interoperability with cards and readers the operator is authorized to use. It does not implement carrier-lock circumvention, cloning, subscriber-identity substitution, or unauthorized writing of IMSI/authentication keys. Android apps also cannot assume direct access to the SIM electrical interface or privileged STK commands.

## Initial implementation plan

- [ ] Flutter app shell with the three connected screens
- [ ] Android platform channel for permitted telephony/STK status
- [ ] USB reader discovery abstraction
- [ ] Capability-based card/reader profile model
- [ ] Validation, operation result model, and diagnostic log
- [ ] Device compatibility matrix and tests

## Repository status

This repository is currently at the project-bootstrap stage. Hardware-specific support requires the exact reader model, protocol documentation, and tests on the target phone.
