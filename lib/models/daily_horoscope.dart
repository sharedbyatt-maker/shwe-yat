import 'package:flutter/services.dart';
import 'user_profile.dart';

/// Immutable daily horoscope computed 100% offline via deterministic FNV-1a.
class DailyHoroscope {
  const DailyHoroscope({
    required this.sign,
    required this.date,
    required this.starRating,
    required this.summary,
    required this.work,
    required this.money,
    required this.health,
    required this.love,
    required this.yadaya,
    required this.luckyColorNameMm,
    required this.luckyColor,
    required this.luckyDirectionMm,
    required this.disclaimer,
  });

  final MyanmarSign sign;
  final DateTime date;

  /// 3 to 5 stars.
  final int starRating;

  final String summary;
  final String work;
  final String money;
  final String health;
  final String love;
  final String yadaya;
  final String luckyColorNameMm;
  final Color luckyColor;
  final String luckyDirectionMm;
  final String disclaimer;

  String buildShareText({required String myanmarDateLabel}) {
    return 'ရွှေရက် ဟောစာတမ်း (${sign.fullNameMm})\n'
        '$myanmarDateLabel\n\n'
        '$summary\n\n'
        'ကံကောင်းအရောင်: $luckyColorNameMm • လာဘ်အရပ်: $luckyDirectionMm\n'
        'ရွှေရက် App • Play Store တွင် ဒေါင်းလုဒ်လုပ်ပါ';
  }
}
