enum ActivationSeverity { success, info, warning, critical }

enum RepairAction {
  grantPhonePermission,
  inspectSimSettings,
  inspectNetworkSettings,
  inspectApnSettings,
  retryDiagnostics,
  contactCarrier,
  serviceCenter,
}

class ActivationFinding {
  const ActivationFinding({
    required this.code,
    required this.title,
    required this.detail,
    required this.severity,
    required this.actions,
  });

  final String code;
  final String title;
  final String detail;
  final ActivationSeverity severity;
  final List<RepairAction> actions;
}

class ActivationAssessment {
  const ActivationAssessment({
    required this.createdAt,
    required this.headline,
    required this.findings,
    required this.automaticActions,
  });

  final DateTime createdAt;
  final String headline;
  final List<ActivationFinding> findings;

  /// Only safe, non-destructive operations that the app can perform itself.
  final List<String> automaticActions;

  bool get needsAttention =>
      findings.any((finding) =>
          finding.severity == ActivationSeverity.warning ||
          finding.severity == ActivationSeverity.critical);
}

/// Deterministic, evidence-based diagnosis. It never claims that changing APN
/// can fix cellular registration, and it never writes SIM/modem identity.
class ActivationIntelligenceEngine {
  const ActivationIntelligenceEngine();

  ActivationAssessment assess({
    required bool diagnosticsAvailable,
    required bool phonePermissionGranted,
    required bool? simPresent,
    required String simState,
    required String serviceState,
    required String dataNetworkType,
    required String dataState,
    required String carrier,
    required bool hasActiveSubscription,
  }) {
    final findings = <ActivationFinding>[];

    if (!diagnosticsAvailable || !phonePermissionGranted) {
      findings.add(const ActivationFinding(
        code: 'PHONE_PERMISSION_REQUIRED',
        title: 'يلزم استكمال صلاحيات التشخيص',
        detail: 'لا يمكن الحكم على حالة التفعيل قبل قراءة حالة SIM والشبكة من Android.',
        severity: ActivationSeverity.warning,
        actions: [RepairAction.grantPhonePermission, RepairAction.retryDiagnostics],
      ));
      return _assessment(findings, 'التشخيص غير مكتمل؛ امنح الإذن ثم أعد الفحص.');
    }

    if (simPresent == false || simState.toUpperCase().contains('ABSENT') ||
        simState.contains('غير موجود')) {
      findings.add(const ActivationFinding(
        code: 'SIM_NOT_DETECTED',
        title: 'الهاتف لا يكتشف الشريحة',
        detail: 'افحص تركيب الشريحة ودرج SIM والمنفذ، ثم أعد القراءة. لا يمكن إصلاح غياب البطاقة بتغيير APN.',
        severity: ActivationSeverity.critical,
        actions: [RepairAction.inspectSimSettings, RepairAction.retryDiagnostics],
      ));
      return _assessment(findings, 'تم تحديد مشكلة اكتشاف الشريحة.');
    }

    if (simState.contains('PIN') || simState.contains('PUK')) {
      findings.add(ActivationFinding(
        code: 'SIM_LOCKED',
        title: 'الشريحة تطلب رمز حماية',
        detail: 'أدخل PIN أو PUK الصحيح من شركة الاتصالات. لا تخمّن الرموز حتى لا تُقفل الشريحة.',
        severity: ActivationSeverity.critical,
        actions: const [RepairAction.contactCarrier],
      ));
      return _assessment(findings, 'الشريحة تحتاج فتحاً من مالكها أو المشغّل.');
    }

    final service = serviceState.toLowerCase();
    final registered =
        (service.contains('مسجل على الشبكة') &&
            !service.contains('غير مسجل') &&
            !service.contains('خارج الخدمة')) ||
        service.contains('in service') ||
        service.contains('in_service') ||
        service.contains('state_in_service');
    final radioOff = service.contains('متوقف') ||
        service.contains('power_off');

    if (radioOff) {
      findings.add(const ActivationFinding(
        code: 'RADIO_POWERED_OFF',
        title: 'راديو الهاتف متوقف',
        detail: 'افحص وضع الطيران وحالة تشغيل الشبكة من إعدادات Android، ثم أعد التشخيص.',
        severity: ActivationSeverity.warning,
        actions: [RepairAction.inspectNetworkSettings, RepairAction.retryDiagnostics],
      ));
      return _assessment(findings, 'تم تحديد أن راديو الهاتف متوقف.');
    }

    if (!registered) {
      findings.add(ActivationFinding(
        code: 'NETWORK_NOT_REGISTERED',
        title: 'الشريحة مقروءة لكن غير مسجلة على الشبكة',
        detail: 'المشغّل: ${carrier.isEmpty ? 'غير معروف' : carrier}. افحص التغطية وحالة الخط وتوافق الشبكة، ثم جرّب اختيار المشغّل من إعدادات النظام. APN لا يصلح رفض التسجيل الخلوي.',
        severity: ActivationSeverity.critical,
        actions: const [
          RepairAction.inspectNetworkSettings,
          RepairAction.contactCarrier,
          RepairAction.serviceCenter,
        ],
      ));
      return _assessment(findings, 'تم تحديد فشل تسجيل الشبكة؛ لا تغيّر APN كحل لهذه المشكلة.');
    }

    findings.add(const ActivationFinding(
      code: 'NETWORK_REGISTERED',
      title: 'الهاتف مسجل على الشبكة',
      detail: 'تسجيل الشبكة ناجح. يمكن الآن فحص اتصال البيانات وإعداد APN بصورة منفصلة.',
      severity: ActivationSeverity.success,
      actions: [RepairAction.retryDiagnostics],
    ));

    final disconnected = dataState.toLowerCase().contains('disconnect') ||
        dataState.contains('غير متصل') ||
        dataState.contains('منفصل');
    if (disconnected) {
      findings.add(ActivationFinding(
        code: 'MOBILE_DATA_DISCONNECTED',
        title: 'تسجيل الشبكة ناجح لكن البيانات غير متصلة',
        detail: 'نوع شبكة البيانات: ${dataNetworkType.isEmpty ? 'غير معروف' : dataNetworkType}. افحص تفعيل بيانات الهاتف والباقة وAPN للشريحة النشطة.',
        severity: ActivationSeverity.warning,
        actions: const [RepairAction.inspectApnSettings, RepairAction.contactCarrier],
      ));
    }

    if (!hasActiveSubscription) {
      findings.add(const ActivationFinding(
        code: 'NO_ACTIVE_SUBSCRIPTION',
        title: 'لا يوجد اشتراك نشط محدد',
        detail: 'تعذر ربط إعدادات البيانات بشريحة نشطة؛ أعد فحص SIM أو اختر الشريحة من إعدادات النظام.',
        severity: ActivationSeverity.warning,
        actions: [RepairAction.inspectSimSettings, RepairAction.retryDiagnostics],
      ));
    }

    return _assessment(
      findings,
      disconnected
          ? 'الشبكة مسجلة؛ المشكلة المتبقية في اتصال البيانات أو إعداداته.'
          : 'لم تظهر مشكلة تسجيل أساسية في القراءات المتاحة.',
    );
  }

  ActivationAssessment _assessment(
    List<ActivationFinding> findings,
    String headline,
  ) =>
      ActivationAssessment(
        createdAt: DateTime.now().toUtc(),
        headline: headline,
        findings: List.unmodifiable(findings),
        automaticActions: const [
          'قراءة حالة SIM والاشتراك من Android',
          'قراءة حالة تسجيل الشبكة ونوع البيانات',
          'مطابقة النتائج مع قواعد تشخيص آمنة',
          'إعادة الفحص بعد العودة من إعدادات النظام',
        ],
      );
}
