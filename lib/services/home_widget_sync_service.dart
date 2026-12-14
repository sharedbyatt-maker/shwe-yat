import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:home_widget/home_widget.dart';
import '../core/myanmar_calendar/myanmar_calendar_engine.dart';
import '../models/user_profile.dart';
import '../models/weather_data.dart';

/// Pushes today's Myanmar date, Sabbath/Auspicious badge, and cached weather
/// (with `weather_updated_epoch_ms` for 24h staleness check) to the Android 4x2
/// Home Screen Widget (`ShweYatHomeWidgetProvider`).
class HomeWidgetSyncService {
  const HomeWidgetSyncService();

  static const String androidProviderName = 'ShweYatHomeWidgetProvider';

  Future<void> sync({
    required CityPreset city,
    WeatherReport? weather,
    DateTime? now,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;

    final current = now ?? DateTime.now();
    final mmDate = MyanmarCalendarEngine.fromGregorian(current);

    final yearWeekday = '${mmDate.yearMm} ခုနှစ် • ${mmDate.weekdayNameMm}';
    final dateText = mmDate.fullLunarLabelMm;
    final badgeText =
        mmDate.isSabbath ? 'ဥပုသ်နေ့' : mmDate.auspiciousLabelMm;

    final weatherLine = weather != null
        ? '${city.nameMm} • ${weather.roundedTemp}°C ${weather.currentInfo.labelMm}'
        : '${city.nameMm} • မိုးလေဝသ ကြည့်ရန် နှိပ်ပါ';
    final weatherUpdatedEpochMs =
        weather != null ? weather.fetchedAt.millisecondsSinceEpoch : 0;

    try {
      await Future.wait<void>([
        HomeWidget.saveWidgetData<String>('mm_year_weekday', yearWeekday),
        HomeWidget.saveWidgetData<String>('mm_date', dateText),
        HomeWidget.saveWidgetData<String>('badge_text', badgeText),
        HomeWidget.saveWidgetData<String>('weather_line', weatherLine),
        HomeWidget.saveWidgetData<int>(
          'weather_updated_epoch_ms',
          weatherUpdatedEpochMs,
        ),
        HomeWidget.saveWidgetData<String>('app_brand', 'Shwe Yat'),
      ]);
      await HomeWidget.updateWidget(
        androidName: androidProviderName,
      );
    } catch (_) {
      // Never crash the app if widget host is unavailable (e.g., in tests).
    }
  }

  /// Resets cached widget city/weather text (called during Clear Local Data).
  Future<void> reset() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await Future.wait<void>([
        HomeWidget.saveWidgetData<String>(
          'weather_line',
          'မိုးလေဝသ ကြည့်ရန် နှိပ်ပါ',
        ),
        HomeWidget.saveWidgetData<int>('weather_updated_epoch_ms', 0),
      ]);
      await HomeWidget.updateWidget(androidName: androidProviderName);
    } catch (_) {
      // Ignore widget host errors.
    }
  }
}
