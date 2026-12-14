import '../../models/user_profile.dart';
import 'baydin_engine.dart';
import 'destiny.dart';

class NumberReading {
  const NumberReading._(this.root, this.harmony, this.score);
  final int root;
  final String harmony;
  final int score;

  // Count the digits as entered (including a country code or region prefix).
  // Thai, Myanmar and ASCII digits are equivalent. Do not retain the input.
  static NumberReading? parse(String input, MyanmarSign birth) {
    int sum = 0;
    for (final code in input.runes) {
      for (final zero in [48, 0x1040, 0xe50, 0x1090]) {
        if (code >= zero && code < zero + 10) {
          sum += code - zero;
          break;
        }
      }
    }
    if (sum == 0) return null;
    final root = reduceDigits(sum);
    // Eight weekday rulers in traditional numbered order. Nine has no
    // weekday ruler and receives a neutral reading.
    const rulers = [
      MyanmarSign.sun,
      MyanmarSign.mon,
      MyanmarSign.tue,
      MyanmarSign.wed,
      MyanmarSign.thu,
      MyanmarSign.fri,
      MyanmarSign.sat,
      MyanmarSign.rahu,
    ];
    final relation = root == 9
        ? PlanetaryRelation.neutral
        : BaydinEngine.evaluatePair(birth, rulers[root - 1]).relation;
    final (label, base) = switch (relation) {
      PlanetaryRelation.innerFriend => ('အတွင်းမိတ်', 91),
      PlanetaryRelation.harmonyPair => ('သဟဇာတ', 82),
      PlanetaryRelation.neutral => ('သာမန်', 71),
      PlanetaryRelation.innerEnemy => ('သတိပြုရန်', 60),
    };
    return NumberReading._(root, label, base + sum % 8);
  }

  static const _tips = [
    (
      'အစပြုတတ်',
      'ရည်ရွယ်ချက်ကို အရင်ရှင်းပြပါ။',
      'ခရီးစဉ် မစခင် လမ်းကြောင်းကြည့်ပါ။',
    ),
    (
      'ပူးပေါင်းတတ်',
      'တစ်ဖက်ရဲ့ စကားဆုံးအောင် နားထောင်ပါ။',
      'ခရီးဖော်နဲ့ အချိန်ညှိပါ။',
    ),
    ('ဖန်တီးတတ်', 'အကြံကို ဥပမာနဲ့ ပြောကြည့်ပါ။', 'ဆုံရပ်ကို ကြိုပြောထားပါ။'),
    ('စနစ်ကျ', 'သဘောတူထားတာကို အကျဉ်းချုပ်ပါ။', 'ပစ္စည်းစာရင်း စစ်ကြည့်ပါ။'),
    (
      'အပြောင်းအလဲ မြန်မြန်လိုက်နိုင်',
      'တစ်ကြိမ်မှာ အကြောင်းတစ်ခုသာ ပြောပါ။',
      'အစားထိုးလမ်း ရှာထားပါ။',
    ),
    (
      'ဝန်ဆောင်မှု ကောင်း',
      'လိုအပ်တာကို မေးပြီးမှ ကူညီပါ။',
      'အဖွဲ့ဝင်တိုင်း အဆင်ပြေမပြေ မေးပါ။',
    ),
    ('စိစစ်တတ်', 'မရှင်းတဲ့အချက်ကို ပြန်မေးပါ။', 'ထွက်ချိန်ကို ပြန်ကြည့်ပါ။'),
    (
      'တာဝန်ခွဲဝေတတ်',
      'အဖွဲ့ဝင်တိုင်းကို ပြောခွင့်ပေးပါ။',
      'နားချိန်ပါ ထည့်တွက်ပါ။',
    ),
    ('အမြင်ကျယ်', 'အသစ်ရောက်သူကို ကြိုဆိုပါ။', 'ဆက်သွယ်ရမယ့် နေရာကို မှတ်ပါ။'),
  ];
  List<String> get details {
    final (work, people, travel) = _tips[root - 1];
    return [
      'အားသာချက် • ${Destiny.strengths[root - 1]}',
      'စီးပွားရေး • $work',
      'ဆက်ဆံရေး • $people',
      'ခရီးသွား • $travel',
    ];
  }
}
