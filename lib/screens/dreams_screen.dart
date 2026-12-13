import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../core/myanmar_calendar/myanmar_date.dart';
import '../services/dream_service.dart';
import '../theme/app_theme.dart';

/// Full Week 4 Offline Dream Dictionary tab:
/// - 180 original Burmese entries with automatic Zawgyi -> Unicode search
/// - Popular quick-search tags + category filter chips
/// - Auto-focuses search bar when navigated from Home Screen's Quick Search
/// - Logs zero-result queries locally via `MissingDreamLogger`
class DreamsScreen extends StatefulWidget {
  const DreamsScreen({
    super.key,
    required this.dreamService,
    required this.focusRequestToken,
  });

  final DreamService dreamService;

  /// Incremented by `MainShell` when the user taps Home's Quick Dream Search bar.
  final int focusRequestToken;

  @override
  State<DreamsScreen> createState() => _DreamsScreenState();
}

class _DreamsScreenState extends State<DreamsScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _missingLogDebounce;

  String _query = '';
  String? _selectedCategory;
  String? _lastLoggedQuery;

  static const List<String> _popularTags = <String>[
    'မြွေ',
    'ရေ',
    'ငွေ',
    'သွားကျိုး',
    'မီး',
    'ပျံသန်း',
    'ရွှေ',
    'ဘုရား',
  ];

  @override
  void didUpdateWidget(covariant DreamsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.focusRequestToken != oldWidget.focusRequestToken) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _searchFocusNode.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    _missingLogDebounce?.cancel();
    _controller.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _setQuery(String value) {
    setState(() {
      _query = value;
      _controller.text = value;
      _controller.selection = TextSelection.collapsed(offset: value.length);
    });
    _scheduleMissingCheck(value);
  }

  void _onChanged(String value) {
    setState(() => _query = value);
    _scheduleMissingCheck(value);
  }

  void _scheduleMissingCheck(String value) {
    _missingLogDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) return;

    _missingLogDebounce = Timer(const Duration(milliseconds: 800), () {
      _logIfEmpty(trimmed);
    });
  }

  void _logIfEmpty(String query) {
    if (query.length < 2 || query == _lastLoggedQuery) return;
    final hits = widget.dreamService.search(query);
    if (hits.isEmpty) {
      _lastLoggedQuery = query;
      widget.dreamService.logZeroResultQuery(query);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor =
        isDark ? ShweYatColors.borderDark : ShweYatColors.borderLight;

    final entries = widget.dreamService.search(
      _query,
      category: _selectedCategory,
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'အိမ်မက် အဓိပ္ပာယ်',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${MyanmarDate.toMyanmarDigits(entries.length)} ခု',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: isDark
                          ? ShweYatColors.goldMuted
                          : ShweYatColors.tealDeep,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Text(
                'Unicode / Zawgyi နှစ်မျိုးလုံး Offline ရှာနိုင်သည်',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 12),

              // Search Input
              TextField(
                controller: _controller,
                focusNode: _searchFocusNode,
                onChanged: _onChanged,
                onSubmitted: (v) => _logIfEmpty(v.trim()),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'ဥပမာ - မြွေ၊ ရေ၊ သွားကျိုး၊ ရွှေ...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () => _setQuery(''),
                          icon: const Icon(Icons.close_rounded, size: 18),
                          tooltip: 'ရှင်းလင်းမည်',
                        )
                      : null,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),

              const SizedBox(height: 10),

              // Popular Quick-Search Tags
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _popularTags.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, idx) {
                    final tag = _popularTags[idx];
                    final selected = _query == tag;
                    return ChoiceChip(
                      label: Text(tag),
                      selected: selected,
                      onSelected: (_) => _setQuery(selected ? '' : tag),
                      selectedColor: ShweYatColors.tealDeep,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? Colors.white
                            : theme.colorScheme.onSurface,
                      ),
                      side: BorderSide(
                        color: selected ? ShweYatColors.tealDeep : borderColor,
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 8),

              // Category Filter Chips
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.dreamService.categories.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, idx) {
                    final isAll = idx == 0;
                    final label = isAll
                        ? 'အားလုံး'
                        : widget.dreamService.categories[idx - 1];
                    final selected =
                        isAll ? _selectedCategory == null : _selectedCategory == label;
                    return FilterChip(
                      label: Text(label),
                      selected: selected,
                      onSelected: (_) {
                        setState(() {
                          _selectedCategory = isAll ? null : label;
                        });
                      },
                      selectedColor: isDark
                          ? ShweYatColors.goldMuted.withValues(alpha: 0.22)
                          : ShweYatColors.goldSoft,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? (isDark
                                ? ShweYatColors.goldMuted
                                : ShweYatColors.tealDark)
                            : theme.textTheme.bodySmall?.color,
                      ),
                      side: BorderSide(
                        color: selected
                            ? ShweYatColors.goldMuted.withValues(alpha: 0.6)
                            : borderColor,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),

        // Results List
        Expanded(
          child: entries.isEmpty
              ? ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          children: [
                            Icon(
                              Icons.nights_stay_outlined,
                              size: 32,
                              color: isDark
                                  ? ShweYatColors.goldMuted
                                  : ShweYatColors.tealDeep,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              '"$_query" နှင့်ပတ်သက်သော အိမ်မက် မတွေ့သေးပါ',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'နောက်ဗားရှင်းတွင် ထပ်ဖြည့်ပေးနိုင်ရန် မှတ်တမ်းတင်ထားပါမည်။ အခြားစကားလုံးတိုဖြင့်လည်း ရှာကြည့်နိုင်ပါသည်။',
                              style: theme.textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                            if (_selectedCategory != null) ...[
                              const SizedBox(height: 12),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _selectedCategory = null),
                                child: const Text('ကဏ္ဍအားလုံးတွင် ပြန်ရှာမည်'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: entries.length + 1,
                  itemBuilder: (context, index) {
                    if (index == entries.length) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 8),
                        child: Text(
                          'မှတ်ချက် — ${widget.dreamService.disclaimer}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall,
                        ),
                      );
                    }
                    final d = entries[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      d.title,
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? ShweYatColors.goldMuted
                                            : ShweYatColors.tealDeep,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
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
                    );
                  },
                ),
        ),
      ],
    );
  }
}
