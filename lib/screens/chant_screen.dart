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
  int _id = 0;
  double _size = 19;
  void _count({bool reset = false}) {
    HapticFeedback.selectionClick();
    widget.store.countTap(_id, reset: reset);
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
          if (!data.hasData) return const SizedBox.shrink();
          final entries = data.data!;
          final row = entries[_id];
          final store = widget.store;
          final theme = Theme.of(context);
          return Column(
            children: [
              Expanded(
                child: ListView(
                  key: ValueKey(_id),
                  padding: const EdgeInsets.all(16),
                  children: [
                    DropdownButton<int>(
                      value: _id,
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
                        if (v != null) setState(() => _id = v);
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
                          onPressed: _size <= 15
                              ? null
                              : () => setState(() => _size -= 2),
                          child: const Text('A-'),
                        ),
                        TextButton(
                          onPressed: _size >= 33
                              ? null
                              : () => setState(() => _size += 2),
                          child: const Text('A+'),
                        ),
                        IconButton(
                          tooltip: 'မှတ်သားမယ်',
                          onPressed: () {
                            store.toggle(_id);
                            setState(() {});
                          },
                          icon: Icon(
                            store.bookmarked(_id)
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
                            fontSize: _size,
                            height: 2,
                          ),
                        ),
                      ),
                    ),
                    Text('အဓိပ္ပာယ်', style: theme.textTheme.titleMedium),
                    Text(
                      row['meaning_mm'],
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: _size - 2,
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
                        onPressed: () => _count(),
                        child: Text('အခေါက်ရေ မှတ်စက်  •  ${store.count(_id)}'),
                      ),
                    ),
                    IconButton(
                      tooltip: 'ပြန်စမယ်',
                      onPressed: () => _count(reset: true),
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
