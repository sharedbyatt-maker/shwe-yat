import 'dart:math' as math;
import '../core/myanmar_calendar/myanmar_date.dart';

class MyanmarCityPoint {
  const MyanmarCityPoint({
    required this.nameMm,
    required this.latitude,
    required this.longitude,
  });

  final String nameMm;
  final double latitude;
  final double longitude;

  static const List<MyanmarCityPoint> majorCities = <MyanmarCityPoint>[
    MyanmarCityPoint(nameMm: 'ရန်ကုန်', latitude: 16.8661, longitude: 96.1951),
    MyanmarCityPoint(nameMm: 'မန္တလေး', latitude: 21.9588, longitude: 96.0891),
    MyanmarCityPoint(nameMm: 'နေပြည်တော်', latitude: 19.7633, longitude: 96.0785),
    MyanmarCityPoint(nameMm: 'စစ်ကိုင်း', latitude: 21.8787, longitude: 95.9797),
    MyanmarCityPoint(nameMm: 'တောင်ကြီး', latitude: 20.7892, longitude: 97.0378),
    MyanmarCityPoint(nameMm: 'မြစ်ကြီးနား', latitude: 25.3833, longitude: 97.4000),
    MyanmarCityPoint(nameMm: 'မော်လမြိုင်', latitude: 16.4905, longitude: 97.6283),
    MyanmarCityPoint(nameMm: 'ပဲခူး', latitude: 17.3352, longitude: 96.4814),
    MyanmarCityPoint(nameMm: 'မကွေး', latitude: 20.1496, longitude: 94.9325),
  ];
}

class EarthquakeEvent {
  const EarthquakeEvent({
    required this.id,
    required this.magnitude,
    required this.place,
    required this.timeUtc,
    required this.latitude,
    required this.longitude,
    required this.depthKm,
  });

  final String id;
  final double magnitude;
  final String place;
  final DateTime timeUtc;
  final double latitude;
  final double longitude;
  final double depthKm;

  /// Calculates Haversine great-circle distance in km between two points.
  static double haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadiusKm = 6371.0;
    final dLat = _toRadians(lat2 - lat1);
    final dLon = _toRadians(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) *
            math.cos(_toRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _toRadians(double deg) => deg * (math.pi / 180.0);

  ({String cityNameMm, int distanceKm}) get nearestMyanmarCity {
    var bestCity = MyanmarCityPoint.majorCities.first;
    var bestDist = double.infinity;
    for (final city in MyanmarCityPoint.majorCities) {
      final d = haversineKm(latitude, longitude, city.latitude, city.longitude);
      if (d < bestDist) {
        bestDist = d;
        bestCity = city;
      }
    }
    return (cityNameMm: bestCity.nameMm, distanceKm: bestDist.round());
  }

  /// Formats timestamp in natural Burmese relative time (e.g. `လွန်ခဲ့သော ၂ နာရီက`).
  String relativeTimeMm([DateTime? now]) {
    final current = (now ?? DateTime.now()).toUtc();
    final diff = current.difference(timeUtc);
    if (diff.isNegative || diff.inMinutes < 1) {
      return 'ယခုလေးတင်';
    }
    if (diff.inMinutes < 60) {
      return 'လွန်ခဲ့သော ${MyanmarDate.toMyanmarDigits(diff.inMinutes)} မိနစ်က';
    }
    if (diff.inHours < 24) {
      return 'လွန်ခဲ့သော ${MyanmarDate.toMyanmarDigits(diff.inHours)} နာရီက';
    }
    return 'လွန်ခဲ့သော ${MyanmarDate.toMyanmarDigits(diff.inDays)} ရက်က';
  }

  bool isRecentAlert([DateTime? now]) {
    final current = (now ?? DateTime.now()).toUtc();
    final diff = current.difference(timeUtc);
    return magnitude >= 4.5 && !diff.isNegative && diff <= const Duration(hours: 48);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'magnitude': magnitude,
        'place': place,
        'timeUtc': timeUtc.toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        'depthKm': depthKm,
      };

  static EarthquakeEvent fromJson(Map<String, dynamic> json) {
    return EarthquakeEvent(
      id: json['id']?.toString() ?? '',
      magnitude: (json['magnitude'] as num?)?.toDouble() ?? 0.0,
      place: json['place']?.toString() ?? '',
      timeUtc: DateTime.tryParse(json['timeUtc']?.toString() ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      depthKm: (json['depthKm'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class EarthquakeFeedSnapshot {
  const EarthquakeFeedSnapshot({
    required this.events,
    required this.fetchedAt,
  });

  final List<EarthquakeEvent> events;
  final DateTime fetchedAt;

  EarthquakeEvent? get latest => events.isNotEmpty ? events.first : null;

  EarthquakeEvent? latestSignificantAlert([DateTime? now]) {
    for (final e in events) {
      if (e.isRecentAlert(now)) return e;
    }
    return null;
  }

  String get lastUpdatedLabelMm {
    final local = fetchedAt.toLocal();
    final h = local.hour;
    final h12 = h % 12 == 0 ? 12 : h % 12;
    final m = local.minute.toString().padLeft(2, '0');
    final period = h >= 12 ? 'PM' : 'AM';
    return '$h12:$m $period';
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'fetchedAt': fetchedAt.toIso8601String(),
        'events': events.map((e) => e.toJson()).toList(),
      };

  static EarthquakeFeedSnapshot fromJson(Map<String, dynamic> json) {
    final list = (json['events'] as List<dynamic>? ?? const [])
        .map((e) => EarthquakeEvent.fromJson(e as Map<String, dynamic>))
        .toList();
    return EarthquakeFeedSnapshot(
      events: list,
      fetchedAt: DateTime.tryParse(json['fetchedAt']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}

class EarthquakeFetchResult {
  const EarthquakeFetchResult({
    this.snapshot,
    required this.fromCache,
    this.isOfflineFallback = false,
  });

  final EarthquakeFeedSnapshot? snapshot;
  final bool fromCache;
  final bool isOfflineFallback;
}
