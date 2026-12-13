import 'package:flutter/services.dart';
import 'user_profile.dart';

/// Deterministic weekly horoscope outlook seeded by `signId + ISO_year_week`.
class WeeklyHoroscope {
  const WeeklyHoroscope({
    required this.sign,
    required this.isoYearWeek,
    required this.weekStart,
    required this.weekEnd,
    required this.weekRangeLabelMm,
    required this.bestDayDate,
    required this.bestDayLabelMm,
    required this.bestDayBadgeMm,
    required this.overviewMm,
    required this.careerFocusMm,
    required this.relationshipFocusMm,
    required this.wellbeingFocusMm,
    required this.luckyColorNameMm,
    required this.luckyColor,
    required this.disclaimer,
  });

  final MyanmarSign sign;
  final String isoYearWeek;
  final DateTime weekStart;
  final DateTime weekEnd;
  final String weekRangeLabelMm;
  final DateTime bestDayDate;
  final String bestDayLabelMm;
  final String bestDayBadgeMm;
  final String overviewMm;
  final String careerFocusMm;
  final String relationshipFocusMm;
  final String wellbeingFocusMm;
  final String luckyColorNameMm;
  final Color luckyColor;
  final String disclaimer;
}
