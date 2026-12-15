import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../services/reminders.dart';
import '../services/analytics_service.dart';

class ReminderScope extends InheritedNotifier<ReminderStore> {
  const ReminderScope({
    super.key,
    required ReminderStore store,
    required super.child,
  }) : super(notifier: store);
  static ReminderStore? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReminderScope>()?.notifier;
}

String _day(DateTime date) => '${date.day}/${date.month}/${date.year}';
void _error(BuildContext context) {
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('အချက်အလက်ကို စစ်ပြီး ထပ်စမ်းကြည့်ပါ။')),
    );
  }
}

Future<void> transferReminders(
  BuildContext context,
  ReminderStore store,
  bool restore,
) async {
  try {
    if (!restore) {
      await FilePicker.saveFile(
        fileName: 'ShweYat-reminders.json',
        bytes: utf8.encode(store.backup()),
      );
      return;
    }
    final picked = await FilePicker.pickFiles();
    if (picked.isEmpty || !context.mounted) return;
    if ((await picked.single.length() ?? 0) > 3000000) {
      throw const FormatException();
    }
    final data = utf8.decode(await picked.single.readAsBytes());
    if (!context.mounted) return;
    final count = ReminderStore.decode(data).length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ပြန်ထည့်မလား။'),
        content: Text(
          'လက်ရှိ သတိပေးချက် ${store.items.length} ခုကို ဒီဖိုင်ထဲက $count ခုနဲ့ အစားထိုးပါမယ်။',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('မလုပ်တော့ပါ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('အစားထိုးမယ်'),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await store.restore(data);
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('ပြန်ထည့်ပြီးပါပြီ။')));
      }
    }
  } catch (_) {
    if (context.mounted) _error(context);
  }
}

class ReminderLink extends StatelessWidget {
  const ReminderLink(this.day, {super.key, this.today = false});
  final DateTime day;
  final bool today;
  @override
  Widget build(BuildContext context) {
    final store = ReminderScope.of(context);
    if (store == null) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const Icon(Icons.notifications_none),
        title: Text(
          today ? 'ယနေ့ သတိပေးချက်များ' : '${_day(day)} • သတိပေးချက်များ',
        ),
        trailing: Badge.count(
          count: store.count(day),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
        onTap: () {
          LocalAnalyticsService().logEvent('reminders');
          Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => ReminderScreen(store, day)),
          );
        },
      ),
    );
  }
}

class ReminderScreen extends StatelessWidget {
  const ReminderScreen(this.store, this.day, {super.key});
  final ReminderStore store;
  final DateTime day;
  Future<void> _edit(BuildContext context, [Reminder? old]) async {
    final entry = await Navigator.push<Reminder>(
      context,
      MaterialPageRoute(builder: (_) => _Editor(day, old)),
    );
    if (entry == null) return;
    try {
      await store.put(entry);
    } catch (_) {
      if (context.mounted) _error(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ကိုယ်ပိုင်သတိပေးချက်များ')),
    body: ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final now = DateTime.now();
        final rows = [for (final r in store.items) (r, r.next(now))]
          ..sort((a, b) {
            final priority =
                (a.$1.occurs(day) ? 0 : 1) - (b.$1.occurs(day) ? 0 : 1);
            return priority != 0
                ? priority
                : (a.$2 ?? DateTime(2300)).compareTo(b.$2 ?? DateTime(2300));
          });
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FilledButton.icon(
              onPressed: () => _edit(context),
              icon: const Icon(Icons.add),
              label: Text('${_day(day)} အတွက် ထည့်မယ်'),
            ),
            const SizedBox(height: 16),
            if (rows.isEmpty) const Text('သတိပေးချက် မရှိသေးပါ။'),
            for (final (r, next) in rows)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  isThreeLine: true,
                  title: Text(r.title),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${Reminder.categories[r.category]} • ${r.repeat.label}',
                      ),
                      Text(_day(next ?? r.date)),
                      Chip(
                        label: Text(
                          next == null
                              ? 'ကျော်လွန်ပြီး'
                              : daysUntil(next, now) == 0
                              ? 'ယနေ့'
                              : '${daysUntil(next, now)} ရက်လို',
                        ),
                      ),
                    ],
                  ),
                  onTap: () => _edit(context, r),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'ဖျက်မယ်',
                    onPressed: () async {
                      final confirm = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('သတိပေးချက် ဖျက်မလား။'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('မဖျက်တော့ပါ'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('ဖျက်မယ်'),
                            ),
                          ],
                        ),
                      );
                      if (confirm == true && context.mounted) {
                        try {
                          await store.remove(r.id);
                        } catch (_) {
                          if (context.mounted) _error(context);
                        }
                      }
                    },
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _Editor extends StatefulWidget {
  const _Editor(this.day, this.old);
  final DateTime day;
  final Reminder? old;
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final title = TextEditingController(text: widget.old?.title);
  late DateTime date = widget.old?.date ?? widget.day;
  late int category = widget.old?.category ?? 5, lead = widget.old?.lead ?? 0;
  late RepeatRule repeat = widget.old?.repeat ?? RepeatRule.once;
  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  Widget _choose<T extends Object>(
    String label,
    T value,
    Map<T, String> values,
    ValueChanged<T> change,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: DropdownButtonFormField<T>(
      decoration: InputDecoration(labelText: label),
      isExpanded: true,
      initialValue: value,
      items: [
        for (final e in values.entries)
          DropdownMenuItem(value: e.key, child: Text(e.value)),
      ],
      onChanged: (v) => setState(() => change(v!)),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('သတိပေးချက်')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          controller: title,
          maxLength: 100,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'ခေါင်းစဉ် / မှတ်စု'),
        ),
        ListTile(
          title: Text(_day(date)),
          trailing: const Icon(Icons.calendar_today),
          onTap: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: date,
              firstDate: DateTime(1900),
              lastDate: DateTime(2200, 12, 31),
            );
            if (d != null && mounted) setState(() => date = d);
          },
        ),
        _choose(
          'အမျိုးအစား',
          category,
          Reminder.categories.asMap(),
          (v) => category = v,
        ),
        _choose('ထပ်မံသတိပေးရန်', repeat, {
          for (final r in RepeatRule.values) r: r.label,
        }, (v) => repeat = v),
        _choose('ကြိုတင်အသိပေးရန်', lead, {
          for (final n in Reminder.leads) n: n == 0 ? 'ထိုနေ့' : '$n ရက်အလို',
        }, (v) => lead = v),
        const Text(
          'မနက် ၈ နာရီတွင် အသိပေးပါမယ်။ ကိုယ်ပိုင်မှတ်စုကို ဖုန်းမျက်နှာပြင်မှာ မပြပါ။',
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () {
            if (title.text.trim().isEmpty) {
              _error(context);
              return;
            }
            Navigator.pop(
              context,
              Reminder(
                widget.old?.id ??
                    DateTime.now().microsecondsSinceEpoch.toString(),
                title.text.trim(),
                date,
                category: category,
                repeat: repeat,
                lead: lead,
              ),
            );
          },
          child: const Text('သိမ်းမယ်'),
        ),
      ],
    ),
  );
}
