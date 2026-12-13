import 'package:flutter/material.dart';

void main() => runApp(const ToolkitMotoApp());

class ToolkitMotoApp extends StatelessWidget {
  const ToolkitMotoApp({super.key});

  @override
  Widget build(BuildContext context) {
    const teal = Color(0xFF0A8F83);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Toolkit Moto',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: teal, brightness: Brightness.dark),
        scaffoldBackgroundColor: const Color(0xFF101820),
        cardTheme: CardThemeData(color: const Color(0xFF1B2732), elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: const Color(0xFF24323E),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)),
      ),
      home: const ToolkitHome(),
    );
  }
}

enum SimMode { iccid, tmsi, autoLte5g, cdma, gsm, sixS, background, reactivate }

extension SimModeLabel on SimMode {
  String get label => switch (this) {
    SimMode.iccid => 'ICCID Mode',
    SimMode.tmsi => 'TMSI LTE / 5G Mode',
    SimMode.autoLte5g => 'Auto LTE / 5G Mode',
    SimMode.cdma => 'CDMA 4G / 5G Mode',
    SimMode.gsm => 'GSM Mode',
    SimMode.sixS => '6S Mode',
    SimMode.background => 'Background Mode',
    SimMode.reactivate => 'Re-Activate',
  };
  String get detail => switch (this) {
    SimMode.iccid => 'عرض/إدخال إعداد ICCID إذا كان ملف الشريحة يدعمه.',
    SimMode.tmsi => 'تشخيص وضع TMSI؛ لا يتم تعديل هوية المشترك.',
    SimMode.autoLte5g => 'فحص توافق الشبكة واختيار الوضع الذي يتيحه النظام.',
    SimMode.cdma => 'عرض توافق CDMA بحسب الهاتف والشبكة.',
    SimMode.gsm => 'تشخيص تسجيل GSM وحالة الخدمة.',
    SimMode.sixS => 'وضع خاص؛ يتطلب تعريفاً موثقاً للشريحة.',
    SimMode.background => 'إعدادات الخلفية المدعومة من ملف الجهاز.',
    SimMode.reactivate => 'إعادة فحص حالة الخدمة دون تجاوز قفل المشغل.',
  };
}

class ToolkitHome extends StatefulWidget {
  const ToolkitHome({super.key});
  @override
  State<ToolkitHome> createState() => _ToolkitHomeState();
}

class _ToolkitHomeState extends State<ToolkitHome> {
  int _tab = 0;
  SimMode _mode = SimMode.iccid;
  final _value = TextEditingController();
  String _operation = 'لم يتم تنفيذ أي عملية';
  String _reader = 'لم يتم فحص قارئ خارجي';
  bool _simDetected = false;

  @override
  void dispose() { _value.dispose(); super.dispose(); }

  void _selectMode(SimMode mode) {
    setState(() { _mode = mode; _tab = 1; _operation = 'تم اختيار ${mode.label}'; });
  }

  void _validateAndContinue() {
    final value = _value.text.trim();
    if (value.isEmpty) {
      setState(() => _operation = 'أدخل قيمة للاختبار أو اتركها فارغة للانتقال إلى التشخيص.');
      return;
    }
    if (value.length > 32 || !RegExp(r'^[0-9A-Za-z*#]+$').hasMatch(value)) {
      setState(() => _operation = 'صيغة الإدخال غير صالحة. استخدم أحرفاً وأرقاماً مسموحة فقط.');
      return;
    }
    setState(() { _operation = 'تم التحقق من صيغة الإدخال محلياً؛ لم تُرسل أي أوامر إلى الشريحة.'; _tab = 2; });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_modesPage(), _configurationPage(), _diagnosticsPage()];
    return Scaffold(
      appBar: AppBar(title: const Text('Toolkit Moto'), centerTitle: false,
        actions: [IconButton(onPressed: () => setState(() { _simDetected = !_simDetected; _operation = 'حالة SIM تجريبية محلية؛ ليست قراءة فعلية من الهاتف.'; }), icon: const Icon(Icons.sim_card))]),
      body: SafeArea(child: IndexedStack(index: _tab, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.tune), label: 'الأوضاع'),
          NavigationDestination(icon: Icon(Icons.edit_note), label: 'الإعداد'),
          NavigationDestination(icon: Icon(Icons.monitor_heart_outlined), label: 'التشخيص'),
        ]),
    );
  }

  Widget _header(String title, String subtitle) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 6), Text(subtitle, style: TextStyle(color: Colors.blueGrey.shade200)),
    ]));

  Widget _modesPage() => ListView(children: [
    _header('أوضاع الشريحة', 'اختر ملفاً لعرض حقوله وقدراته المتاحة.'),
    ...SimMode.values.map((mode) => Card(margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: ListTile(leading: const CircleAvatar(child: Icon(Icons.memory)), title: Text(mode.label),
        subtitle: Text(mode.detail, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right), onTap: () => _selectMode(mode)))),
    const Padding(padding: EdgeInsets.all(18), child: Text('ملاحظة: ظهور الوضع في القائمة لا يعني أن الشريحة أو الشبكة تدعمه.')),
  ]);

  Widget _configurationPage() => ListView(padding: const EdgeInsets.all(18), children: [
    Text('إعداد ${_mode.label}', style: Theme.of(context).textTheme.headlineSmall),
    const SizedBox(height: 8), Text(_mode.detail),
    const SizedBox(height: 22),
    TextField(controller: _value, keyboardType: TextInputType.text,
      decoration: const InputDecoration(labelText: 'قيمة الإعداد', hintText: 'أدخل قيمة اختبار غير حساسة')),
    const SizedBox(height: 10),
    const Text('لا تُدخل IMSI أو مفاتيح المصادقة أو بيانات مشترك حقيقية. هذه النسخة تتحقق محلياً فقط.'),
    const SizedBox(height: 20),
    FilledButton.icon(onPressed: _validateAndContinue, icon: const Icon(Icons.check_circle_outline), label: const Text('تحقق وانتقل للتشخيص')),
    OutlinedButton(onPressed: () => setState(() { _value.clear(); _tab = 0; }), child: const Text('إلغاء والعودة')),
  ]);

  Widget _statusTile(IconData icon, String title, String value, Color color) => Card(
    child: ListTile(leading: Icon(icon, color: color), title: Text(title), subtitle: Text(value)));

  Widget _diagnosticsPage() => ListView(padding: const EdgeInsets.all(18), children: [
    Text('الحالة والتشخيص', style: Theme.of(context).textTheme.headlineSmall),
    const SizedBox(height: 14),
    _statusTile(Icons.sim_card, 'اكتشاف SIM', _simDetected ? 'تبديل تجريبي محلي — غير متصل بواجهة Telephony' : 'لم يتم ربط قارئ SIM بعد', Colors.amber),
    _statusTile(Icons.usb, 'قارئ USB / OTG', _reader, Colors.lightBlue),
    _statusTile(Icons.settings_input_antenna, 'SIM Toolkit', 'يتطلب ربط Android Telephony وواجهات STK المسموح بها', Colors.tealAccent),
    _statusTile(Icons.receipt_long, 'آخر نتيجة', _operation, Colors.orangeAccent),
    const SizedBox(height: 12),
    FilledButton.icon(onPressed: () => setState(() { _reader = 'طبقة اكتشاف USB غير موصولة بعد؛ لم يتم التعرف على قارئ.'; _operation = 'اكتمل فحص واجهة التطبيق فقط، لا يوجد اتصال عتادي.'; }),
      icon: const Icon(Icons.refresh), label: const Text('فحص الاتصالات')),
    const SizedBox(height: 12),
    const Text('هذه مرحلة تأسيس الواجهة. ستظهر حالة نجاح حقيقية فقط بعد تنفيذ اتصال فعلي والتحقق من استجابة الجهاز أو القارئ.'),
  ]);
}
