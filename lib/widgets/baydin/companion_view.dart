import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/baydin/companion.dart';
import '../../core/myanmar_calendar/myanmar_calendar_engine.dart';
import '../../models/user_profile.dart';
import '../../services/ad_service.dart';
import 'export.dart';

String _month(DateTime d) =>
    '${MyanmarCalendarEngine.gregorianMonthNameMm(d.month)} ${d.year}';
String _label(DateTime d) =>
    '${d.day} ${_month(d)} • ${MyanmarCalendarEngine.fromGregorian(d).weekdayNameMm}';

class CompanionView extends StatefulWidget {
  const CompanionView(
    this.sign,
    this.id,
    this.ads,
    this.prefs, {
    super.key,
    required this.yearly,
  });
  final MyanmarSign sign;
  final String id;
  final AdService ads;
  final SharedPreferences prefs;
  final bool yearly;
  @override
  State<CompanionView> createState() => _CompanionViewState();
}

class _CompanionViewState extends State<CompanionView>
    with WidgetsBindingObserver {
  Timer? _rollover;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resetTimer();
  }

  void _resetTimer() {
    _rollover?.cancel();
    final now = DateTime.now();
    _rollover = Timer(
      DateTime(now.year, now.month, now.day + 1).difference(now),
      _refresh,
    );
  }

  void _refresh() {
    if (!mounted) return;
    setState(() {});
    _resetTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  @override
  void dispose() {
    _rollover?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Occasion event = Occasion.wedding;
  int offset = 0;
  bool busy = false;
  Future<void> _unlock(String key, String value) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (await unlock(context, widget.ads)) {
        final stored = await widget.prefs.setString(
          key,
          widget.yearly
              ? DateTime.now().toIso8601String().split('T').first
              : value,
        );
        if (!stored) throw StateError('storage');
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('သိမ်းမရသေးပါ။ နောက်မှ ထပ်စမ်းကြည့်ပါ။'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final months = List.generate(6, (i) => DateTime(now.year, now.month + i));
    final month = months[offset];
    final year = widget.yearly;
    final key = year
        ? 'annual_${widget.id}'
        : 'finder_${widget.id}_${month.month}';
    final value = year
        ? now.toIso8601String().split('T').first
        : '${month.year}';
    final open = widget.prefs.getString(key) == value;
    final dates = year
        ? <DayChoice>[]
        : auspiciousDays(widget.sign, event, month, now);
    final readings = outlook(widget.sign, now.year);
    final best = readings.reduce((a, b) => a.score >= b.score ? a : b);
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(year ? 'လစဉ်နှင့် နှစ်စဉ်' : 'ရက်ကောင်းရွေးစက်'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(widget.sign.fullNameMm, style: theme.titleMedium),
            const SizedBox(height: 12),
            if (!year) ...[
              DropdownButton<Occasion>(
                isExpanded: true,
                value: event,
                items: [
                  for (final e in Occasion.values)
                    DropdownMenuItem(value: e, child: Text(e.label)),
                ],
                onChanged: busy ? null : (e) => setState(() => event = e!),
              ),
              DropdownButton<int>(
                isExpanded: true,
                value: offset,
                items: [
                  for (final (i, m) in months.indexed)
                    DropdownMenuItem(value: i, child: Text(_month(m))),
                ],
                onChanged: busy ? null : (i) => setState(() => offset = i!),
              ),
              const Text(
                'ပြဿဒါး၊ ဝါရမိတ္တုနှင့် အတွင်းရန်ရက်များကို ဖယ်ပြီး စီထားပါတယ်။',
              ),
              if (dates.isEmpty)
                const Text(
                  'ဒီလမှာ ကိုက်ညီတဲ့ရက် မကျန်တော့ပါ။ နောက်လကို ရွေးကြည့်ပါ။',
                ),
              for (final day in dates.take(open ? dates.length : 3))
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    title: Text(_label(day.date)),
                    subtitle: Text(day.reason, style: theme.bodyMedium),
                  ),
                ),
              if (dates.isNotEmpty)
                ReadingShare(event.label, [
                  widget.sign.fullNameMm,
                  for (final day in dates.take(3))
                    '${_label(day.date)}\n${day.reason}',
                ]),
            ] else ...[
              Text('${now.year} • တစ်နှစ်တာ အလားအလာ', style: theme.titleSmall),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in readings)
                    Chip(label: Text('${m.month} လ • ${m.score}%')),
                ],
              ),
              const SizedBox(height: 12),
              if (open)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    'တစ်နှစ်တာ အနှစ်ချုပ် • ${MyanmarCalendarEngine.gregorianMonthNameMm(best.month)}လမှာ အမှတ်အမြင့်ဆုံးပါ။ ${best.focus} ဖြစ်လို့ ဒီလအတွက် ရည်ရွယ်ချက်လေးတစ်ခု ကြိုရွေးထားပါ။',
                  ),
                ),
              for (final m in [
                readings[now.month - 1],
                if (open) ...readings.where((m) => m.month != now.month),
              ])
                Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${MyanmarCalendarEngine.gregorianMonthNameMm(m.month)} • ${m.score}%',
                          style: theme.titleMedium,
                        ),
                        Text(m.focus, style: theme.titleSmall),
                        for (final line in [
                          'အလုပ် • ${m.work}',
                          'ဆက်ဆံရေး • ${m.love}',
                          'ကိုယ့်အတွက် • ${m.care}',
                        ])
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              line,
                              style: theme.bodyMedium?.copyWith(height: 1.55),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
            if (!open && (year || dates.length > 3))
              FilledButton(
                onPressed: busy ? null : () => _unlock(key, value),
                child: Text(
                  year
                      ? 'ကြော်ငြာကြည့်ပြီး ၁၂ လစာ အသေးစိတ်ကို ယနေ့အတွက် ဖွင့်မယ်'
                      : 'ကြော်ငြာကြည့်ပြီး ဒီလရဲ့ ကျန် ${dates.length - 3} ရက်ကို ဖွင့်မယ်',
                  textAlign: TextAlign.center,
                ),
              ),
            const Disclaimer(),
          ],
        ),
      ),
    );
  }
}
