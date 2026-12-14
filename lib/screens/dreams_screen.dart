import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/myanmar_calendar/myanmar_date.dart';
import '../services/ad_service.dart';
import '../services/dream_service.dart';
import '../theme/app_theme.dart';

/// Pro Offline Dream Dictionary tab (480+ original entries):
/// - Zawgyi/Unicode search + popular quick-search tags
/// - Recent Searches bar (max 6)
/// - Bookmark/Save toggle on each dream card + "သိမ်းထားသည်" filter chip
/// - 10 category filter chips + debounced missing-query logging
class DreamsScreen extends StatefulWidget {
  const DreamsScreen({
    super.key,
    required this.dreamService,
    this.ads,
    required this.focusRequestToken,
  });

  final DreamService dreamService;
  final AdService? ads;

  /// Incremented by `MainShell` when the user taps Home's Quick Dream Search bar.
  final int focusRequestToken;

  @override
  State<DreamsScreen> createState() => _DreamsScreenState();
}

class _DreamsScreenState extends State<DreamsScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _searchDebounce;
  bool _opening = false;
  Future<void> _open(String title, String meaning) async {
    if (_opening) return;
    _opening = true;
    try {
      await widget.ads?.beforeDream();
      if (!mounted) return;
      widget.ads?.completedAction();
      await showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        showDragHandle: true,
        builder: (context) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              Text(meaning, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 20),
              Text(
                widget.dreamService.disclaimer,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
    } finally {
      _opening = false;
    }
  }

  String _query = '';
  String? _selectedCategory;
  bool _onlyBookmarked = false;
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
    _searchDebounce?.cancel();
    _controller.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _setQuery(String value, {bool saveRecent = false}) {
    setState(() {
      _query = value;
      _controller.text = value;
      _controller.selection = TextSelection.collapsed(offset: value.length);
    });
    if (saveRecent && value.trim().length >= 2) {
      widget.dreamService.recordRecentSearch(value).then((_) {
        if (mounted) setState(() {});
      });
    }
    _scheduleSearchSideEffects(value);
  }

  void _onChanged(String value) {
    setState(() => _query = value);
    _scheduleSearchSideEffects(value);
  }

  void _scheduleSearchSideEffects(String value) {
    _searchDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) return;

    _searchDebounce = Timer(const Duration(milliseconds: 900), () {
      _commitSearchQuery(trimmed);
    });
  }

  Future<void> _commitSearchQuery(String query) async {
    if (query.length < 2) return;
    await widget.dreamService.recordRecentSearch(query);
    if (mounted) setState(() {});

    if (query == _lastLoggedQuery) return;
    final hits = widget.dreamService.search(query);
    if (hits.isEmpty) {
      _lastLoggedQuery = query;
      await widget.dreamService.logZeroResultQuery(query);
    }
  }

  Future<void> _toggleBookmark(String id) async {
    await widget.dreamService.toggleBookmark(id);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark
        ? ShweYatColors.borderDark
        : ShweYatColors.borderLight;
    final accentColor = isDark
        ? ShweYatColors.goldMuted
        : ShweYatColors.tealDeep;

    final entries = widget.dreamService.search(
      _query,
      category: _selectedCategory,
      onlyBookmarked: _onlyBookmarked,
    );
    final recent = widget.dreamService.recentSearches;
    final bookmarkCount = widget.dreamService.bookmarkedIds.length;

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
                      color: accentColor,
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
                onSubmitted: (v) => _commitSearchQuery(v.trim()),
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
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),

              // Recent Searches Bar (max 6)
              if (recent.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      'မကြာသေးမီ ရှာဖွေမှုများ',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () async {
                        await widget.dreamService.clearRecentSearches();
                        if (mounted) setState(() {});
                      },
                      child: Text(
                        'ရှင်းမည်',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: accentColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                SizedBox(
                  height: 30,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: recent.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (context, idx) {
                      final term = recent[idx];
                      return ActionChip(
                        label: Text(term),
                        onPressed: () => _setQuery(term),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        labelStyle: const TextStyle(fontSize: 11),
                        side: BorderSide(color: borderColor),
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 8),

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
                      onSelected: (_) =>
                          _setQuery(selected ? '' : tag, saveRecent: !selected),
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

              // Category Filter Chips + Saved ("သိမ်းထားသည်") Chip
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.dreamService.categories.length + 2,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, idx) {
                    if (idx == 0) {
                      final selected =
                          !_onlyBookmarked && _selectedCategory == null;
                      return FilterChip(
                        label: const Text('အားလုံး'),
                        selected: selected,
                        onSelected: (_) {
                          setState(() {
                            _onlyBookmarked = false;
                            _selectedCategory = null;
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
                    }
                    if (idx == 1) {
                      final label = bookmarkCount > 0
                          ? 'သိမ်းထားသည် (${MyanmarDate.toMyanmarDigits(bookmarkCount)})'
                          : 'သိမ်းထားသည်';
                      return FilterChip(
                        avatar: Icon(
                          _onlyBookmarked
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          size: 14,
                          color: _onlyBookmarked
                              ? (isDark
                                    ? ShweYatColors.goldMuted
                                    : ShweYatColors.tealDark)
                              : theme.textTheme.bodySmall?.color,
                        ),
                        label: Text(label),
                        selected: _onlyBookmarked,
                        onSelected: (_) {
                          setState(() => _onlyBookmarked = !_onlyBookmarked);
                        },
                        selectedColor: isDark
                            ? ShweYatColors.goldMuted.withValues(alpha: 0.22)
                            : ShweYatColors.goldSoft,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        labelStyle: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _onlyBookmarked
                              ? (isDark
                                    ? ShweYatColors.goldMuted
                                    : ShweYatColors.tealDark)
                              : theme.textTheme.bodySmall?.color,
                        ),
                        side: BorderSide(
                          color: _onlyBookmarked
                              ? ShweYatColors.goldMuted.withValues(alpha: 0.6)
                              : borderColor,
                        ),
                      );
                    }

                    final label = widget.dreamService.categories[idx - 2];
                    final selected = _selectedCategory == label;
                    return FilterChip(
                      label: Text(label),
                      selected: selected,
                      onSelected: (_) {
                        setState(() {
                          _selectedCategory = selected ? null : label;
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
                              _onlyBookmarked
                                  ? Icons.bookmark_border_rounded
                                  : Icons.nights_stay_outlined,
                              size: 32,
                              color: accentColor,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _onlyBookmarked && _query.isEmpty
                                  ? 'သိမ်းဆည်းထားသော အိမ်မက် မရှိသေးပါ'
                                  : '"$_query" နှင့်ပတ်သက်သော အိမ်မက် မတွေ့သေးပါ',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _onlyBookmarked && _query.isEmpty
                                  ? 'အိမ်မက်ကတ်များရှိ Bookmark ခလုတ်ကို နှိပ်၍ အလွယ်တကူ သိမ်းဆည်းထားနိုင်ပါသည်။'
                                  : 'နောက်ဗားရှင်းတွင် ထပ်ဖြည့်ပေးနိုင်ရန် မှတ်တမ်းတင်ထားပါမည်။ အခြားစကားလုံးတိုဖြင့်လည်း ရှာကြည့်နိုင်ပါသည်။',
                              style: theme.textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                            if (_selectedCategory != null ||
                                _onlyBookmarked) ...[
                              const SizedBox(height: 12),
                              TextButton(
                                onPressed: () => setState(() {
                                  _selectedCategory = null;
                                  _onlyBookmarked = false;
                                }),
                                child: const Text('အားလုံးပြန်ကြည့်မည်'),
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
                    final saved = widget.dreamService.isBookmarked(d.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        child: InkWell(
                          onTap: () => _open(d.title, d.meaning),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 12, 8, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.only(top: 2),
                                        child: Text(
                                          d.title,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: accentColor,
                                              ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      margin: const EdgeInsets.only(top: 2),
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
                                    IconButton(
                                      onPressed: () => _toggleBookmark(d.id),
                                      visualDensity: VisualDensity.compact,
                                      constraints: const BoxConstraints(
                                        minWidth: 34,
                                        minHeight: 34,
                                      ),
                                      padding: EdgeInsets.zero,
                                      tooltip: saved
                                          ? 'သိမ်းထားခြင်း ဖယ်ရှားမည်'
                                          : 'သိမ်းဆည်းမည်',
                                      icon: Icon(
                                        saved
                                            ? Icons.bookmark_rounded
                                            : Icons.bookmark_border_rounded,
                                        size: 20,
                                        color: saved
                                            ? ShweYatColors.goldMuted
                                            : theme.textTheme.bodySmall?.color,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: Text(
                                    d.meaning,
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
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
