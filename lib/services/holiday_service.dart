import 'dart:convert';
import 'package:flutter/services.dart';

class CountryHolidayData {
  const CountryHolidayData({
    required this.countryCode,
    required this.nameMm,
    required this.holidays,
  });

  final String countryCode;
  final String nameMm;

  /// Key format: `yyyy-MM-dd` -> Burmese holiday name.
  final Map<String, String> holidays;
}

/// Offline holiday repository loaded from `assets/data/holidays_2026_2027.json`.
class HolidayService {
  Map<String, CountryHolidayData> _countries = const {};
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    final raw = await rootBundle.loadString('assets/data/holidays_2026_2027.json');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final countriesJson = decoded['countries'] as Map<String, dynamic>? ?? const {};

    final parsed = <String, CountryHolidayData>{};
    for (final entry in countriesJson.entries) {
      final value = entry.value as Map<String, dynamic>;
      final holidaysMap = (value['holidays'] as Map<String, dynamic>? ?? const {})
          .map((k, v) => MapEntry(k, v.toString()));
      parsed[entry.key] = CountryHolidayData(
        countryCode: entry.key,
        nameMm: value['name_mm']?.toString() ?? entry.key,
        holidays: holidaysMap,
      );
    }

    _countries = parsed;
    _loaded = true;
  }

  static String _dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String? getMyanmarHoliday(DateTime date) {
    return _countries['MM']?.holidays[_dateKey(date)];
  }

  String? getCountryHoliday(String countryCode, DateTime date) {
    if (countryCode == 'MM') return null;
    return _countries[countryCode]?.holidays[_dateKey(date)];
  }

  bool hasCountryData(String countryCode) {
    return countryCode != 'MM' && _countries.containsKey(countryCode);
  }
}
