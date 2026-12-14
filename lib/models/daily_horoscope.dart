import 'package:flutter/services.dart';
import '../core/baydin/baydin_engine.dart';
import 'user_profile.dart';

/// Immutable daily horoscope computed 100% offline via traditional Myanmar
/// planetary alignment (`BaydinEngine`) + deterministic FNV-1a selection.
class DailyHoroscope {
  const DailyHoroscope({
    required this.sign,
    required this.date,
    required this.alignment,
    required this.starRating,
    this.scores = const {},
    this.luckyTime = '',
    this.avoidTip = '',
    this.quote = '',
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
  final DailyPlanetaryAlignment alignment;

  /// Driven by planetary alignment: 5 = Friend/Harmony, 4 = Neutral, 3 = Caution/Enemy.
  final int starRating;

  final Map<String, int> scores;
  final String luckyTime;
  final String avoidTip;
  final String quote;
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
    return 'Shwe Yat ဟောစာတမ်း (${sign.fullNameMm} • ${alignment.badgeMm})\n'
        '$myanmarDateLabel\n\n'
        '$summary\n\n'
        'ကံကောင်းအရောင်: $luckyColorNameMm • လာဘ်အရပ်: $luckyDirectionMm\n'
        'Shwe Yat App • Play Store တွင် ဒေါင်းလုဒ်လုပ်ပါ';
  }
}
