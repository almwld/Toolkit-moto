import 'package:flutter_test/flutter_test.dart';
import 'package:toolkit_moto/activation/activation_intelligence_engine.dart';

void main() {
  const engine = ActivationIntelligenceEngine();

  test('does not recommend APN when SIM is not registered', () {
    final result = engine.assess(
      diagnosticsAvailable: true,
      phonePermissionGranted: true,
      simPresent: true,
      simState: 'SIM_STATE_READY',
      serviceState: 'خارج الخدمة / غير مسجل',
      dataNetworkType: 'IWLAN',
      dataState: 'DISCONNECTED',
      carrier: 'Carrier',
      hasActiveSubscription: true,
    );

    expect(result.findings.single.code, 'NETWORK_NOT_REGISTERED');
    expect(
      result.findings.single.actions,
      isNot(contains(RepairAction.inspectApnSettings)),
    );
  });

  test('recommends APN only after network registration', () {
    final result = engine.assess(
      diagnosticsAvailable: true,
      phonePermissionGranted: true,
      simPresent: true,
      simState: 'SIM_STATE_READY',
      serviceState: 'مسجل على الشبكة',
      dataNetworkType: 'LTE',
      dataState: 'DISCONNECTED',
      carrier: 'Carrier',
      hasActiveSubscription: true,
    );

    expect(result.findings.map((finding) => finding.code),
        contains('MOBILE_DATA_DISCONNECTED'));
    expect(result.findings.last.actions,
        contains(RepairAction.inspectApnSettings));
  });

  test('does not treat an unknown SIM state as an absent card', () {
    final result = engine.assess(
      diagnosticsAvailable: true,
      phonePermissionGranted: true,
      simPresent: null,
      simState: 'SIM_STATE_UNKNOWN',
      serviceState: 'مسجل على الشبكة',
      dataNetworkType: 'LTE',
      dataState: 'CONNECTED',
      carrier: 'Carrier',
      hasActiveSubscription: true,
    );

    expect(result.findings.map((finding) => finding.code),
        contains('NETWORK_REGISTERED'));
    expect(result.findings.map((finding) => finding.code),
        isNot(contains('SIM_NOT_DETECTED')));
  });

  test('requires permission before diagnosing', () {
    final result = engine.assess(
      diagnosticsAvailable: false,
      phonePermissionGranted: false,
      simPresent: false,
      simState: 'UNKNOWN',
      serviceState: 'UNKNOWN',
      dataNetworkType: 'UNKNOWN',
      dataState: 'UNKNOWN',
      carrier: '',
      hasActiveSubscription: false,
    );

    expect(result.findings.single.code, 'PHONE_PERMISSION_REQUIRED');
  });
}
