import 'package:flutter/services.dart';
import 'diagnostics/android_diagnostics_port.dart';
import 'activation/activation_intelligence_engine.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const ToolkitMotoApp());

class ToolkitMotoApp extends StatelessWidget {
  const ToolkitMotoApp({super.key});

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF0A8F83);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Toolkit Moto',
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: teal, brightness: Brightness.dark),
        scaffoldBackgroundColor: const Color(0xFF101820),
        cardTheme: CardThemeData(
          color: const Color(0xFF1B2732),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF24323E),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: const ToolkitHome(),
    );
  }
}

enum SimMode {
  cardInfo,
  networkRegistration,
  dataNetwork,
  carrier,
  uicc,
  yemenMobileProfile,
  volte,
  refresh,
  iccidMode,
}

extension SimModeLabel on SimMode {
  String get label => switch (this) {
        SimMode.cardInfo => 'معلومات البطاقة',
        SimMode.networkRegistration => 'تسجيل الشبكة',
        SimMode.dataNetwork => 'نوع شبكة البيانات',
        SimMode.carrier => 'المشغّل ومنفذ SIM',
        SimMode.uicc => 'UICC و eSIM',
        SimMode.yemenMobileProfile => 'إعداد يمن موبايل 4G',
        SimMode.volte => 'التحقق من VoLTE',
        SimMode.refresh => 'إعادة فحص الشريحة',
        SimMode.iccidMode => 'ICCID Mode',
      };

  String get detail => switch (this) {
        SimMode.cardInfo => 'حالة بطاقة SIM كما يعرضها Android، دون قراءة ICCID أو IMSI.',
        SimMode.networkRegistration => 'حالة تسجيل خدمة الهاتف على شبكة المشغّل.',
        SimMode.dataNetwork => 'نوع شبكة البيانات الحالية؛ LTE لا يثبت تسجيل IMS أو تشغيل VoLTE.',
        SimMode.carrier => 'اسم المشغّل النشط ورقم منفذ SIM وامتيازات المشغّل المتاحة.',
        SimMode.uicc => 'عدد بطاقات UICC وحالة eSIM وإمكانية الوصول التي يسمح بها النظام.',
        SimMode.yemenMobileProfile => 'قيم APN المنشورة لشبكة يمن موبايل، لإدخالها يدوياً عند الحاجة.',
        SimMode.volte => 'إرشادات طلب تفعيل VoLTE وحدود التحقق من IMS في تطبيق عادي.',
        SimMode.refresh => 'إعادة قراءة معلومات البطاقة والشبكة من Android.',
        SimMode.iccidMode => 'إدخال بادئة IMSI من 7 أرقام والتحقق منها دون تعديل هوية الشريحة.',
      };
}

class SimDiagnostics {
  const SimDiagnostics({
    required this.available,
    required this.simPresent,
    required this.simState,
    required this.serviceState,
    required this.dataNetworkType,
    required this.carrier,
    required this.slot,
    required this.permissionGranted,
    required this.carrierPrivileges,
    required this.uiccCardsCount,
    required this.euiccPresent,
    required this.uiccInfoAccess,
    required this.simSlots,
    required this.subscriptions,
    this.error,
  });

  final bool available;
  final bool simPresent;
  final String simState;
  final String serviceState;
  final String dataNetworkType;
  final String carrier;
  final int? slot;
  final bool permissionGranted;
  final bool carrierPrivileges;
  final int uiccCardsCount;
  final bool euiccPresent;
  final String uiccInfoAccess;
  final List<Map<String, dynamic>> simSlots;
  final List<Map<String, dynamic>> subscriptions;
  final String? error;

  factory SimDiagnostics.fromMap(Map<dynamic, dynamic> map) => SimDiagnostics(
        available: map['available'] == true,
        simPresent: map['simPresent'] == true,
        simState: map['simState']?.toString() ?? 'غير معروف',
        serviceState: map['serviceState']?.toString() ?? 'غير معروف',
        dataNetworkType: map['dataNetworkType']?.toString() ?? 'غير متاح',
        carrier: map['carrier']?.toString() ?? 'غير متاح',
        slot: map['slot'] is int ? map['slot'] as int : null,
        permissionGranted: map['permissionGranted'] == true,
        carrierPrivileges: map['carrierPrivileges'] == true,
        uiccCardsCount: map['uiccCardsCount'] is int ? map['uiccCardsCount'] as int : 0,
        euiccPresent: map['euiccPresent'] == true,
        uiccInfoAccess: map['uiccInfoAccess']?.toString() ?? 'غير متاح',
        simSlots: (map['simSlots'] as List<dynamic>? ?? const [])
            .whereType<Map<dynamic, dynamic>>()
            .map((slot) => <String, dynamic>{
                  'slot': slot['slot'],
                  'present': slot['present'] == true,
                  'state': slot['state']?.toString() ?? 'غير معروف',
                })
            .toList(growable: false),
        subscriptions: (map['subscriptions'] as List<dynamic>? ?? const [])
            .whereType<Map<dynamic, dynamic>>()
            .map((sub) => <String, dynamic>{
                  'subscriptionId': sub['subscriptionId'] is int ? sub['subscriptionId'] as int : null,
                  'slot': sub['slot'],
                  'carrier': sub['carrier']?.toString() ?? 'غير معروف',
                  'simState': sub['simState']?.toString() ?? 'غير معروف',
                  'serviceState': sub['serviceState']?.toString() ?? 'غير معروف',
                  'registeredOperator': sub['registeredOperator']?.toString() ?? '',
                  'registeredOperatorCode': sub['registeredOperatorCode']?.toString() ?? '',
                  'dataNetworkType': sub['dataNetworkType']?.toString() ?? 'غير متاح',
                  'voiceNetworkType': sub['voiceNetworkType']?.toString() ?? 'غير متاح',
                  'roaming': sub['roaming'] == true,
                  'carrierPrivileges': sub['carrierPrivileges'] == true,
                })
            .toList(growable: false),
        error: map['error']?.toString(),
      );

  factory SimDiagnostics.unavailable([String? message]) => SimDiagnostics(
        available: false,
        simPresent: false,
        simState: 'لم تتم القراءة',
        serviceState: 'لم تتم القراءة',
        dataNetworkType: 'لم تتم القراءة',
        carrier: 'غير متاح',
        slot: null,
        permissionGranted: false,
        carrierPrivileges: false,
        uiccCardsCount: 0,
        euiccPresent: false,
        uiccInfoAccess: 'لم تتم القراءة',
        simSlots: const [],
        subscriptions: const [],
        error: message,
      );
}

class ToolkitHome extends StatefulWidget {
  const ToolkitHome({super.key});

  @override
  State<ToolkitHome> createState() => _ToolkitHomeState();
}

class _ToolkitHomeState extends State<ToolkitHome> with WidgetsBindingObserver {
  static const _channel = MethodChannel('com.toolkitmoto/telephony');
  int _tab = 0;
  final TextEditingController _imsiPrefixController = TextEditingController(text: '0101000');
  String _imsiResult = 'لم يتم الفحص بعد';
  bool _imsiBusy = false;
  SimMode _mode = SimMode.cardInfo;
  SimDiagnostics _diagnostics = SimDiagnostics.unavailable();
  int? _selectedSubscriptionId;

  int? get _effectiveSelectedSubscriptionId {
    final ids = _diagnostics.subscriptions
        .map((sub) => sub['subscriptionId'])
        .whereType<int>()
        .toList(growable: false);
    if (_selectedSubscriptionId != null && ids.contains(_selectedSubscriptionId)) {
      return _selectedSubscriptionId;
    }
    return ids.isEmpty ? null : ids.first;
  }

  Map<String, dynamic> _deviceIdentity = const {};
  Map<String, dynamic> _platformCapabilities = const {};
  Map<String, dynamic> _privilegeStatus = const {};
  Map<String, dynamic> _permissionInventory = const {};
  bool _permissionInventoryBusy = false;
  bool _privilegeCheckBusy = false;
  bool _deviceIdentityBusy = false;
  bool _busy = false;
  String _operation = 'لم تبدأ قراءة الشريحة بعد';
  DiagnosticReport? _fullDiagnosticReport;
  bool _fullDiagnosticBusy = false;
  ActivationAssessment? _activationAssessment;
  bool _activationBusy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshDiagnostics();
      _refreshDeviceIdentity();
      _refreshPermissionInventory();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _imsiPrefixController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshDiagnostics();
      _refreshPermissionInventory();
    }
  }

  Future<void> _openSystemSettings(
    String method, {
    Map<String, dynamic>? arguments,
  }) async {
    try {
      await _channel.invokeMethod<bool>(method, arguments);
      if (!mounted) return;
      setState(() {
        _operation = switch (method) {
          'openDualSimSettings' =>
            'تم طلب فتح إدارة الشرائح. قد يعرض النظام إعدادات الشبكة العامة إذا لم يوفر شاشة SIM مستقلة.',
          'openImsSettings' =>
            'تم فتح إعدادات الشبكة. ابحث داخل إعدادات SIM عن VoLTE أو 4G Calling؛ لا توجد شاشة IMS عامة مضمونة.',
          'openApnSettings' =>
            'تم فتح إعدادات APN للشريحة المحددة إن كان إصدار النظام يدعم تمرير معرّف الاشتراك.',
          _ => 'تم فتح إعدادات Android؛ ارجع إلى التطبيق لإعادة الفحص.',
        };
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _operation = error.message ?? 'تعذر فتح إعدادات Android.');
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _operation = 'إجراء إعدادات الهاتف غير متاح في هذا البناء.');
    }
  }

  Future<void> _refreshDiagnostics() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('getSimDiagnostics');
      if (!mounted) return;
      setState(() {
        _diagnostics = result == null
            ? SimDiagnostics.unavailable('لم يرجع النظام بيانات')
            : SimDiagnostics.fromMap(result);
        _operation = _diagnostics.permissionGranted
            ? 'تم تحديث القراءة من Android Telephony'
            : 'يلزم منح إذن حالة الهاتف لإكمال التشخيص';
      });
    } on MissingPluginException {
      if (!mounted) return;
      setState(() {
        _diagnostics = SimDiagnostics.unavailable(
          'طبقة Android الأصلية لم تُنشأ أو لم تُدمج بعد.',
        );
        _operation = 'التكامل الأصلي ينتظر إنشاء منصة Android للمشروع';
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _diagnostics = SimDiagnostics.unavailable(error.message);
        _operation = 'تعذر قراءة حالة الشريحة';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestPrivilegeCheck() async {
    if (_privilegeCheckBusy) return;
    setState(() => _privilegeCheckBusy = true);
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'requestRootAccessStatus',
      );
      if (!mounted) return;
      setState(() {
        _privilegeStatus = result ?? const {};
        final status = _privilegeStatus['rootStatus'];
        _operation = status == 'granted'
            ? 'تم التحقق من موافقة Root الحالية.'
            : status == 'denied'
                ? 'مدير Root رفض الإذن أو لم يمنحه.'
                : status == 'root_manager_not_found'
                    ? 'لم يتم العثور على مدير Root؛ التطبيق لا يستطيع إنشاء Root بنفسه.'
                    : 'لم تتوفر صلاحية Root؛ راجع حالة الجهاز.';
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _operation = 'تعذر التحقق من Root: ${error.message ?? error.code}');
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _operation = 'نسخة Android الأصلية لا تحتوي على فاحص Root بعد.');
    } finally {
      if (mounted) setState(() => _privilegeCheckBusy = false);
    }
  }

  Future<void> _refreshDeviceIdentity() async {
    if (_deviceIdentityBusy) return;
    setState(() => _deviceIdentityBusy = true);
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('getDeviceIdentity');
      final capabilities = await _channel.invokeMapMethod<String, dynamic>('getPlatformCapabilities');
      if (!mounted) return;
      setState(() {
        _deviceIdentity = result ?? const {};
        _platformCapabilities = capabilities ?? const {};
      });
    } on PlatformException {
      if (!mounted) return;
      setState(() {
        _deviceIdentity = const {};
        _platformCapabilities = const {};
      });
    } on MissingPluginException {
      if (!mounted) return;
      setState(() {
        _deviceIdentity = const {};
        _platformCapabilities = const {};
      });
    } finally {
      if (mounted) setState(() => _deviceIdentityBusy = false);
    }
  }

  Future<void> _refreshPermissionInventory() async {
    if (_permissionInventoryBusy) return;
    setState(() => _permissionInventoryBusy = true);
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('getPermissionInventory');
      if (!mounted) return;
      setState(() => _permissionInventory = result ?? const {});
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _operation = 'تعذر قراءة الصلاحيات: ${error.message ?? error.code}');
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _operation = 'فاحص الصلاحيات غير موجود في هذا البناء.');
    } finally {
      if (mounted) setState(() => _permissionInventoryBusy = false);
    }
  }

  Future<void> _requestPermission() async {
    try {
      final granted = await _channel.invokeMethod<bool>('requestPhoneStatePermission') ?? false;
      if (!mounted) return;
      await _refreshPermissionInventory();
      if (granted) {
        await _refreshDiagnostics();
      } else {
        setState(() => _operation = 'لم يتم منح إذن قراءة حالة الهاتف.');
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _operation = error.message ?? 'تعذر طلب الإذن');
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _operation = 'طبقة Android الأصلية غير مدمجة بعد');
    }
  }

  Future<void> _requestNetworkDiagnosticsPermission() async {
    try {
      final granted = await _channel.invokeMethod<bool>('requestNetworkDiagnosticsPermission') ?? false;
      if (!mounted) return;
      await _refreshPermissionInventory();
      setState(() => _operation = granted
          ? 'تم منح إذن الموقع التقريبي الاختياري لتوسيع تشخيص الشبكة.'
          : 'لم يتم منح إذن الموقع التقريبي؛ ستظل وظائف التشخيص الأساسية متاحة.');
      await _refreshDiagnostics();
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _operation = error.message ?? 'تعذر طلب إذن تشخيص الشبكة.');
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _operation = 'طلب الإذن الاختياري غير متاح في هذا البناء.');
    }
  }

  void _selectMode(SimMode mode) {
    setState(() {
      _mode = mode;
      _tab = 1;
      _operation = 'تم اختيار: ${mode.label}';
    });
    if (mode == SimMode.iccidMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showIccidImsiDialog();
      });
    }
  }

  Future<void> _showIccidImsiDialog() async {
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.ltr,
        child: AlertDialog(
          title: const Text('Input 7 digits IMSI'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: controller,
              autofocus: true,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 7,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(hintText: '*******0', counterText: ''),
              validator: (value) => value != null && RegExp(r'^\d{7}$').hasMatch(value)
                  ? null
                  : 'Enter exactly 7 digits',
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                _imsiPrefixController.text = controller.text;
                Navigator.of(dialogContext).pop();
                _configureIccidMode(controller.text);
              },
              child: const Text('موافق'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_modesPage(), _configurationPage(), _diagnosticsPage(), _repairPage(), _imsiPage(), _hardwarePage(), _permissionsPage()];
    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsets.all(12),
          child: Icon(Icons.sim_card_rounded, color: Color(0xFF42D6C4)),
        ),
        title: const Text('Toolkit Moto'),
        actions: [
          IconButton(
            tooltip: 'تحديث قراءة الشريحة',
            onPressed: _busy ? null : _refreshDiagnostics,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.tune), label: 'الأوضاع'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'التهيئة'),
          NavigationDestination(icon: Icon(Icons.monitor_heart_outlined), label: 'التشخيص'),
          NavigationDestination(icon: Icon(Icons.build_circle_outlined), label: 'إصلاح الشريحة'),
          NavigationDestination(icon: Icon(Icons.fingerprint), label: 'IMSI'),
          NavigationDestination(icon: Icon(Icons.memory), label: 'القطعة'),
          NavigationDestination(icon: Icon(Icons.admin_panel_settings_outlined), label: 'الصلاحيات'),
        ],
      ),
    );
  }

  Widget _header(String title, String subtitle) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(subtitle, style: TextStyle(color: Colors.blueGrey.shade200)),
        ]),
      );

  Widget _modesPage() => ListView(children: [
        _header('أوضاع الشريحة', 'اختر شاشة التشخيص أو الإعداد المتاحة.'),
        ...SimMode.values.map((mode) => Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.memory)),
                title: Text(mode.label),
                subtitle: Text(mode.detail, maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _selectMode(mode),
              ),
            )),
        const Padding(
          padding: EdgeInsets.all(18),
          child: Text('تُعرض الوظائف المدعومة فقط. وجود اسم الوضع لا يعني أن الشريحة أو المشغل يدعمه.'),
        ),
      ]);

  Widget _configurationPage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text('تفاصيل ${_mode.label}', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(_mode.detail),
          const SizedBox(height: 18),
          if (_mode == SimMode.cardInfo) ...[
            _statusTile(Icons.sim_card, 'وجود بطاقة SIM',
                _diagnostics.simPresent ? 'تم اكتشاف بطاقة' : 'لم يتم اكتشاف بطاقة',
                _diagnostics.simPresent ? Colors.greenAccent : Colors.orangeAccent),
            _statusTile(Icons.verified_user_outlined, 'حالة البطاقة',
                _diagnostics.simState, Colors.tealAccent),
          ],
          if (_mode == SimMode.networkRegistration)
            _statusTile(Icons.cell_tower, 'التسجيل على الشبكة',
                _diagnostics.serviceState, Colors.lightBlueAccent),
          if (_mode == SimMode.dataNetwork) ...[
            _statusTile(Icons.signal_cellular_alt, 'نوع شبكة البيانات',
                _diagnostics.dataNetworkType, Colors.lightBlueAccent),
            const Text('ظهور LTE أو 4G لا يعني أن IMS مسجل أو أن مكالمات VoLTE تعمل.'),
          ],
          if (_mode == SimMode.carrier) ...[
            _statusTile(Icons.business, 'مشغل الشبكة',
                _diagnostics.carrier, Colors.purpleAccent),
            _statusTile(Icons.numbers, 'منفذ SIM',
                _diagnostics.slot?.toString() ?? 'غير متاح', Colors.blueGrey),
            _statusTile(Icons.verified_user, 'امتيازات شركة الاتصالات',
                _diagnostics.carrierPrivileges ? 'موجودة' : 'غير ممنوحة لهذا التطبيق',
                Colors.tealAccent),
          ],
          if (_mode == SimMode.uicc) ...[
            _statusTile(Icons.sim_card_outlined, 'بطاقات UICC المرئية',
                '${_diagnostics.uiccCardsCount < 0 ? 'غير متاح بصلاحية التطبيق' : '${_diagnostics.uiccCardsCount} بطاقة'}', Colors.lightBlueAccent),
            _statusTile(Icons.phonelink, 'eUICC',
                _diagnostics.euiccPresent ? 'موجودة' : 'غير مكتشفة', Colors.purpleAccent),
            _statusTile(Icons.admin_panel_settings, 'صلاحية تفاصيل البطاقة',
                _diagnostics.uiccInfoAccess, Colors.orangeAccent),
          ],
          if (_mode == SimMode.yemenMobileProfile)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ملف يمن موبايل 4G',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    SizedBox(height: 8),
                    Text('APN: ymdata'),
                    Text('اسم المستخدم: ymdata'),
                    Text('كلمة المرور: ymdata'),
                    SizedBox(height: 8),
                    Text('أدخل القيم يدوياً من إعدادات نقاط الوصول إذا كانت مطلوبة. التطبيق لا يغيّر إعدادات المشغّل تلقائياً.'),
                  ],
                ),
              ),
            ),
          if (_mode == SimMode.volte)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('طلب تفعيل VoLTE',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    SizedBox(height: 8),
                    Text('أرسل VoLTE إلى 123 وفق تعليمات يمن موبايل، ثم تحقق من دعم الهاتف والخط والتغطية.'),
                    SizedBox(height: 8),
                    Text('حالة IMS الفعلية غير متاحة لهذا التطبيق بصلاحياته الحالية. لا يمكن اعتبار ظهور LTE دليلاً على نجاح VoLTE.'),
                  ],
                ),
              ),
            ),
          if (_mode == SimMode.refresh)
            const Text('اضغط زر إعادة القراءة لتحديث حالة الشريحة وخدمة الشبكة.'),
          if (_mode == SimMode.iccidMode) ...[
            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'أدخل بادئة IMSI من 7 أرقام ثم اضغط Configure. لا يُرسل التطبيق أوامر تهيئة فعلية قبل توفر بروتوكول رسمي موثق ومتوافق مع طراز القطعة.',
                ),
              ),
            ),
            TextField(
              controller: _imsiPrefixController,
              keyboardType: TextInputType.number,
              maxLength: 7,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'بادئة IMSI (7 أرقام)', hintText: '0101000'),
            ),
            FilledButton(onPressed: _imsiBusy ? null : () => _configureIccidMode(_imsiPrefixController.text.trim()), child: const Text('Configure')),
            _statusTile(Icons.fingerprint, 'نتيجة التحقق', _imsiResult, Colors.tealAccent),
          ],
          if (_diagnostics.error != null)
            _statusTile(Icons.info_outline, 'ملاحظة النظام',
                _diagnostics.error!, Colors.orangeAccent),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy ? null : _refreshDiagnostics,
            icon: _busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
            label: Text(_busy ? 'جارٍ الفحص...' : 'قراءة الشريحة من الهاتف'),
          ),
          const SizedBox(height: 10),
          const Text(
            'لا يقرأ التطبيق ICCID أو IMSI أو مفاتيح المصادقة أو PIN/PUK، ولا يرسل أوامر SIM/STK غير موثقة. الوصول إلى ملفات البطاقة وبيانات IMS المحمية يتطلب صلاحيات المشغّل أو النظام.',
          ),
        ],
      );

  Widget _repairPage() {
    final simMissing = !_diagnostics.simPresent;
    final simState = _diagnostics.simState;
    final advice = simMissing || simState == 'لا توجد شريحة'
        ? 'الهاتف لا يكتشف بطاقة SIM حالياً. أوقف الهاتف، أخرج الشريحة وأعد تركيبها بالاتجاه الصحيح، وافحص الدرج ونظافة نقاط التلامس دون سوائل أو أدوات معدنية. شغّل الهاتف ثم أعد الفحص.'
        : simState == 'خطأ في قراءة البطاقة'
            ? 'النظام يبلغ عن خطأ في قراءة البطاقة. أعد تركيبها بعد إطفاء الهاتف. إذا تكرر الخطأ، اختبر الشريحة في هاتف آخر أو اطلب استبدالها من المشغّل.'
            : simState == 'تتطلب PIN'
                ? 'أدخل رمز PIN الصحيح من مالك الخط. لا تخمّن الرمز؛ المحاولات الخاطئة قد تنقل الشريحة إلى طلب PUK.'
                : simState == 'تتطلب PUK'
                    ? 'توقف عن المحاولة واطلب رمز PUK من يمن موبايل أو من غلاف الشريحة. لا تخمّن الرمز.'
                    : simState == 'مقفلة على الشبكة'
                        ? 'الشريحة أو الجهاز يعرض قفلاً شبكياً. يلزم التحقق من المشغّل أو مزود الجهاز؛ لا يمكن للتطبيق تجاوز القفل.'
                        : simState == 'معطلة نهائياً'
                            ? 'النظام يعتبر الشريحة معطلة نهائياً. راجع يمن موبايل لاستبدالها أو فحص حالة الخط.'
                            : _diagnostics.serviceState.contains('خارج الخدمة')
                                ? 'الشريحة مقروءة لكن الهاتف غير مسجل على الشبكة. تحقق من التغطية وحالة الخط، ثم افتح اختيار مشغل الشبكة وأعد الاختيار التلقائي.'
                                : 'ابدأ بفحص الشريحة ثم حالة تسجيل الشبكة. إذا كانت الشريحة جاهزة لكن لا توجد خدمة، افحص التغطية وحالة الخط وإعدادات المشغّل.';
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Text('مركز إصلاح ظهور الشريحة',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('تشخيص موجّه وإصلاحات آمنة من خلال إعدادات الهاتف. لا يستطيع التطبيق إصلاح تلف الشريحة مادياً أو تغيير حالة الخط لدى المشغّل.'),
        const SizedBox(height: 14),
        _statusTile(Icons.sim_card, 'اكتشاف SIM',
            _diagnostics.simPresent ? 'الهاتف اكتشف البطاقة' : 'الهاتف لا يؤكد اكتشاف البطاقة',
            _diagnostics.simPresent ? Colors.greenAccent : Colors.orangeAccent),
        _statusTile(Icons.verified, 'حالة البطاقة', simState, Colors.tealAccent),
        ..._diagnostics.simSlots.map((slot) => _statusTile(
              Icons.sim_card_outlined,
              'منفذ SIM ${(slot['slot'] as int?) ?? 0}',
              '${slot['present'] == true ? 'بطاقة مكتشفة' : 'لا توجد بطاقة'} — ${slot['state']}',
              slot['present'] == true ? Colors.greenAccent : Colors.orangeAccent,
            )),
        _statusTile(Icons.cell_tower, 'حالة تسجيل الشبكة', _diagnostics.serviceState, Colors.lightBlueAccent),
        ..._diagnostics.subscriptions.map((sub) => Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('SIM ${(sub['slot'] as int?) ?? 0} — ${sub['carrier']}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('حالة البطاقة: ${sub['simState']}'),
                  Text('التسجيل: ${sub['serviceState']}'),
                  Text('الشبكة المسجل عليها: ${(sub['registeredOperator'] as String).isEmpty ? 'لا توجد شبكة مسجلة ظاهرة' : sub['registeredOperator']}'),
                  Text('رمز المشغّل المسجل: ${(sub['registeredOperatorCode'] as String).isEmpty ? 'غير متاح' : sub['registeredOperatorCode']}'),
                  Text('شبكة البيانات: ${sub['dataNetworkType']} — الصوت: ${sub['voiceNetworkType']}'),
                  Text(sub['roaming'] == true ? 'حالة التجوال: تجوال' : 'حالة التجوال: لا يظهر تجوال'),
                ]),
              ),
            )),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('الإجراء المقترح', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              const SizedBox(height: 8),
              Text(advice),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _busy ? null : _refreshDiagnostics,
                icon: const Icon(Icons.manage_search),
                label: const Text('إعادة فحص الشريحة الآن'),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<int>(
          value: _effectiveSelectedSubscriptionId,
          decoration: const InputDecoration(
            labelText: 'الشريحة المستهدفة لإعدادات APN',
            prefixIcon: Icon(Icons.sim_card),
          ),
          items: _diagnostics.subscriptions
              .where((sub) => sub['subscriptionId'] is int)
              .map((sub) => DropdownMenuItem<int>(
                    value: sub['subscriptionId'] as int,
                    child: Text(
                      'SIM ${((sub['slot'] as int?) ?? 0) + 1} — ${sub['carrier']}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ))
              .toList(growable: false),
          onChanged: (value) => setState(() => _selectedSubscriptionId = value),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => _openSystemSettings('openDualSimSettings'),
          icon: const Icon(Icons.sim_card),
          label: const Text('Dual SIM Settings'),
        ),
        OutlinedButton.icon(
          onPressed: () => _openSystemSettings('openImsSettings'),
          icon: const Icon(Icons.cell_tower),
          label: const Text('IMS Settings'),
        ),
        OutlinedButton.icon(
          onPressed: _effectiveSelectedSubscriptionId == null
              ? null
              : () => _openSystemSettings(
                    'openApnSettings',
                    arguments: {'subscriptionId': _effectiveSelectedSubscriptionId},
                  ),
          icon: const Icon(Icons.settings_ethernet),
          label: const Text('APN Settings'),
        ),
        OutlinedButton.icon(
          onPressed: () => _openSystemSettings('openNetworkSettings'),
          icon: const Icon(Icons.network_cell),
          label: const Text('فتح اختيار مشغل الشبكة'),
        ),
        OutlinedButton.icon(
          onPressed: () => _openSystemSettings('openAirplaneSettings'),
          icon: const Icon(Icons.airplanemode_active),
          label: const Text('فتح إعداد وضع الطيران لإعادة تهيئة الاتصال يدوياً'),
        ),
        OutlinedButton.icon(
          onPressed: () => _openSystemSettings('openWirelessSettings'),
          icon: const Icon(Icons.wifi_tethering),
          label: const Text('فتح إعدادات الشبكات والاتصال'),
        ),
        if (!_diagnostics.permissionGranted) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _requestPermission,
            icon: const Icon(Icons.security),
            label: const Text('منح إذن قراءة حالة الهاتف'),
          ),
        ],
        const SizedBox(height: 12),
        const Text('بما أن البطاقة مقروءة لكن لا تسجل، ركّز على تسجيل الشبكة وليس APN: APN يؤثر على بيانات الإنترنت بعد التسجيل ولا يصلح رفض تسجيل الخط. جرّب اختيار الشبكة تلقائياً، ثم البحث اليدوي واختيار Yemen Mobile إن ظهرت. إذا رفضت الشبكة التسجيل، فقد تكون المشكلة تغطية أو حالة الخط أو تهيئة المشغّل أو توافق نمط الشبكة.'),
        const SizedBox(height: 10),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('متطلبات يمن موبايل حسب دليل 4G الرسمي',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              SizedBox(height: 6),
              Text('• شريحة 4G وباقة 4G فعّالة وتغطية LTE في موقعك.'),
              Text('• نمط الشبكة: LTE/4G/CDMA إذا كان الخيار متاحاً في الهاتف.'),
              Text('• يجب أن يكون ملف شبكة يمن موبايل محمّلاً على الجهاز؛ الدليل يوجّه لمركز صيانة/برمجة عند الحاجة.'),
              Text('• دليل الشركة يذكر تحديث ملف PRL عبر خدمة 444؛ اتبع تعليمات الشركة الرسمية ولا تستخدم أكواداً غير موثقة.'),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        const Text('لا تغيّر إعدادات الشبكة المخفية ولا تفرض LTE-only؛ استخدم أوضاع الشبكة التي يعرضها Android للهاتف. لا تدخل PIN/PUK بالتخمين.'),

      ],
    );
  }

  Future<void> _runFullDiagnostics() async {
    setState(() => _fullDiagnosticBusy = true);
    try {
      final report = await AndroidMethodChannelDiagnosticsPort()
          .runFullDiagnostics(preferredSlotIndex: 0);
      if (!mounted) return;
      setState(() => _fullDiagnosticReport = report);
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _operation = 'تعذر فحص التشخيص: ${error.code} — ${error.message ?? "غير متاح"}');
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _operation = 'جسر التشخيص غير موجود في هذا البناء؛ أعد بناء التطبيق.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _operation = 'فشل فحص التشخيص: $error');
    } finally {
      if (mounted) setState(() => _fullDiagnosticBusy = false);
    }
  }

  Future<void> _runActivationAssistant() async {
    if (_activationBusy) return;
    setState(() => _activationBusy = true);
    try {
      await _refreshDiagnostics();
      final report = await AndroidMethodChannelDiagnosticsPort()
          .runFullDiagnostics(preferredSlotIndex: _diagnostics.slot ?? 0);
      if (!mounted) return;
      final network = report.network;
      final serviceLabel = network.isRegisteredOnNetwork == true
          ? 'مسجل على الشبكة'
          : network.isRegisteredOnNetwork == false
              ? 'خارج الخدمة / غير مسجل'
              : network.serviceStateLabel ?? 'غير معروف';
      final simState = report.sim.simStateLabel ?? _diagnostics.simState;
      final simPresent = simState != 'SIM_STATE_ABSENT' &&
          simState != 'SIM_STATE_UNKNOWN' &&
          report.sim.availability != ProbeAvailability.unavailable;
      final assessment = const ActivationIntelligenceEngine().assess(
        diagnosticsAvailable: report.sim.availability == ProbeAvailability.available ||
            report.sim.availability == ProbeAvailability.partiallyAvailable,
        phonePermissionGranted: _diagnostics.permissionGranted,
        simPresent: simPresent,
        simState: simState,
        serviceState: serviceLabel,
        dataNetworkType: network.networkTypeLabel ?? _diagnostics.dataNetworkType,
        dataState: network.dataStateLabel ?? 'UNKNOWN',
        carrier: network.operatorName ?? _diagnostics.carrier,
        hasActiveSubscription: report.sim.subscriptionId != null,
      );
      setState(() {
        _activationAssessment = assessment;
        _operation = assessment.headline;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _operation = 'تعذر تشغيل محرك التفعيل: ${error.message ?? error.code}');
    } catch (error) {
      if (!mounted) return;
      setState(() => _operation = 'تعذر تحليل حالة التفعيل: $error');
    } finally {
      if (mounted) setState(() => _activationBusy = false);
    }
  }

  Future<void> _runRepairAction(RepairAction action) async {
    switch (action) {
      case RepairAction.grantPhonePermission:
        await _requestPermission();
        break;
      case RepairAction.inspectSimSettings:
        await _openSystemSettings('openDualSimSettings');
        break;
      case RepairAction.inspectNetworkSettings:
        await _openSystemSettings('openNetworkSettings');
        break;
      case RepairAction.inspectApnSettings:
        final subscriptionId = _effectiveSelectedSubscriptionId;
        if (subscriptionId == null) {
          setState(() => _operation = 'لا توجد شريحة نشطة لتحديد APN.');
        } else {
          await _openSystemSettings(
            'openApnSettings',
            arguments: {'subscriptionId': subscriptionId},
          );
        }
        break;
      case RepairAction.retryDiagnostics:
        await _runActivationAssistant();
        break;
      case RepairAction.contactCarrier:
        setState(() => _operation =
            'تواصل مع المشغّل للتحقق من حالة الخط والتغطية والتسجيل وملف الشبكة.');
        break;
      case RepairAction.serviceCenter:
        setState(() => _operation =
            'هذه الحالة قد تتطلب فحص Firmware/Baseband لدى مركز صيانة معتمد؛ لم يتم تعديل المودم.');
        break;
    }
  }

  String _repairActionLabel(RepairAction action) => switch (action) {
        RepairAction.grantPhonePermission => 'منح إذن التشخيص',
        RepairAction.inspectSimSettings => 'فتح إعدادات SIM',
        RepairAction.inspectNetworkSettings => 'فتح إعدادات الشبكة',
        RepairAction.inspectApnSettings => 'فتح إعدادات APN',
        RepairAction.retryDiagnostics => 'إعادة الفحص',
        RepairAction.contactCarrier => 'التحقق لدى المشغّل',
        RepairAction.serviceCenter => 'فحص لدى مركز صيانة',
      };

  Color _severityColor(ActivationSeverity severity) => switch (severity) {
        ActivationSeverity.success => Colors.greenAccent,
        ActivationSeverity.info => Colors.lightBlueAccent,
        ActivationSeverity.warning => Colors.orangeAccent,
        ActivationSeverity.critical => Colors.redAccent,
      };

  Future<void> _checkImsiPrefix() async {
    final prefix = _imsiPrefixController.text.trim();
    if (!RegExp(r'^\d{7}$').hasMatch(prefix)) {
      setState(() => _imsiResult = 'أدخل سبعة أرقام فقط.');
      return;
    }

    setState(() {
      _imsiBusy = true;
      _imsiResult = 'جارٍ التحقق من البادئة عبر Android...';
    });
    try {
      final result = await _channel.invokeMethod<String>('getSubscriberId');
      if (!mounted) return;
      setState(() {
        if (result == null || result.isEmpty) {
          _imsiResult =
              'النظام لم يسمح بقراءة IMSI لهذا التطبيق. لم يتم تغيير بيانات الشريحة.';
        } else if (result.startsWith(prefix)) {
          _imsiResult = 'تطابق البادئة مع بيانات القراءة المتاحة من Android.';
        } else {
          _imsiResult = 'البادئة لا تطابق بيانات القراءة المتاحة من Android.';
        }
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _imsiResult = error.message ?? 'تعذرت قراءة بيانات الاشتراك.');
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _imsiResult = 'قراءة IMSI غير متاحة في هذا البناء.');
    } finally {
      if (mounted) setState(() => _imsiBusy = false);
    }
  }

  Future<void> _configureIccidMode(String prefix) async {
    final valid = prefix.length == 7 && prefix.codeUnits.every((digit) => digit >= 48 && digit <= 57);
    if (!valid) {
      if (mounted) setState(() => _imsiResult = 'أدخل سبعة أرقام فقط.');
      return;
    }
    setState(() {
      _imsiBusy = true;
      _imsiResult = 'جارٍ التحقق من هوية القطعة ودعم بروتوكولها قبل أي إعداد...';
    });
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'configureIccidMode',
        <String, dynamic>{
          'imsiPrefix': prefix,
          // User-reported marking only. The native adapter must verify the
          // complete product identity and authorized protocol before writing.
          'deviceMarking': 'ZL8322XBG3',
        },
      );
      if (!mounted) return;
      final status = result?['status']?.toString() ?? 'NO_VERIFIABLE_RESULT';
      if (status == 'NETWORK_VERIFIED') {
        await _refreshDiagnostics();
        if (!mounted) return;
        setState(() => _imsiResult =
            'تم تأكيد تسجيل الشبكة بعد قراءة مستقلة من Android.');
      } else if (status == 'DEVICE_ACKNOWLEDGED') {
        await _refreshDiagnostics();
        if (!mounted) return;
        setState(() => _imsiResult =
            'القطعة أكدت استلام الإعداد، لكن تسجيل الشبكة لم يُؤكّد بعد. افحص حالة الخدمة أدناه.');
      } else {
        setState(() => _imsiResult =
            'لم تُرجع القطعة نتيجة موثّقة ($status). لم يُعتبر الإعداد ناجحاً؛ راجع تشخيص الشريحة والقطعة.');
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _imsiResult =
          error.message ?? 'تعذر تنفيذ Configure؛ لم يتم تغيير بيانات الشريحة.');
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _imsiResult =
          'واجهة Configure غير متاحة في هذا البناء؛ لم يتم إرسال أي أمر إلى الشريحة.');
    } finally {
      if (mounted) setState(() => _imsiBusy = false);
    }
  }

  Widget _imsiPage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text('التعرّف على IMSI', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text('أدخل أول 7 أرقام من IMSI مثل 0101000 أو 3101500، ثم افحص التطابق مع هوية الشريحة التي يسمح Android بقراءتها.'),
          const SizedBox(height: 18),
          TextField(
            controller: _imsiPrefixController,
            keyboardType: TextInputType.number,
            maxLength: 7,
            inputFormatters: const [],
            decoration: const InputDecoration(
              labelText: 'بادئة IMSI (7 أرقام)',
              hintText: '0101000',
              prefixIcon: Icon(Icons.pin),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _imsiBusy ? null : _checkImsiPrefix,
            icon: _imsiBusy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.search),
            label: Text(_imsiBusy ? 'جارٍ الفحص...' : 'تعرّف وتحقق'),
          ),
          const SizedBox(height: 14),
          _statusTile(Icons.fingerprint, 'نتيجة التحقق', _imsiResult, Colors.tealAccent),
          const SizedBox(height: 8),
          const Text('لا يعرض التطبيق IMSI كاملاً ولا يغيّره أو يكتبه داخل الشريحة. القراءة قد تكون محجوبة في تطبيقات Android العادية، ولا يعني تطابق البادئة تفعيل الخط أو تسجيله على الشبكة.'),
        ],
      );

  Widget _permissionsPage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text('إدارة صلاحيات Android', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text('يطلب Toolkit Moto الصلاحيات الرسمية عند الحاجة فقط. لا يحتاج التطبيق إلى Root أو فتح Bootloader، ورفض الإذن الاختياري لا يعطّل التشخيص الأساسي.'),
          const SizedBox(height: 14),
          _statusTile(Icons.phone_android, 'قراءة حالة الهاتف (READ_PHONE_STATE)',
              _permissionInventory['phoneStateGranted'] == true ? 'ممنوح' : 'غير ممنوح',
              _permissionInventory['phoneStateGranted'] == true ? Colors.greenAccent : Colors.orangeAccent),
          _statusTile(Icons.location_on_outlined, 'الموقع التقريبي لتوسيع تشخيص الشبكة',
              _permissionInventory['coarseLocationGranted'] == true ? 'ممنوح' : 'غير ممنوح — اختياري',
              _permissionInventory['coarseLocationGranted'] == true ? Colors.greenAccent : Colors.blueGrey),
          _statusTile(Icons.notifications_none, 'الإشعارات',
              _permissionInventory['notificationsApplicable'] == true
                  ? (_permissionInventory['notificationsGranted'] == true ? 'ممنوحة' : 'غير ممنوحة')
                  : 'لا يتطلب إذناً وقت التشغيل في هذا الإصدار',
              _permissionInventory['notificationsGranted'] == true ? Colors.greenAccent : Colors.blueGrey),
          _statusTile(Icons.settings_ethernet, 'تعديل APN',
              _permissionInventory['apnWriteGranted'] == true ? 'مصرّح من النظام' : 'محجوب — يستخدم التطبيق شاشة إعدادات Android',
              _permissionInventory['apnWriteGranted'] == true ? Colors.greenAccent : Colors.orangeAccent),
          _statusTile(Icons.sim_card, 'امتيازات المشغّل (Carrier Privileges)',
              _permissionInventory['carrierPrivileges'] == true ? 'ممنوحة لهذه الشريحة' : 'غير ممنوحة',
              _permissionInventory['carrierPrivileges'] == true ? Colors.greenAccent : Colors.blueGrey),
          _statusTile(Icons.admin_panel_settings, 'Device Owner',
              _permissionInventory['deviceOwner'] == true ? 'التطبيق مسؤول الجهاز' : 'غير مفعّل',
              _permissionInventory['deviceOwner'] == true ? Colors.greenAccent : Colors.blueGrey),
          _statusTile(Icons.memory, 'دعم الهاتف',
              _permissionInventory['hasTelephony'] == true ? 'خدمات الهاتف متاحة' : 'لا توجد ميزة اتصال خلوي',
              _permissionInventory['hasTelephony'] == true ? Colors.greenAccent : Colors.orangeAccent),
          _statusTile(Icons.verified_user_outlined, 'Root',
              'غير مطلوب — يعمل التطبيق بالواجهات الرسمية دون Root',
              Colors.greenAccent),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _permissionInventory['phoneStateGranted'] == true ? null : _requestPermission,
            icon: const Icon(Icons.security),
            label: const Text('طلب إذن قراءة حالة الهاتف'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _permissionInventory['coarseLocationGranted'] == true
                ? null
                : _requestNetworkDiagnosticsPermission,
            icon: const Icon(Icons.location_searching),
            label: const Text('طلب إذن الموقع التقريبي الاختياري'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _channel.invokeMethod<bool>('openAppDetailsSettings'),
            icon: const Icon(Icons.open_in_new),
            label: const Text('فتح إعدادات صلاحيات التطبيق'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _permissionInventoryBusy ? null : _refreshPermissionInventory,
            icon: const Icon(Icons.refresh),
            label: Text(_permissionInventoryBusy ? 'جارٍ تحديث الصلاحيات...' : 'تحديث حالة الصلاحيات'),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text('لا نطلب صلاحيات غير مرتبطة بوظيفة فعلية مثل الوصول الشامل للملفات أو جهات الاتصال أو الميكروفون. صلاحيات النظام والمشغّل المحمية لا يمكن اكتسابها بإضافتها إلى AndroidManifest؛ يمنحها النظام أو المشغّل وفق شروطه.'),
            ),
          ),
        ],
      );

  Widget _hardwarePage() => ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Text('تعريف الهاتف والقطعة', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text('يقرأ هذا القسم هوية الهاتف وإصدار الراديو من Android، ويفصلها عن هوية الشريحة الإلكترونية الوسيطة.'),
          const SizedBox(height: 14),
          _statusTile(Icons.factory_outlined, 'شركة تصنيع الهاتف',
              _deviceIdentity['manufacturer']?.toString() ?? 'جارٍ القراءة / غير متاح', Colors.tealAccent),
          _statusTile(Icons.phone_android, 'طراز الهاتف',
              _deviceIdentity['model']?.toString() ?? 'جارٍ القراءة / غير متاح', Colors.lightBlueAccent),
          _statusTile(Icons.sell_outlined, 'العلامة التجارية',
              _deviceIdentity['brand']?.toString() ?? 'غير متاح', Colors.lightBlueAccent),
          _statusTile(Icons.memory, 'اسم الجهاز الداخلي',
              _deviceIdentity['device']?.toString() ?? 'غير متاح', Colors.blueGrey),
          _statusTile(Icons.developer_board, 'اللوحة / العتاد',
              '${_deviceIdentity['board'] ?? 'غير متاح'} / ${_deviceIdentity['hardware'] ?? 'غير متاح'}', Colors.blueGrey),
          _statusTile(Icons.cell_tower, 'إصدار مودم / Radio',
              _deviceIdentity['radioVersion']?.toString() ?? 'غير متاح', Colors.purpleAccent),
          _statusTile(Icons.android, 'إصدار Android / SDK',
              '${_deviceIdentity['androidVersion'] ?? 'غير متاح'} / ${_deviceIdentity['sdk'] ?? 'غير متاح'}', Colors.tealAccent),
          _statusTile(Icons.settings_suggest, 'إمكانات منصة Android',
              'Telephony: ${_platformCapabilities['hasTelephonyFeature'] == true ? 'متاح' : 'غير متاح'} · Subscription: ${_platformCapabilities['hasSubscriptionService'] == true ? 'متاح' : 'غير متاح'}',
              Colors.lightBlueAccent),
          _statusTile(Icons.admin_panel_settings, 'صلاحيات الإصلاح',
              'APN write: ${_platformCapabilities['canWriteApnSettings'] == true ? 'مصرّح' : 'محجوب'} · Radio/IMS privileged: غير متاح للتطبيق العادي',
              Colors.orangeAccent),
          _statusTile(Icons.admin_panel_settings, 'وضع إدارة الجهاز',
              _privilegeStatus['isDeviceOwner'] == true ? 'Device Owner مفعّل' : 'ليس Device Owner',
              _privilegeStatus['isDeviceOwner'] == true ? Colors.greenAccent : Colors.orangeAccent),
          _statusTile(Icons.terminal, 'صلاحية Root',
              switch (_privilegeStatus['rootStatus']) {
                'granted' => 'مصرّح بها من مدير Root',
                'denied' => 'تم رفض الإذن',
                'root_manager_not_found' => 'لا يوجد مدير Root مكتشف',
                'timeout' => 'انتهت مهلة فحص Root',
                null => 'لم يتم فحصها بعد',
                _ => 'غير متاحة أو لم تُمنح',
              },
              _privilegeStatus['rootStatus'] == 'granted' ? Colors.greenAccent : Colors.orangeAccent),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'فحص Root يطلب موافقة مدير الصلاحيات المثبت مسبقاً، وينفذ اختبار هوية فقط. لا يستطيع Toolkit Moto منح نفسه Root أو فتح ملفات النظام على جهاز غير مروّت. لا تُعدّل ملفات النظام قبل النسخ الاحتياطي ومعرفة الملف والغرض من تغييره.',
              ),
            ),
          ),
          FilledButton.icon(
            onPressed: _privilegeCheckBusy ? null : _requestPrivilegeCheck,
            icon: _privilegeCheckBusy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.security),
            label: Text(_privilegeCheckBusy ? 'جارٍ طلب/فحص الصلاحية...' : 'طلب موافقة Root وفحص صلاحيات النظام'),
          ),
          const SizedBox(height: 10),
          const SizedBox(height: 16),
          Text('هوية قطعة SIM الوسيطة', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          _statusTile(Icons.memory_outlined, 'العلامة المطبوعة المسجلة',
              'ZL8322XBG3 — معلومة أبلغتَ عنها، وليست تعريفاً مؤكداً للطراز الكامل', Colors.orangeAccent),
          _statusTile(Icons.factory, 'الشركة المصنّعة للقطعة',
              'غير محددة — لا توجد مطابقة موثوقة للعلامة حتى الآن', Colors.orangeAccent),
          _statusTile(Icons.confirmation_number, 'الطراز التجاري الكامل',
              'غير محدد — قد تكون ZL8322XBG3 علامة شريحة متحكّم لا اسم المنتج', Colors.orangeAccent),
          _statusTile(Icons.usb, 'وسيلة الاتصال المكتشفة',
              'غير متاحة عبر واجهة Android القياسية لفتحة SIM الداخلية', Colors.orangeAccent),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text('لا يستطيع Android عادةً كشف اسم مصنع قطعة وسيطة سلبية أو طرازها التجاري من خلال TelephonyManager. يلزم معرّف USB/بلوتوث ظاهر، أو تطبيق/SDK الشركة، أو قراءة موثقة للقطعة. لن نخمن اسم شركة أو طرازاً غير مثبت.'),
            ),
          ),
          const SizedBox(height: 14),
          Text('أنواع ملفات وإعدادات التشخيص', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          _statusTile(Icons.sim_card, 'SIM / UICC / eUICC',
              'قراءة حالة البطاقة وعدد البطاقات ووجود eSIM حسب صلاحيات Android', Colors.tealAccent),
          _statusTile(Icons.cell_tower, 'تسجيل الشبكة والمشغّل',
              'قراءة حالة الخدمة والمشغّل ونوع شبكة الصوت والبيانات', Colors.lightBlueAccent),
          _statusTile(Icons.settings_ethernet, 'APN وبيانات المشغّل',
              'عرض ملف يمن موبايل للإدخال اليدوي؛ لا تعديل تلقائي دون صلاحية نظام', Colors.blueGrey),
          _statusTile(Icons.network_check, 'أنماط الشبكة وVoLTE',
              'التشخيص والإرشاد؛ فرض الأنماط وكتابة إعداد IMS محجوبان عن التطبيقات العادية', Colors.orangeAccent),
          _statusTile(Icons.apps, 'SIM Toolkit / STK',
              'تُدار عادةً بواسطة تطبيق STK الخاص بالنظام أو المشغّل', Colors.blueGrey),
          _statusTile(Icons.memory, 'أوامر القطعة / Configure',
              'يتطلب تعريف المنتج الكامل وبروتوكول الشركة ووسيلة اتصال متاحة', Colors.orangeAccent),
          FilledButton.icon(
            onPressed: _deviceIdentityBusy ? null : _refreshDeviceIdentity,
            icon: const Icon(Icons.refresh),
            label: Text(_deviceIdentityBusy ? 'جارٍ التحديث...' : 'إعادة قراءة هوية الهاتف'),
          ),
        ],
      );

  Widget _statusTile(IconData icon, String title, String value, Color color) => Card(
        child: ListTile(
          leading: Icon(icon, color: color),
          title: Text(title),
          subtitle: Text(value),
        ),
      );

  Widget _diagnosticsPage() => ListView(padding: const EdgeInsets.all(18), children: [
        Text('حالة الشريحة والشبكة', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 14),
        _statusTile(
          Icons.sim_card,
          'وجود بطاقة SIM',
          _diagnostics.available
              ? (_diagnostics.simPresent ? 'تم اكتشاف بطاقة' : 'لم يتم اكتشاف بطاقة')
              : 'بانتظار صلاحية/تكامل Android',
          _diagnostics.simPresent ? Colors.greenAccent : Colors.orangeAccent,
        ),
        _statusTile(Icons.verified_user_outlined, 'حالة SIM', _diagnostics.simState, Colors.tealAccent),
        _statusTile(Icons.cell_tower, 'التسجيل على الشبكة', _diagnostics.serviceState, Colors.lightBlueAccent),
        ..._diagnostics.subscriptions.map((sub) => _statusTile(
              Icons.network_check,
              'SIM ${sub['slot']} — ${sub['carrier']}',
              '${sub['serviceState']} | ${(sub['registeredOperator'] as String).isEmpty ? 'لا يوجد مشغّل مسجل' : sub['registeredOperator']}',
              sub['serviceState'] == 'مسجل على الشبكة' ? Colors.greenAccent : Colors.orangeAccent,
            )),
        _statusTile(Icons.signal_cellular_alt, 'نوع شبكة البيانات', _diagnostics.dataNetworkType, Colors.lightBlueAccent),
        _statusTile(Icons.call, 'تسجيل IMS / VoLTE', 'غير متاح لصلاحيات هذا التطبيق؛ يلزم تحقق من النظام والمشغّل', Colors.orangeAccent),
        _statusTile(Icons.business, 'مشغل الشبكة', _diagnostics.carrier, Colors.purpleAccent),
        _statusTile(Icons.numbers, 'منفذ SIM', _diagnostics.slot?.toString() ?? 'غير متاح', Colors.blueGrey),
        _statusTile(Icons.lock_outline, 'إذن قراءة حالة الهاتف',
            _diagnostics.permissionGranted ? 'ممنوح' : 'غير ممنوح', Colors.orangeAccent),
        _statusTile(Icons.verified_user, 'امتيازات شركة الاتصالات',
            _diagnostics.carrierPrivileges ? 'موجودة' : 'غير ممنوحة لهذا التطبيق', Colors.tealAccent),
        _statusTile(Icons.sim_card_outlined, 'بطاقات UICC المرئية',
            '${_diagnostics.uiccCardsCount < 0 ? 'غير متاح بصلاحية التطبيق' : '${_diagnostics.uiccCardsCount} بطاقة'}', Colors.lightBlueAccent),
        _statusTile(Icons.phonelink, 'eUICC',
            _diagnostics.euiccPresent ? 'موجودة' : 'غير مكتشفة', Colors.purpleAccent),
        _statusTile(Icons.admin_panel_settings, 'صلاحية تفاصيل البطاقة',
            _diagnostics.uiccInfoAccess, Colors.orangeAccent),
        _statusTile(Icons.receipt_long, 'آخر عملية', _operation, Colors.amber),
        if (_diagnostics.error != null)
          _statusTile(Icons.info_outline, 'ملاحظة النظام', _diagnostics.error!, Colors.orangeAccent),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : _refreshDiagnostics,
          icon: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.refresh),
          label: Text(_busy ? 'جارٍ الفحص...' : 'تحديث القراءة'),
        ),
        if (!_diagnostics.permissionGranted) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _requestPermission,
            icon: const Icon(Icons.security),
            label: const Text('طلب إذن قراءة حالة الهاتف'),
          ),
        ],
        const SizedBox(height: 10),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _activationBusy ? null : _runActivationAssistant,
          icon: _activationBusy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.auto_fix_high),
          label: Text(_activationBusy ? 'المحرك يحلل حالة الهاتف...' : 'الفحص الذكي والإصلاح الموجّه'),
        ),
        if (_activationAssessment != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('نتيجة محرك التفعيل الذكي',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(_activationAssessment!.headline),
                  const Divider(),
                  ..._activationAssessment!.findings.map((finding) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.circle, size: 9, color: _severityColor(finding.severity)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(finding.title,
                                style: const TextStyle(fontWeight: FontWeight.bold))),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(finding.detail),
                        if (finding.actions.isNotEmpty)
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: finding.actions.map((action) => TextButton(
                              onPressed: _activationBusy ? null : () => _runRepairAction(action),
                              child: Text(_repairActionLabel(action)),
                            )).toList(growable: false),
                          ),
                      ],
                    ),
                  )),
                  const Divider(),
                  Text('إجراءات آمنة ينفذها التطبيق تلقائياً',
                      style: Theme.of(context).textTheme.titleSmall),
                  ..._activationAssessment!.automaticActions.map((item) =>
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('• $item'),
                      )),
                  const SizedBox(height: 6),
                  const Text(
                    'الإجراءات التي تغيّر إعدادات النظام أو تحتاج صلاحية مشغّل/نظام تُعرض كخطوات منفصلة؛ لا يعلن المحرك نجاح التفعيل دون قراءة تحقق جديدة.',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: _fullDiagnosticBusy ? null : _runFullDiagnostics,
          icon: _fullDiagnosticBusy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.fact_check_outlined),
          label: Text(_fullDiagnosticBusy ? 'جارٍ إعداد التقرير...' : 'تشغيل التشخيص المستقل الكامل'),
        ),
        if (_fullDiagnosticReport != null) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('معيار القبول', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  ..._fullDiagnosticReport!.criteria.map((criterion) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text('${criterion.title}: ${criterion.status.name} — ${criterion.evidence}'),
                  )),
                  const Divider(),
                  Text('DiagnosticSnapshot JSON', style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 6),
                  SelectableText(
                    _fullDiagnosticReport!.toPrettyJson(),
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        const Text(
          'مهم: "جاهزة" تعني أن البطاقة جاهزة لدى الهاتف، ولا تعني وحدها أن المشغّل سجّل الخط. حالة التسجيل تُقرأ بصورة منفصلة من خدمة الشبكة. ظهور LTE لا يثبت تسجيل IMS أو عمل VoLTE؛ يلزم تحقق من النظام والمشغّل.',
        ),
      ]);
}
