import 'package:material_ui/material_ui.dart';

import '../services/analytics_service.dart';
import '../services/crash_monitor_service.dart';

class DiagnosticsScreen extends StatefulWidget {
  const DiagnosticsScreen({super.key});
  @override
  State<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends State<DiagnosticsScreen> {
  final monitor = CrashMonitorService();
  Map<String, int> counts = {};
  List<String> errors = [];
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final metrics = await LocalAnalyticsService().getEventCounts();
    final codes = await monitor.read();
    if (mounted) {
      setState(() {
        counts = metrics;
        errors = codes;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Diagnostics')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'ဤစက်မှာသာ သိမ်းထားသော အသုံးပြုမှုအရေအတွက်နှင့် နောက်ဆုံး အမှားအမျိုးအစားများ',
        ),
        const SizedBox(height: 16),
        if (errors.isEmpty) const Text('အမှားမှတ်တမ်း မရှိပါ။'),
        for (final code in errors)
          ListTile(leading: const Icon(Icons.info_outline), title: Text(code)),
        for (final e in counts.entries)
          ListTile(title: Text(e.key), trailing: Text('${e.value}')),
        OutlinedButton(
          onPressed: () async {
            await monitor.clear();
            await LocalAnalyticsService.clear();
            await _load();
          },
          child: const Text('မှတ်တမ်းများ ရှင်းမယ်'),
        ),
      ],
    ),
  );
}
