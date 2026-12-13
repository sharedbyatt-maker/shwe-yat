import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/text/zawgyi_converter.dart';
import 'analytics_service.dart';
import 'missing_dream_logger.dart';

class DreamEntry {
  const DreamEntry({
    required this.id,
    required this.title,
    required this.synonyms,
    required this.category,
    required this.meaning,
  });

  final String id;
  final String title;
  final List<String> synonyms;
  final String category;
  final String meaning;
}

/// 100% offline Dream Dictionary service loaded from `assets/data/dreams.json`
/// with Zawgyi-to-Unicode search normalization, bookmarks, and recent searches.
class DreamService {
  DreamService({
    MissingDreamLogger? missingLogger,
    AnalyticsService? analytics,
  }) : _missingLogger =
            missingLogger ?? MissingDreamLogger(analytics: analytics);

  final MissingDreamLogger _missingLogger;

  static const String _bookmarksKey = 'dream_bookmarks_v1';
  static const String _recentSearchesKey = 'dream_recent_searches_v1';
  static const int maxRecentSearches = 6;

  List<DreamEntry> _entries = const [];
  List<String> _categories = const [];
  String _disclaimer = 'ဖျော်ဖြေရေးနှင့် အကြံပြုချက်အတွက်သာ ဖြစ်ပါသည်။';
  bool _loaded = false;

  Set<String> _bookmarkedIds = <String>{};
  List<String> _recentSearches = <String>[];

  bool get isLoaded => _loaded;
  List<DreamEntry> get allEntries => _entries;
  List<String> get categories => _categories;
  String get disclaimer => _disclaimer;
  MissingDreamLogger get missingLogger => _missingLogger;
  Set<String> get bookmarkedIds => Set<String>.unmodifiable(_bookmarkedIds);
  List<String> get recentSearches => List<String>.unmodifiable(_recentSearches);

  bool isBookmarked(String id) => _bookmarkedIds.contains(id);

  Future<void> load({String? rawJsonOverride}) async {
    if (_loaded && rawJsonOverride == null) return;
    final raw = rawJsonOverride ??
        await rootBundle.loadString('assets/data/dreams.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;

    _disclaimer = decoded['disclaimer']?.toString() ?? _disclaimer;
    _categories = (decoded['categories'] as List<dynamic>? ?? const [])
        .map((c) => c.toString())
        .toList();

    final rawEntries = decoded['entries'] as List<dynamic>? ?? const [];
    _entries = rawEntries.map((item) {
      final map = item as Map<String, dynamic>;
      return DreamEntry(
        id: map['id']?.toString() ?? '',
        title: map['title']?.toString() ?? '',
        synonyms: (map['synonyms'] as List<dynamic>? ?? const [])
            .map((s) => s.toString())
            .toList(),
        category: map['category']?.toString() ?? '',
        meaning: map['meaning']?.toString() ?? '',
      );
    }).toList();

    await _loadPersistedUserState();
    _loaded = true;
  }

  Future<void> _loadPersistedUserState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedBookmarks = prefs.getStringList(_bookmarksKey);
      if (savedBookmarks != null) {
        _bookmarkedIds = savedBookmarks.toSet();
      }
      final savedRecent = prefs.getStringList(_recentSearchesKey);
      if (savedRecent != null) {
        _recentSearches = savedRecent.take(maxRecentSearches).toList();
      }
    } catch (_) {
      // Ignore storage errors in non-initialized test environments.
    }
  }

  Future<bool> toggleBookmark(String dreamId) async {
    final updated = Set<String>.from(_bookmarkedIds);
    final added = updated.add(dreamId);
    if (!added) {
      updated.remove(dreamId);
    }
    _bookmarkedIds = updated;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_bookmarksKey, _bookmarkedIds.toList());
    } catch (_) {
      // Keep in-memory state even if persistence fails.
    }
    return added;
  }

  Future<void> recordRecentSearch(String rawQuery) async {
    final cleaned = ZawgyiConverter.normalizeToUnicode(rawQuery.trim());
    if (cleaned.length < 2) return;
    final updated = <String>[
      cleaned,
      ..._recentSearches.where((q) => q != cleaned),
    ].take(maxRecentSearches).toList();
    _recentSearches = updated;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentSearchesKey, _recentSearches);
    } catch (_) {
      // Ignore storage errors.
    }
  }

  Future<void> clearRecentSearches() async {
    _recentSearches = <String>[];
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_recentSearchesKey);
    } catch (_) {
      // Ignore storage errors.
    }
  }

  /// Clears in-memory bookmarks and recent searches (called during Clear Local Data).
  void resetInMemoryState() {
    _bookmarkedIds = <String>{};
    _recentSearches = <String>[];
  }

  /// Searches entries with automatic Zawgyi -> Unicode normalization, optional
  /// [category] filter, and optional [onlyBookmarked] filter.
  List<DreamEntry> search(
    String rawQuery, {
    String? category,
    bool onlyBookmarked = false,
  }) {
    Iterable<DreamEntry> base = _entries;
    if (onlyBookmarked) {
      base = base.where((e) => _bookmarkedIds.contains(e.id));
    }
    if (category != null && category.isNotEmpty) {
      base = base.where((e) => e.category == category);
    }
    final baseList = base.toList();

    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return baseList;

    final normalized =
        ZawgyiConverter.normalizeToUnicode(trimmed).toLowerCase();
    final rawLower = trimmed.toLowerCase();

    bool matches(String text) {
      final lower = text.toLowerCase();
      return lower.contains(normalized) || lower.contains(rawLower);
    }

    final primaryHits = <DreamEntry>[];
    final secondaryHits = <DreamEntry>[];

    for (final entry in baseList) {
      if (matches(entry.title) || entry.synonyms.any(matches)) {
        primaryHits.add(entry);
      } else if (matches(entry.meaning) || matches(entry.category)) {
        secondaryHits.add(entry);
      }
    }

    return <DreamEntry>[...primaryHits, ...secondaryHits];
  }

  Future<void> logZeroResultQuery(String query) {
    final normalized = ZawgyiConverter.normalizeToUnicode(query.trim());
    return _missingLogger.logQuery(normalized);
  }
}
