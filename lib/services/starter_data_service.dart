import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/user_profile.dart';

class DailyHoroscopePreview {
  const DailyHoroscopePreview({
    required this.sign,
    required this.summary,
    required this.work,
    required this.money,
    required this.health,
    required this.love,
    required this.luckyColorNameMm,
    required this.luckyColor,
    required this.luckyDirectionMm,
    required this.disclaimer,
  });

  final MyanmarSign sign;
  final String summary;
  final String work;
  final String money;
  final String health;
  final String love;
  final String luckyColorNameMm;
  final Color luckyColor;
  final String luckyDirectionMm;
  final String disclaimer;
}

class DreamSampleEntry {
  const DreamSampleEntry({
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

/// Loads starter JSON schemas from `assets/data/` for offline Week 1 screens.
class StarterDataService {
  Map<String, dynamic>? _horoscopeJson;
  List<DreamSampleEntry> _dreams = const [];
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    final horoRaw =
        await rootBundle.loadString('assets/data/horoscope_templates.json');
    _horoscopeJson = jsonDecode(horoRaw) as Map<String, dynamic>;

    final dreamsRaw =
        await rootBundle.loadString('assets/data/dreams_sample.json');
    final dreamsDecoded = jsonDecode(dreamsRaw) as Map<String, dynamic>;
    final entries = dreamsDecoded['entries'] as List<dynamic>? ?? const [];
    _dreams = entries.map((e) {
      final map = e as Map<String, dynamic>;
      return DreamSampleEntry(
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

  List<DreamSampleEntry> get dreams => _dreams;

  /// Deterministic FNV-1a-style hash matching `horoscope_templates.json` seed_note.
  static int _deterministicIndex(String seed, int length) {
    if (length <= 0) return 0;
    var hash = 2166136261;
    for (final unit in seed.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash % length;
  }

  static Color _parseHexColor(String hex) {
    final cleaned = hex.replaceFirst('#', '');
    final value = int.tryParse('FF$cleaned', radix: 16) ?? 0xFFC89B3C;
    return Color(value);
  }

  DailyHoroscopePreview getDailyPreview(MyanmarSign sign, DateTime date) {
    final data = _horoscopeJson;
    if (data == null) {
      return DailyHoroscopePreview(
        sign: sign,
        summary: 'စိတ်ချမ်းသာစရာ သတင်းကောင်း ကြားရတတ်သော နေ့ဖြစ်သည်။',
        work: '',
        money: '',
        health: '',
        love: '',
        luckyColorNameMm: 'ရွှေဝါရောင်',
        luckyColor: const Color(0xFFD4A017),
        luckyDirectionMm: 'အရှေ့အရပ်',
        disclaimer: 'ဖျော်ဖြေရေးနှင့် အကြံပြုချက်အတွက်သာ ဖြစ်ပါသည်။',
      );
    }

    final dateKey =
        '${date.year.toString().padLeft(4, '0')}_${date.month.toString().padLeft(2, '0')}_${date.day.toString().padLeft(2, '0')}';
    final pools = data['pools'] as Map<String, dynamic>;
    final colors = data['lucky_colors'] as List<dynamic>;
    final directions = data['directions_mm'] as List<dynamic>;

    String pickPool(String category) {
      final list = pools[category] as List<dynamic>? ?? const [];
      if (list.isEmpty) return '';
      final idx = _deterministicIndex('${sign.id}_${dateKey}_$category', list.length);
      return list[idx].toString();
    }

    final colorMap = colors[
        _deterministicIndex('${sign.id}_${dateKey}_color', colors.length)]
        as Map<String, dynamic>;
    final direction = directions[
        _deterministicIndex('${sign.id}_${dateKey}_dir', directions.length)]
        .toString();

    return DailyHoroscopePreview(
      sign: sign,
      summary: pickPool('summary'),
      work: pickPool('work'),
      money: pickPool('money'),
      health: pickPool('health'),
      love: pickPool('love'),
      luckyColorNameMm: colorMap['name_mm']?.toString() ?? 'ရွှေဝါရောင်',
      luckyColor: _parseHexColor(colorMap['hex']?.toString() ?? '#D4A017'),
      luckyDirectionMm: direction,
      disclaimer: data['disclaimer']?.toString() ??
          'ဖျော်ဖြေရေးနှင့် အကြံပြုချက်အတွက်သာ ဖြစ်ပါသည်။',
    );
  }
}
