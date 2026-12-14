import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toolkit_moto/main.dart';

const _telephonyChannel = MethodChannel('com.toolkitmoto/telephony');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    _telephonyChannel.setMockMethodCallHandler((call) async {
      switch (call.method) {
        case 'getSimDiagnostics':
          return <String, dynamic>{
            'available': true,
            'simPresent': true,
            'simState': 'جاهزة',
            'serviceState': 'مسجل على الشبكة',
            'dataNetworkType': 'LTE',
            'carrier': 'Test carrier',
            'slot': 0,
            'permissionGranted': true,
            'carrierPrivileges': false,
            'uiccCardsCount': 1,
            'euiccPresent': false,
            'uiccInfoAccess': 'غير متاح',
            'simSlots': <Map<String, dynamic>>[],
            'subscriptions': <Map<String, dynamic>>[],
          };
        case 'getPermissionInventory':
          return <String, dynamic>{
            'phoneStateGranted': true,
            'coarseLocationGranted': false,
            'apnWriteGranted': false,
            'carrierPrivileges': false,
            'deviceOwner': false,
            'hasTelephony': true,
            'rootRequired': false,
          };
        case 'requestNetworkDiagnosticsPermission':
          return true;
        case 'openAppDetailsSettings':
          return true;
        case 'getDeviceIdentity':
          return <String, dynamic>{
            'manufacturer': 'Motorola',
            'model': 'XT2413V',
            'brand': 'motorola',
            'device': 'test',
            'board': 'test',
            'hardware': 'test',
            'radioVersion': 'test',
            'androidVersion': '14',
            'sdk': 34,
          };
        case 'requestPhoneStatePermission':
          return true;
        default:
          return null;
      }
    });
  });

  tearDown(() {
    _telephonyChannel.setMockMethodCallHandler(null);
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(const ToolkitMotoApp());
    await tester.pumpAndSettle();
  }

  testWidgets('shows the four main application sections', (tester) async {
    await pumpApp(tester);

    expect(find.text('الأوضاع'), findsOneWidget);
    expect(find.text('التهيئة'), findsOneWidget);
    expect(find.text('التشخيص'), findsOneWidget);
    expect(find.text('إصلاح الشريحة'), findsOneWidget);
    expect(find.text('أوضاع الشريحة'), findsOneWidget);

    await tester.tap(find.text('التشخيص'));
    await tester.pumpAndSettle();
    expect(find.text('تسجيل IMS / VoLTE'), findsOneWidget);
  });

  testWidgets('opens guided SIM recovery center', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.text('إصلاح الشريحة'));
    await tester.pumpAndSettle();

    expect(find.text('مركز إصلاح ظهور الشريحة'), findsOneWidget);

    for (final label in [
      'Dual SIM Settings',
      'IMS Settings',
      'APN Settings',
      'فتح اختيار مشغل الشبكة',
    ]) {
      final action = find.text(label);
      await tester.scrollUntilVisible(
        action,
        240,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('repair-page-list')),
          matching: find.byType(Scrollable),
        ),
      );
      expect(action, findsOneWidget);
    }
  });

  testWidgets('opens a selected mode configuration', (tester) async {
    await pumpApp(tester);

    final mode = find.text('تسجيل الشبكة').first;
    await tester.scrollUntilVisible(mode, 250);
    await tester.tap(mode);
    await tester.pumpAndSettle();

    expect(find.text('تفاصيل تسجيل الشبكة'), findsOneWidget);
    expect(find.text('التسجيل على الشبكة'), findsOneWidget);
    expect(find.text('قراءة الشريحة من الهاتف'), findsOneWidget);
  });

  testWidgets('ICCID Mode opens the seven-digit IMSI prompt', (tester) async {
    await pumpApp(tester);

    final iccidMode = find.text('ICCID Mode');
    await tester.scrollUntilVisible(iccidMode, 300);
    await tester.tap(iccidMode);
    await tester.pumpAndSettle();

    expect(find.text('Input 7 digits IMSI'), findsOneWidget);
    expect(find.text('موافق'), findsOneWidget);
    expect(find.text('إلغاء'), findsOneWidget);
  });
}
