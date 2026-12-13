import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:home_widget/home_widget.dart';
import '../core/myanmar_calendar/myanmar_calendar_engine.dart';
import '../models/user_profile.dart';
import '../models/weather_data.dart';

/// Pushes today's Myanmar date, Sabbath/Auspicious badge, and cached weather
/// to the Android 4x2 Home Screen Widget (`ShweYatHomeWidgetProvider`).
///
/// Midnight rollover: besides today's values, the next [daysAhead] days are
/// pre-computed (100% offline) and stored as one JSON map under
/// [daysJsonKey] (`yyyy-MM-dd` -> texts). The native provider picks the entry
/// matching the device's *current local date* every time it redraws, and
/// re-arms a single battery-friendly (inexact) alarm for the next local
/// midnight. Reboots, app updates and timezone/clock changes are handled
/// natively, so the widget stays correct even when the app is not opened.
class HomeWidgetSyncService {
  const HomeWidgetSyncService();

  static const String androidProviderName = 'ShweYatHomeWidgetProvider';

  /// Storage key of the pre-computed per-day widget texts.
  static const String daysJsonKey = 'widget_days_json';

  /// Number of upcoming days pre-computed on each sync (today included).
  static const int daysAhead = 60;

  static String dateKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  /// Widget texts for a single Gregorian day.
  static Map<String, String> entryFor(DateTime date) {
    final mmDate = MyanmarCalendarEngine.fromGregorian(date);
    return <String, String>{
      'mm_year_weekday': '${mmDate.yearMm} ခုနှစ် • ${mmDate.weekdayNameMm}',
      'mm_date': mmDate.fullLunarLabelMm,
      'badge_text': mmDate.isSabbath ? 'ဥပုသ်နေ့' : mmDate.auspiciousLabelMm,
    };
  }

  /// Pure helper (unit-tested): `yyyy-MM-dd` -> widget texts for [days]
  /// consecutive calendar days starting at [start]'s local date.
  @visibleForTesting
  static Map<String, Map<String, String>> buildDailyEntries(
    DateTime start, {
    int days = daysAhead,
  }) {
    final result = <String, Map<String, String>>{};
    for (var i = 0; i < days; i++) {
      // Calendar-day arithmetic (DST-safe): construct from Y/M/D components.
      final d = DateTime(start.year, start.month, start.day + i);
      result[dateKey(d)] = entryFor(d);
    }
    return result;
  }

  Future<void> sync({
    required CityPreset city,
    WeatherReport? weather,
    DateTime? now,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;

    final current = now ?? DateTime.now();
    final today = entryFor(current);
    final daysJson = jsonEncode(buildDailyEntries(current));

    final weatherLine = weather != null
        ? '${city.nameMm} • ${weather.roundedTemp}°C ${weather.currentInfo.labelMm}'
        : '${city.nameMm} • မိုးလေဝသ ကြည့်ရန် နှိပ်ပါ';

    try {
      await Future.wait<void>([
        // Legacy single-day keys (kept for backward compatibility / fallback).
        HomeWidget.saveWidgetData<String>(
            'mm_year_weekday', today['mm_year_weekday']),
        HomeWidget.saveWidgetData<String>('mm_date', today['mm_date']),
        HomeWidget.saveWidgetData<String>('badge_text', today['badge_text']),
        HomeWidget.saveWidgetData<String>('synced_date', dateKey(current)),
        HomeWidget.saveWidgetData<String>(daysJsonKey, daysJson),
        HomeWidget.saveWidgetData<String>('weather_line', weatherLine),
        HomeWidget.saveWidgetData<String>('app_brand', 'ရွှေရက်'),
      ]);
      await HomeWidget.updateWidget(
        androidName: androidProviderName,
      );
    } catch (_) {
      // Never crash the app if widget host is unavailable (e.g., in tests).
    }
  }
}
