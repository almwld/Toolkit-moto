import 'package:flutter/widgets.dart' show Directionality, TextDirection;
import 'package:flutter_test/flutter_test.dart';
import 'package:toolkit_moto/main.dart';

void main() {
  testWidgets('shows all four application sections', (tester) async {
    await tester.pumpWidget(const ToolkitMotoApp());

    expect(find.text('الأوضاع'), findsOneWidget);
    expect(find.text('التهيئة'), findsOneWidget);
    expect(find.text('التشخيص'), findsOneWidget);
    expect(find.text('إصلاح الشريحة'), findsOneWidget);
    expect(find.text('أوضاع الشريحة'), findsOneWidget);
    expect(find.text('تسجيل IMS / VoLTE'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('Toolkit Moto'))), TextDirection.rtl);
  });

  testWidgets('opens guided SIM recovery center', (tester) async {
    await tester.pumpWidget(const ToolkitMotoApp());
    await tester.tap(find.text('إصلاح الشريحة'));
    await tester.pumpAndSettle();

    expect(find.text('مركز إصلاح ظهور الشريحة'), findsOneWidget);
    expect(find.text('فتح إعدادات شرائح SIM'), findsOneWidget);
    expect(find.text('فتح اختيار مشغل الشبكة'), findsOneWidget);
    expect(find.text('فتح إعدادات APN'), findsOneWidget);
  });

  testWidgets('opens a selected mode configuration', (tester) async {
    await tester.pumpWidget(const ToolkitMotoApp());

    await tester.tap(find.text('تسجيل الشبكة').first);
    await tester.pumpAndSettle();

    expect(find.text('تفاصيل تسجيل الشبكة'), findsOneWidget);
    expect(find.text('التسجيل على الشبكة'), findsOneWidget);
    expect(find.text('قراءة الشريحة من الهاتف'), findsOneWidget);
  });
}

