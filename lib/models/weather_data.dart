import 'package:material_ui/material_ui.dart';

/// Maps Open-Meteo WMO weather interpretation codes to natural Burmese labels
/// and clean Material icons.
class WmoWeatherInfo {
  const WmoWeatherInfo({
    required this.labelMm,
    required this.icon,
  });

  final String labelMm;
  final IconData icon;

  static WmoWeatherInfo fromCode(int code) {
    if (code == 0) {
      return const WmoWeatherInfo(
        labelMm: 'သာယာကြည်လင်',
        icon: Icons.wb_sunny_rounded,
      );
    }
    if (code == 1 || code == 2) {
      return const WmoWeatherInfo(
        labelMm: 'တိမ်အနည်းငယ်',
        icon: Icons.wb_cloudy_rounded,
      );
    }
    if (code == 3) {
      return const WmoWeatherInfo(
        labelMm: 'တိမ်ထူထပ်',
        icon: Icons.cloud_rounded,
      );
    }
    if (code == 45 || code == 48) {
      return const WmoWeatherInfo(
        labelMm: 'မြူဆိုင်း',
        icon: Icons.foggy,
      );
    }
    if (code >= 51 && code <= 57) {
      return const WmoWeatherInfo(
        labelMm: 'မိုးဖွဲဖွဲ',
        icon: Icons.grain_rounded,
      );
    }
    if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) {
      return const WmoWeatherInfo(
        labelMm: 'မိုးရွာနိုင်သည်',
        icon: Icons.water_drop_rounded,
      );
    }
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) {
      return const WmoWeatherInfo(
        labelMm: 'နှင်းကျနိုင်သည်',
        icon: Icons.ac_unit_rounded,
      );
    }
    if (code >= 95) {
      return const WmoWeatherInfo(
        labelMm: 'မိုးခြိမ်းမိုးရွာ',
        icon: Icons.thunderstorm_rounded,
      );
    }
    return const WmoWeatherInfo(
      labelMm: 'တိမ်အနည်းငယ်',
      icon: Icons.wb_cloudy_rounded,
    );
  }

  /// Maps MET Norway Locationforecast 2.0 `symbol_code` strings to equivalent
  /// WMO codes for unified Burmese labels and icons.
  static int wmoCodeFromMetNorwaySymbol(String? symbolCode) {
    final s = (symbolCode ?? '').toLowerCase();
    if (s.contains('thunder')) return 95;
    if (s.contains('snow')) return 71;
    if (s.contains('heavyrain') || s.contains('sleet')) return 63;
    if (s.contains('lightrain')) return 51;
    if (s.contains('rain')) return 61;
    if (s.contains('fog')) return 45;
    if (s.startsWith('cloudy')) return 3;
    if (s.startsWith('partlycloudy') || s.startsWith('fair')) return 2;
    if (s.startsWith('clearsky')) return 0;
    return 2;
  }
}

class DailyForecast {
  const DailyForecast({
    required this.date,
    required this.weatherCode,
    required this.tempMax,
    required this.tempMin,
    this.rainChance,this.precipitationMm = 0.0,
  });

  final DateTime date;
  final int weatherCode;
  final double tempMax;
  final double tempMin;
  final double? rainChance;
 bool get rainy=>precipitationMm>0 || (rainChance??0)>=50 || (weatherCode>=51&&weatherCode<=67)|| (weatherCode>=80&&weatherCode<=82)||weatherCode>=95;
 final double precipitationMm;

  WmoWeatherInfo get info => WmoWeatherInfo.fromCode(weatherCode);

  DateTime get dateOnly => DateTime(date.year, date.month, date.day);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'date': date.toIso8601String(),
        'weatherCode': weatherCode,
        'tempMax': tempMax,
        'tempMin': tempMin,
        'rainChance':rainChance,'precipitationMm': precipitationMm,
      };

  static DailyForecast fromJson(Map<String, dynamic> json) {
    return DailyForecast(
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      weatherCode: (json['weatherCode'] as num?)?.toInt() ?? 0,
      tempMax: (json['tempMax'] as num?)?.toDouble() ?? 0,
      tempMin: (json['tempMin'] as num?)?.toDouble() ?? 0,
      rainChance:(json['rainChance'] as num?)?.toDouble(),precipitationMm: (json['precipitationMm'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class WeatherReport {
  const WeatherReport({
    required this.cityId,
    required this.currentTemp,
    required this.weatherCode,
    this.precipitationMm = 0.0,
    required this.daily,
    required this.fetchedAt,
    this.utcOffsetSeconds,
    this.expiresAt,
  });

  final String cityId;
  final double currentTemp;
  final int weatherCode;
  final double precipitationMm;
  final List<DailyForecast> daily;
  final DateTime fetchedAt;

  /// City timezone offset in seconds used for local-day grouping.
  final int? utcOffsetSeconds;

  /// HTTP `Expires` timestamp returned by MET Norway. No network request should
  /// be made before this time.
  final DateTime? expiresAt;

  WmoWeatherInfo get currentInfo => WmoWeatherInfo.fromCode(weatherCode);
  int get roundedTemp => currentTemp.round();

  /// Computes today's calendar date in the city's local timezone.
  DateTime cityLocalToday([DateTime? now]) {
    final current = now ?? DateTime.now();
    if (utcOffsetSeconds != null) {
      final cityNow =
          current.toUtc().add(Duration(seconds: utcOffsetSeconds!));
      return DateTime(cityNow.year, cityNow.month, cityNow.day);
    }
    return DateTime(current.year, current.month, current.day);
  }

  /// Drops any forecast days earlier than the city's current local date.
  List<DailyForecast> upcomingDaily([DateTime? now]) {
    final today = cityLocalToday(now);
    return daily.where((d) => !d.dateOnly.isBefore(today)).toList();
  }

  DailyForecast? todayForecast(DateTime now){
 if(isOutdated(now))return null;
 return daily.where((d)=>d.dateOnly==cityLocalToday(now)).firstOrNull;
 }

 bool isOutdated([DateTime? now]) {
    final current = now ?? DateTime.now();
    return current.difference(fetchedAt) > const Duration(hours: 24);
  }

  bool isExpired([DateTime? now]) {
    final current = now ?? DateTime.now();
    return current.difference(fetchedAt) > const Duration(days: 7);
  }

  String get lastUpdatedLabelMm {
    final h = fetchedAt.hour;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    final m = fetchedAt.minute.toString().padLeft(2, '0');
    final period = h >= 12 ? 'PM' : 'AM';
    return '$h12:$m $period';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'cityId': cityId,
        'currentTemp': currentTemp,
        'weatherCode': weatherCode,
        'precipitationMm': precipitationMm,
        'daily': daily.map((d) => d.toJson()).toList(),
        'fetchedAt': fetchedAt.toIso8601String(),
        if (utcOffsetSeconds != null) 'utcOffsetSeconds': utcOffsetSeconds,
        if (expiresAt != null) 'expiresAt': expiresAt!.toUtc().toIso8601String(),
      };

  static WeatherReport fromJson(Map<String, dynamic> json) {
    final dailyRaw = json['daily'] as List<dynamic>? ?? const [];
    return WeatherReport(
      cityId: json['cityId']?.toString() ?? '',
      currentTemp: (json['currentTemp'] as num?)?.toDouble() ?? 0,
      weatherCode: (json['weatherCode'] as num?)?.toInt() ?? 0,
      precipitationMm: (json['precipitationMm'] as num?)?.toDouble() ?? 0.0,
      daily: dailyRaw
          .map((e) => DailyForecast.fromJson(e as Map<String, dynamic>))
          .toList(),
      fetchedAt: DateTime.tryParse(json['fetchedAt']?.toString() ?? '') ??
          DateTime.now(),
      utcOffsetSeconds: (json['utcOffsetSeconds'] as num?)?.toInt(),
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'].toString())
          : null,
    );
  }
}

class WeatherFetchResult {
  const WeatherFetchResult({
    this.report,
    required this.fromCache,
    this.isOfflineFallback = false,
  });

  final WeatherReport? report;
  final bool fromCache;
  final bool isOfflineFallback;
}
