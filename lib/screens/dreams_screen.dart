import 'package:material_ui/material_ui.dart';
import '../services/starter_data_service.dart';
import '../theme/app_theme.dart';

/// Week 1 Dream Dictionary tab (reads starter entries from `assets/data/dreams_sample.json`).
/// Full 150–200 entries + Zawgyi/Unicode normalization will be built in Week 4.
class DreamsScreen extends StatefulWidget {
  const DreamsScreen({
    super.key,
    required this.starterData,
  });

  final StarterDataService starterData;

  @override
  State<DreamsScreen> createState() => _DreamsScreenState();
}

class _DreamsScreenState extends State<DreamsScreen> {
  final TextEditingController _controller = TextEditingController();
  String _query = '';

  static const List<String> _popularTags = <String>[
    'မြွေ',
    'ရေ',
    'ငွေ',
    'သွားကျိုး',
    'မီး',
    'ပျံသန်း',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    setState(() {
      _query = value;
      _controller.text = value;
      _controller.selection = TextSelection.collapsed(offset: value.length);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final trimmed = _query.trim().toLowerCase();

    final entries = trimmed.isEmpty
        ? widget.starterData.dreams
        : widget.starterData.dreams.where((d) {
            return d.title.toLowerCase().contains(trimmed) ||
                d.meaning.toLowerCase().contains(trimmed) ||
                d.synonyms.any((s) => s.toLowerCase().contains(trimmed));
          }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'အိမ်မက် အဓိပ္ပာယ်',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            'Offline အိမ်မက် အဘိဓာန် (Week 4 တွင် အချက် ၁၅၀–၂၀၀ နှင့် Zawgyi/Unicode ရှာဖွေမှု ထပ်ဖြည့်မည်)',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _controller,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'ဥပမာ - မြွေ၊ ရေ၊ သွားကျိုး...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      onPressed: () => _setQuery(''),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    )
                  : null,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),

          const SizedBox(height: 10),

          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _popularTags.map((tag) {
              final selected = _query == tag;
              return ChoiceChip(
                label: Text(tag),
                selected: selected,
                onSelected: (_) => _setQuery(selected ? '' : tag),
                selectedColor: ShweYatColors.tealDeep,
                showCheckmark: false,
                labelStyle: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color:
                      selected ? Colors.white : theme.colorScheme.onSurface,
                ),
                side: BorderSide(
                  color: selected
                      ? ShweYatColors.tealDeep
                      : (isDark
                          ? ShweYatColors.borderDark
                          : ShweYatColors.borderLight),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 14),

          if (entries.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: Column(
                    children: [
                      Text(
                        '"$_query" နှင့်ပတ်သက်သော အိမ်မက် မတွေ့သေးပါ',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'နောက်ဗားရှင်းတွင် ထပ်ဖြည့်ပေးပါမည်။',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            ...entries.map(
              (d) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                d.title,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? ShweYatColors.goldMuted
                                      : ShweYatColors.tealDeep,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF263333)
                                    : ShweYatColors.cream,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                d.category,
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          d.meaning,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
