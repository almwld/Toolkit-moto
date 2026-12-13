import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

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

enum SimMode { cardInfo, networkRegistration, autoNetwork, cdma, gsm, unverifiedProfile, backgroundServices, reactivate }

extension SimModeLabel on SimMode {
  String get label => switch (this) {
        SimMode.cardInfo => 'معلومات البطاقة المتاحة',
        SimMode.networkRegistration => 'حالة تسجيل الشبكة',
        SimMode.autoNetwork => 'شبكة الهاتف التلقائية',
        SimMode.cdma => 'CDMA',
        SimMode.gsm => 'GSM / LTE',
        SimMode.unverifiedProfile => 'ملف غير موثق',
        SimMode.backgroundServices => 'خدمات الاتصالات الخلفية',
        SimMode.reactivate => 'إعادة فحص التسجيل',
      };

  String get detail => switch (this) {
        SimMode.cardInfo => 'عرض حالة البطاقة ومعلومات UICC الأساسية التي يسمح Android بقراءتها؛ لا يعرض ICCID أو IMSI.',
        SimMode.networkRegistration => 'قراءة حالة خدمة الهاتف على الشبكة؛ لا يقرأ التطبيق هوية TMSI ولا يفرضها.',
        SimMode.autoNetwork => 'عرض نوع شبكة البيانات الذي اختاره نظام الهاتف؛ لا يغيّر التطبيق إعدادات المودم.',
        SimMode.cdma => 'عرض التوافق الذي يتيحه مودم الهاتف والشبكة.',
        SimMode.gsm => 'تشخيص حالة SIM وتسجيل خدمة الهاتف.',
        SimMode.unverifiedProfile => 'ملف غير موثق؛ لن يتم إرسال أوامر SIM أو STK غير معروفة.',
        SimMode.backgroundServices => 'عرض حالة خدمات الاتصالات التي يتيحها Android للتطبيق.',
        SimMode.reactivate => 'إعادة قراءة حالة البطاقة والخدمة من Android.',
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
        error: message,
      );
}

class ToolkitHome extends StatefulWidget {
  const ToolkitHome({super.key});

  @override
  State<ToolkitHome> createState() => _ToolkitHomeState();
}

class _ToolkitHomeState extends State<ToolkitHome> {
  static const _channel = MethodChannel('com.toolkitmoto/telephony');
  int _tab = 0;
  SimMode _mode = SimMode.cardInfo;
  SimDiagnostics _diagnostics = SimDiagnostics.unavailable();
  bool _busy = false;
  String _operation = 'لم تبدأ قراءة الشريحة بعد';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshDiagnostics());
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

  Future<void> _requestPermission() async {
    try {
      final granted = await _channel.invokeMethod<bool>('requestPhoneStatePermission') ?? false;
      if (!mounted) return;
      if (granted) {
        await _refreshDiagnostics();
      } else {
        setState(() => _operation = 'لم يتم منح إذن حالة الهاتف');
      }
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() => _operation = error.message ?? 'تعذر طلب الإذن');
    } on MissingPluginException {
      if (!mounted) return;
      setState(() => _operation = 'طبقة Android الأصلية غير مدمجة بعد');
    }
  }

  void _selectMode(SimMode mode) {
    setState(() {
      _mode = mode;
      _tab = 1;
      _operation = 'تم اختيار: ${mode.label}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_modesPage(), _configurationPage(), _diagnosticsPage()];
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

  Widget _configurationPage() => ListView(padding: const EdgeInsets.all(18), children: [
        Text('تهيئة ${_mode.label}', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Text(_mode.detail),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('ملف يمن موبايل 4G', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 8),
              const Text('APN: ymdata'),
              const Text('اسم المستخدم: ymdata'),
              const Text('كلمة المرور: ymdata'),
              const SizedBox(height: 8),
              const Text('أدخل هذه القيم يدوياً من إعدادات نقاط الوصول إذا كانت مطلوبة. التطبيق لا يغيّر APN أو إعدادات المشغّل تلقائياً.'),
              const SizedBox(height: 8),
              const Text('لتفعيل VoLTE على الخط: أرسل VoLTE إلى 123 مجاناً، ثم تحقق من ظهور خيار مكالمات 4G ومن دعم نسخة النظام للشبكة.'),
            ]),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.sim_card_outlined),
            title: const Text('حالة الشريحة الحالية'),
            subtitle: Text(_diagnostics.simState),
            trailing: Icon(
              _diagnostics.simPresent ? Icons.check_circle : Icons.info_outline,
              color: _diagnostics.simPresent ? Colors.greenAccent : Colors.orangeAccent,
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : _refreshDiagnostics,
          icon: const Icon(Icons.sync),
          label: const Text('قراءة الشريحة من الهاتف'),
        ),
        const SizedBox(height: 10),
        const Text(
          'لا تطلب هذه الشاشة IMSI أو مفاتيح المصادقة أو PIN/PUK. تهيئة ملفات SIM الداخلية وأوامر STK الخاصة تتطلب صلاحيات المشغّل أو دعماً موثقاً من البطاقة.',
        ),
      ]);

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
        _statusTile(Icons.signal_cellular_alt, 'نوع شبكة البيانات', _diagnostics.dataNetworkType, Colors.lightBlueAccent),
        _statusTile(Icons.call, 'تسجيل IMS / VoLTE', 'غير متاح لصلاحيات هذا التطبيق؛ يلزم تحقق من النظام والمشغّل', Colors.orangeAccent),
        _statusTile(Icons.business, 'مشغل الشبكة', _diagnostics.carrier, Colors.purpleAccent),
        _statusTile(Icons.numbers, 'منفذ SIM', _diagnostics.slot?.toString() ?? 'غير متاح', Colors.blueGrey),
        _statusTile(Icons.lock_outline, 'إذن قراءة حالة الهاتف',
            _diagnostics.permissionGranted ? 'ممنوح' : 'غير ممنوح', Colors.orangeAccent),
        _statusTile(Icons.verified_user, 'امتيازات شركة الاتصالات',
            _diagnostics.carrierPrivileges ? 'موجودة' : 'غير ممنوحة لهذا التطبيق', Colors.tealAccent),
        _statusTile(Icons.sim_card_outlined, 'بطاقات UICC المرئية',
            '${_diagnostics.uiccCardsCount} بطاقة', Colors.lightBlueAccent),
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
        const SizedBox(height: 12),
        const Text(
          'مهم: "جاهزة" تعني أن البطاقة جاهزة لدى الهاتف، ولا تعني وحدها أن المشغّل سجّل الخط. حالة التسجيل تُقرأ بصورة منفصلة من خدمة الشبكة. ظهور LTE لا يثبت تسجيل IMS أو عمل VoLTE؛ يلزم تحقق من النظام والمشغّل.',
        ),
      ]);
}
