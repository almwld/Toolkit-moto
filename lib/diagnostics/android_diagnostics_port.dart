import 'dart:convert';

import 'package:flutter/services.dart';

enum ProbeAvailability {
  available,
  partiallyAvailable,
  permissionDenied,
  unsupportedByOsOrCarrier,
  installedNotLaunchable,
  unavailable,
}

enum AcceptanceStatus {
  passed,
  failed,
  blockedByProtocolOrOs,
  unverified,
}

class SimSubscriptionSnapshot {
  const SimSubscriptionSnapshot({
    required this.availability,
    required this.capturedAtUtc,
    required this.slotIndex,
    required this.subscriptionId,
    required this.simStateRaw,
    required this.simStateLabel,
    required this.carrierNameFromSim,
    required this.countryIsoFromSim,
    required this.targetDeviceModel,
    required this.usesUsbOtg,
    required this.notes,
    required this.slots,
  });

  final ProbeAvailability availability;
  final DateTime? capturedAtUtc;
  final int? slotIndex;
  final int? subscriptionId;
  final int? simStateRaw;
  final String? simStateLabel;
  final String? carrierNameFromSim;
  final String? countryIsoFromSim;
  final String targetDeviceModel;
  final bool usesUsbOtg;
  final String? notes;
  final List<Map<String, dynamic>> slots;

  bool get isReady => simStateLabel == 'SIM_STATE_READY';

  Map<String, dynamic> toJson() => {
        'availability': availability.name,
        'capturedAtUtc': capturedAtUtc?.toIso8601String(),
        'slotIndex': slotIndex,
        'subscriptionId': subscriptionId,
        'simStateRaw': simStateRaw,
        'simStateLabel': simStateLabel,
        'carrierNameFromSim': carrierNameFromSim,
        'countryIsoFromSim': countryIsoFromSim,
        'targetDeviceModel': targetDeviceModel,
        'usesUsbOtg': usesUsbOtg,
        'notes': notes,
        'slots': slots,
      };
}

class NetworkRegistrationSnapshot {
  const NetworkRegistrationSnapshot({
    required this.availability,
    required this.capturedAtUtc,
    required this.subscriptionId,
    required this.operatorName,
    required this.operatorNumericMccMnc,
    required this.networkCountryIso,
    required this.networkTypeRaw,
    required this.networkTypeLabel,
    required this.dataStateLabel,
    required this.serviceStateRaw,
    required this.serviceStateLabel,
    required this.isRegisteredOnNetwork,
    required this.notes,
  });

  final ProbeAvailability availability;
  final DateTime? capturedAtUtc;
  final int? subscriptionId;
  final String? operatorName;
  final String? operatorNumericMccMnc;
  final String? networkCountryIso;
  final int? networkTypeRaw;
  final String? networkTypeLabel;
  final String? dataStateLabel;
  final int? serviceStateRaw;
  final String? serviceStateLabel;
  final bool? isRegisteredOnNetwork;
  final String? notes;

  Map<String, dynamic> toJson() => {
        'availability': availability.name,
        'capturedAtUtc': capturedAtUtc?.toIso8601String(),
        'subscriptionId': subscriptionId,
        'operatorName': operatorName,
        'operatorNumericMccMnc': operatorNumericMccMnc,
        'networkCountryIso': networkCountryIso,
        'networkTypeRaw': networkTypeRaw,
        'networkTypeLabel': networkTypeLabel,
        'dataStateLabel': dataStateLabel,
        'serviceStateRaw': serviceStateRaw,
        'serviceStateLabel': serviceStateLabel,
        'isRegisteredOnNetwork': isRegisteredOnNetwork,
        'notes': notes,
      };
}

class StkAvailabilitySnapshot {
  const StkAvailabilitySnapshot({
    required this.availability,
    required this.capturedAtUtc,
    required this.stkPackageName,
    required this.isPackageInstalled,
    required this.isLaunchableOrExposed,
    required this.notes,
  });

  final ProbeAvailability availability;
  final DateTime? capturedAtUtc;
  final String stkPackageName;
  final bool? isPackageInstalled;
  final bool? isLaunchableOrExposed;
  final String? notes;

  Map<String, dynamic> toJson() => {
        'availability': availability.name,
        'capturedAtUtc': capturedAtUtc?.toIso8601String(),
        'stkPackageName': stkPackageName,
        'isPackageInstalled': isPackageInstalled,
        'isLaunchableOrExposed': isLaunchableOrExposed,
        'notes': notes,
      };
}

class AcceptanceCriterion {
  const AcceptanceCriterion({
    required this.id,
    required this.title,
    required this.status,
    required this.evidence,
  });

  final String id;
  final String title;
  final AcceptanceStatus status;
  final String evidence;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'status': status.name,
        'evidence': evidence,
      };
}

class DiagnosticReport {
  const DiagnosticReport({
    required this.generatedAtUtc,
    required this.sim,
    required this.network,
    required this.stk,
    required this.criteria,
  });

  final DateTime generatedAtUtc;
  final SimSubscriptionSnapshot sim;
  final NetworkRegistrationSnapshot network;
  final StkAvailabilitySnapshot stk;
  final List<AcceptanceCriterion> criteria;

  Map<String, dynamic> toJson() => {
        'generatedAtUtc': generatedAtUtc.toIso8601String(),
        'target': 'Motorola XT2413V',
        'sim': sim.toJson(),
        'network': network.toJson(),
        'stk': stk.toJson(),
        'acceptanceCriteria': criteria.map((item) => item.toJson()).toList(),
        'provisioning': {
          'status': 'BLOCKED_BY_PROTOCOL_OR_OS',
          'adapterMarking': 'ZL8322XBG3',
          'protocolVerified': false,
          'commandsSent': false,
          'reason': 'لا يوجد بروتوكول أو مسار اتصال موثق للقطعة.',
        },
      };

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());
}

abstract interface class SimDiagnosticsPort {
  Future<SimSubscriptionSnapshot> probeSimSubscription({
    int? preferredSlotIndex,
  });

  Future<NetworkRegistrationSnapshot> probeNetworkRegistration({
    int? subscriptionId,
  });

  Future<StkAvailabilitySnapshot> probeStkAvailability();

  Future<DiagnosticReport> runFullDiagnostics({
    int? preferredSlotIndex,
  });
}

class AndroidMethodChannelDiagnosticsPort implements SimDiagnosticsPort {
  AndroidMethodChannelDiagnosticsPort({
    MethodChannel? channel,
  }) : _channel = channel ??
            const MethodChannel('com.almwld.toolkit_moto/diagnostics');

  final MethodChannel _channel;

  @override
  Future<SimSubscriptionSnapshot> probeSimSubscription({
    int? preferredSlotIndex,
  }) async {
    final raw = await _channel.invokeMapMethod<String, dynamic>(
      'probeSimSubscription',
      {'preferredSlotIndex': preferredSlotIndex},
    );
    final map = raw ?? const <String, dynamic>{};
    return SimSubscriptionSnapshot(
      availability: _parseAvailability(map['availability']?.toString()),
      capturedAtUtc: _parseDate(map['capturedAtUtc']),
      slotIndex: _asInt(map['slotIndex']),
      subscriptionId: _asInt(map['subscriptionId']),
      simStateRaw: _asInt(map['simStateRaw']),
      simStateLabel: map['simStateLabel']?.toString(),
      carrierNameFromSim: map['carrierNameFromSim']?.toString(),
      countryIsoFromSim: map['countryIsoFromSim']?.toString(),
      targetDeviceModel: map['targetDeviceModel']?.toString() ?? 'غير متاح',
      usesUsbOtg: map['usesUsbOtg'] == true,
      notes: map['notes']?.toString(),
      slots: _mapList(map['slots']),
    );
  }

  @override
  Future<NetworkRegistrationSnapshot> probeNetworkRegistration({
    int? subscriptionId,
  }) async {
    final raw = await _channel.invokeMapMethod<String, dynamic>(
      'probeNetworkRegistration',
      {'subscriptionId': subscriptionId},
    );
    final map = raw ?? const <String, dynamic>{};
    return NetworkRegistrationSnapshot(
      availability: _parseAvailability(map['availability']?.toString()),
      capturedAtUtc: _parseDate(map['capturedAtUtc']),
      subscriptionId: _asInt(map['subscriptionId']),
      operatorName: map['operatorName']?.toString(),
      operatorNumericMccMnc: map['operatorNumericMccMnc']?.toString(),
      networkCountryIso: map['networkCountryIso']?.toString(),
      networkTypeRaw: _asInt(map['networkTypeRaw']),
      networkTypeLabel: map['networkTypeLabel']?.toString(),
      dataStateLabel: map['dataStateLabel']?.toString(),
      serviceStateRaw: _asInt(map['serviceStateRaw']),
      serviceStateLabel: map['serviceStateLabel']?.toString(),
      isRegisteredOnNetwork:
          map['isRegisteredOnNetwork'] is bool ? map['isRegisteredOnNetwork'] as bool : null,
      notes: map['notes']?.toString(),
    );
  }

  @override
  Future<StkAvailabilitySnapshot> probeStkAvailability() async {
    final raw = await _channel.invokeMapMethod<String, dynamic>(
      'probeStkAvailability',
    );
    final map = raw ?? const <String, dynamic>{};
    return StkAvailabilitySnapshot(
      availability: _parseAvailability(map['availability']?.toString()),
      capturedAtUtc: _parseDate(map['capturedAtUtc']),
      stkPackageName: map['stkPackageName']?.toString() ?? 'com.android.stk',
      isPackageInstalled: map['isPackageInstalled'] is bool
          ? map['isPackageInstalled'] as bool
          : null,
      isLaunchableOrExposed: map['isLaunchableOrExposed'] is bool
          ? map['isLaunchableOrExposed'] as bool
          : null,
      notes: map['notes']?.toString(),
    );
  }

  @override
  Future<DiagnosticReport> runFullDiagnostics({
    int? preferredSlotIndex,
  }) async {
    // These are read-only probes. No provisioning method is called here.
    final sim = await probeSimSubscription(
      preferredSlotIndex: preferredSlotIndex,
    );
    final network = await probeNetworkRegistration(
      subscriptionId: sim.subscriptionId,
    );
    final stk = await probeStkAvailability();
    final criteria = <AcceptanceCriterion>[
      AcceptanceCriterion(
        id: 'sim',
        title: 'اكتشاف الشريحة وجاهزيتها',
        status: sim.availability == ProbeAvailability.permissionDenied
            ? AcceptanceStatus.blockedByProtocolOrOs
            : sim.availability != ProbeAvailability.available &&
                    sim.availability != ProbeAvailability.partiallyAvailable
                ? AcceptanceStatus.unverified
                : sim.isReady
                    ? AcceptanceStatus.passed
                    : sim.simStateLabel == 'SIM_STATE_UNKNOWN'
                        ? AcceptanceStatus.unverified
                        : AcceptanceStatus.failed,
        evidence: sim.simStateLabel ?? sim.notes ?? 'لا توجد قراءة مؤكدة.',
      ),
      AcceptanceCriterion(
        id: 'network',
        title: 'التسجيل الفعلي على الشبكة',
        status: network.isRegisteredOnNetwork == true
            ? AcceptanceStatus.passed
            : network.availability == ProbeAvailability.permissionDenied
                ? AcceptanceStatus.blockedByProtocolOrOs
                : network.isRegisteredOnNetwork == false
                    ? AcceptanceStatus.failed
                    : AcceptanceStatus.unverified,
        evidence: network.serviceStateLabel ?? network.notes ?? 'لا توجد قراءة مؤكدة.',
      ),
      const AcceptanceCriterion(
        id: 'provisioning',
        title: 'تهيئة القطعة الوسيطة',
        status: AcceptanceStatus.blockedByProtocolOrOs,
        evidence: 'لم يتم إثبات بروتوكول ZL8322XBG3 أو وسيلة الاتصال؛ لم تُرسل أوامر.',
      ),
      AcceptanceCriterion(
        id: 'stk',
        title: 'توفر واجهة SIM Toolkit',
        status: stk.isPackageInstalled == false
            ? AcceptanceStatus.blockedByProtocolOrOs
            : AcceptanceStatus.unverified,
        evidence: stk.notes ?? 'وجود الحزمة لا يثبت ظهور قائمة STK من الشريحة.',
      ),
      const AcceptanceCriterion(
        id: 'adapter_identity',
        title: 'تحديد هوية القطعة التجارية',
        status: AcceptanceStatus.unverified,
        evidence: 'ZL8322XBG3 علامة أبلغ عنها المستخدم وليست طرازاً تجارياً مؤكداً.',
      ),
    ];
    return DiagnosticReport(
      generatedAtUtc: DateTime.now().toUtc(),
      sim: sim,
      network: network,
      stk: stk,
      criteria: criteria,
    );
  }

  static ProbeAvailability _parseAvailability(String? value) {
    switch (value) {
      case 'available':
        return ProbeAvailability.available;
      case 'partiallyAvailable':
        return ProbeAvailability.partiallyAvailable;
      case 'permissionDenied':
        return ProbeAvailability.permissionDenied;
      case 'unsupportedByOsOrCarrier':
        return ProbeAvailability.unsupportedByOsOrCarrier;
      case 'installedNotLaunchable':
        return ProbeAvailability.installedNotLaunchable;
      default:
        return ProbeAvailability.unavailable;
    }
  }

  static DateTime? _parseDate(dynamic value) =>
      value is String ? DateTime.tryParse(value)?.toUtc() : null;

  static int? _asInt(dynamic value) =>
      value is int ? value : int.tryParse(value?.toString() ?? '');

  static List<Map<String, dynamic>> _mapList(dynamic value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }
}
