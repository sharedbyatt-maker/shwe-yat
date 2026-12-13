import 'dart:convert';
import 'package:flutter/services.dart';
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
/// with automatic Zawgyi-to-Unicode search normalization.
class DreamService {
  DreamService({
    MissingDreamLogger? missingLogger,
    AnalyticsService? analytics,
  }) : _missingLogger =
            missingLogger ?? MissingDreamLogger(analytics: analytics);

  final MissingDreamLogger _missingLogger;

  List<DreamEntry> _entries = const [];
  List<String> _categories = const [];
  String _disclaimer = 'ဖျော်ဖြေရေးနှင့် အကြံပြုချက်အတွက်သာ ဖြစ်ပါသည်။';
  bool _loaded = false;

  bool get isLoaded => _loaded;
  List<DreamEntry> get allEntries => _entries;
  List<String> get categories => _categories;
  String get disclaimer => _disclaimer;
  MissingDreamLogger get missingLogger => _missingLogger;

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

    _loaded = true;
  }

  /// Searches entries with automatic Zawgyi -> Unicode normalization and optional
  /// [category] filter. Ranks title/synonym hits ahead of meaning-only hits.
  List<DreamEntry> search(String rawQuery, {String? category}) {
    final base = (category == null || category.isEmpty)
        ? _entries
        : _entries.where((e) => e.category == category).toList();

    final trimmed = rawQuery.trim();
    if (trimmed.isEmpty) return base;

    final normalized =
        ZawgyiConverter.normalizeToUnicode(trimmed).toLowerCase();
    final rawLower = trimmed.toLowerCase();

    bool matches(String text) {
      final lower = text.toLowerCase();
      return lower.contains(normalized) || lower.contains(rawLower);
    }

    final primaryHits = <DreamEntry>[];
    final secondaryHits = <DreamEntry>[];

    for (final entry in base) {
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
