import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:home_widget/home_widget.dart';
import '../core/myanmar_calendar/myanmar_calendar_engine.dart';
import '../models/user_profile.dart';
import '../models/weather_data.dart';

/// Pushes today's Myanmar date, Sabbath/Auspicious badge, and cached weather
/// to the Android 4x2 Home Screen Widget (`ShweYatHomeWidgetProvider`).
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

    try {
      await Future.wait<void>([
        HomeWidget.saveWidgetData<String>('mm_year_weekday', yearWeekday),
        HomeWidget.saveWidgetData<String>('mm_date', dateText),
        HomeWidget.saveWidgetData<String>('badge_text', badgeText),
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
