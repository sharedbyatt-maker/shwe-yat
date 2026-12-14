import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/baydin_store.dart';

class ChantScreen extends StatefulWidget {
  const ChantScreen(this.store, {super.key});
  final BaydinStore store;
  @override
  State<ChantScreen> createState() => _ChantScreenState();
}

class _ChantScreenState extends State<ChantScreen> {
  late final _readings = loadReadings(DefaultAssetBundle.of(context), 'daily_chants');
  int? _selection;

  void _resize(int step) {
    widget.store.resize(widget.store.textSize + step);
    setState(() {});
  }

  Future<void> _reset(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('အခေါက်ရေ ပြန်စမလား'),
        content: Text('ယခုမှတ်ထားတဲ့ ${widget.store.count(id)} ခေါက်ကို ဖျက်ပါမယ်။'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('မဖျက်တော့ပါ')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('ပြန်စမယ်')),
        ],
      ),
    );
    if (mounted && confirmed == true) _count(id, reset: true);
  }

  void _count(int id, {bool reset = false}) {
    HapticFeedback.selectionClick();
    widget.store.countTap(id, reset: reset);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('နေ့စဉ် ဂါထာတော်များ')),
    body: SafeArea(
      child: FutureBuilder<List<Entry>>(
        future: _readings,
        builder: (context, data) {
          if (data.hasError) {
            return const Center(child: Text('စာသား ဖတ်မရသေးပါ။'));
          }
          if (!data.hasData) return const Center(child: CircularProgressIndicator());
          final entries = data.data!;
          final store = widget.store;
          final id = _selection ?? store.lastChant(entries.length);
          final size = store.textSize.toDouble();
          final row = entries[id];
          final theme = Theme.of(context);
          return Column(
            children: [
              Expanded(
                child: ListView(
                  key: ValueKey(id),
                  padding: const EdgeInsets.all(16),
                  children: [
                    DropdownButton<int>(
                      value: id,
                      isExpanded: true,
                      itemHeight: null,
                      items: [
                        for (int i = 0; i < entries.length; i++)
                          DropdownMenuItem(
                            value: i,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Text(
                                '${store.bookmarked(i) ? "★ " : ""}${entries[i]['title']}',
                              ),
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        store.selectChant(v);
                        setState(() => _selection = v);
                      },
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            row['category'],
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                        TextButton(
                          onPressed: size <= 15
                              ? null
                              : () => _resize(-2),
                          child: const Text('A-'),
                        ),
                        TextButton(
                          onPressed: size >= 33
                              ? null
                              : () => _resize(2),
                          child: const Text('A+'),
                        ),
                        IconButton(
                          tooltip: 'မှတ်သားမယ်',
                          onPressed: () {
                            store.toggle(id);
                            setState(() {});
                          },
                          icon: Icon(
                            store.bookmarked(id)
                                ? Icons.bookmark
                                : Icons.bookmark_border,
                          ),
                        ),
                      ],
                    ),
                    Text(row['benefit'], style: theme.textTheme.bodySmall),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(
                          row['pali_or_text'],
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontSize: size,
                            height: 2,
                          ),
                        ),
                      ),
                    ),
                    Text('အဓိပ္ပာယ်', style: theme.textTheme.titleMedium),
                    Text(
                      row['meaning_mm'],
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: size - 2,
                        height: 1.8,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _count(id),
                        child: Text('အခေါက်ရေ မှတ်စက်  •  ${store.count(id)}'),
                      ),
                    ),
                    IconButton(
                      tooltip: 'ပြန်စမယ်',
                      onPressed: store.count(id) == 0 ? null : () => _reset(id),
                      icon: const Icon(Icons.refresh),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
