import '../../models/user_profile.dart';
import '../myanmar_calendar/myanmar_calendar_engine.dart';
import '../myanmar_calendar/myanmar_date.dart';
import 'baydin_engine.dart';

enum Occasion {
  wedding('မင်္ဂလာဆောင်ရက်'),
  shop('ဆိုင်ဖွင့်ရက်'),
  home('အိမ်တက်ရက်'),
  travel('ခရီးထွက်ရက်'),
  car('ကားဝယ်ရက်'),
  job('အလုပ်သစ်စတင်ရက်'),
  business('လုပ်ငန်းစတင်ရက်'),
  donation('အလှူမင်္ဂလာရက်');

  const Occasion(this.label);
  final String label;
}

typedef DayChoice = ({DateTime date, int rank, String reason});

/// Traditional fortnight rules, Saturday first (Yan Naing Aye, mmcal).
bool warameittu(MyanmarDate d) =>
    d.fortnightDay == const [7, 1, 4, 8, 9, 6, 3][d.weekday] ||
    12 - d.fortnightDay == (d.weekday + 6) % 7;

/// Rank eligible dates only. Weights are editorial, not probabilities.
List<DayChoice> auspiciousDays(
  MyanmarSign birth,
  Occasion event,
  DateTime month,
  DateTime today,
) {
  final results = <DayChoice>[];
  for (var i = 1; i <= DateTime(month.year, month.month + 1, 0).day; i++) {
    final date = DateTime(month.year, month.month, i);
    if (date.isBefore(DateTime(today.year, today.month, today.day))) continue;
    final mm = MyanmarCalendarEngine.fromGregorian(date);
    if (mm.isPyathada || warameittu(mm)) continue;
    final relation = BaydinEngine.evaluatePair(
      birth,
      MyanmarSign.fromBirthDate(date),
    ).relation;
    if (relation == PlanetaryRelation.innerEnemy) continue;
    final friend = relation == PlanetaryRelation.innerFriend;
    final harmony = relation == PlanetaryRelation.harmonyPair;
    final weekend = date.weekday >= 6;
    final (bonus, why) = switch (event) {
      Occasion.wedding => (
        harmony
            ? 6
            : weekend
            ? 2
            : 0,
        harmony
            ? 'နှစ်ဦးညှိနှိုင်းရန် သင့်တော်'
            : 'ဧည့်သည်များ လာရလွယ်သည့် ပိတ်ရက်',
      ),
      Occasion.shop => (
        weekend ? 3 : 0,
        'ပိတ်ရက် ဈေးဝယ်သူများကို ကြိုဆိုနိုင်',
      ),
      Occasion.home => (weekend ? 3 : 0, 'မိသားစု စုံနိုင်သည့် ပိတ်ရက်'),
      Occasion.travel => (!weekend ? 2 : 0, 'ပိတ်ရက်လူစည်ချိန်ကို ရှောင်နိုင်'),
      Occasion.car => (
        !weekend ? 2 : 0,
        'စာရွက်စာတမ်း စစ်ဆေးရန် ရုံးဖွင့်ချိန်ကို ကြိုမေးထားနိုင်',
      ),
      Occasion.job => (date.weekday == 1 ? 4 : 0, 'အပတ်အစတွင် စတင်နိုင်'),
      Occasion.business => (
        friend ? 5 : 0,
        'မိတ်ဖက်နှင့် ပူးပေါင်းရန် သင့်တော်',
      ),
      Occasion.donation => (mm.isSabbath ? 8 : 0, 'ကုသိုလ်ပြုရန် သင့်တော်'),
    };
    final reasons = [
      if (mm.isYatyaza) 'ရက်ရာဇာ',
      if (friend) 'အတွင်းမိတ်',
      if (harmony) 'သဟဇာတ',
      if (mm.isSabbath) 'ဥပုသ်',
      if (bonus > 0) why,
    ];
    results.add((
      date: date,
      rank: bonus + (mm.isYatyaza ? 6 : 0) + (friend || harmony ? 4 : 0),
      reason: reasons.isEmpty
          ? 'ပြဿဒါးနှင့် ဝါရမိတ္တု ကင်းသောရက်'
          : reasons.join(' • '),
    ));
  }
  return results..sort(
    (a, b) =>
        a.rank == b.rank ? a.date.compareTo(b.date) : b.rank.compareTo(a.rank),
  );
}

extension CoupleReading on SignCompatibilityReport {
  int get percent => loveScore * 16 + 12 + (signA.index + signB.index) % 7;
  Map<String, String> get sections {
    final close = loveScore >= 4;
    return {
      'စိတ်နေစိတ်ထား': loveSummaryMm,
      'ဆက်ဆံရေးနှင့် နားလည်မှု': close
          ? 'စကားမဆုံးခင် အဓိပ္ပာယ်ကို ခန့်မှန်းတတ်ကြလို့ နားလည်ထားတာကို ပြန်မေးကြည့်ပါ။'
          : 'အမြင်ကွဲချိန်မှာ အချင်းချင်း ဖြေရှင်းချက် မပေးခင် ခံစားချက်ကို နားထောင်ပေးပါ။',
      'အိမ်ထောင်ရေးအမြင်': signA == signB
          ? 'အကျင့်တူပေမယ့် အိမ်မှုတာဝန် ခွဲဝေပုံကို တိုင်ပင်ထားပါ။'
          : 'မိသားစုနှစ်ဖက်ရဲ့ ဓလေ့ကွာခြားမှုကို လေးစားပြီး နှစ်ယောက်လုံး နှစ်သက်တဲ့ အလေ့အထလေးတစ်ခု ဖန်တီးပါ။',
      'အားသာချက် & သတိထားရန်': switch (relation) {
        PlanetaryRelation.innerFriend => 'အပြန်အလှန် ကူညီတတ်ကြပေမယ့် တစ်ယောက်တည်း အားလုံးကို ထမ်းမထားမိပါစေနဲ့။',
        PlanetaryRelation.harmonyPair =>
          'စိတ်ချင်းနီးစပ်လွယ်ပါတယ်။ ကျေးဇူးတင်စကားကို ထုတ်ပြောဖို့ မမေ့ပါနဲ့။',
        PlanetaryRelation.innerEnemy => 'မတူတဲ့အမြင်က အဖြေသစ်တွေ ပေးနိုင်ပါတယ်။ အနိုင်ယူဖို့ထက် နှစ်ဖက်လုံး အဆင်ပြေမယ့် နည်းကို ရှာပါ။',
        PlanetaryRelation.neutral => 'ကိုယ်ပိုင်အချိန်ကို တန်ဖိုးထားနိုင်ကြပါတယ်။ နှစ်ယောက်အတူ နေဖို့လည်း အချိန်ပေးပါ။',
      },
      'နှစ်ဦးအတွက် အကြံပြုချက်': sharedAdviceMm,
    };
  }
}

typedef MonthReading = ({
  int month,
  int score,
  String focus,
  String work,
  String love,
  String care,
});

/// Coprime strides visit every entry once per year in each independent pool.
List<MonthReading> outlook(MyanmarSign sign, int year) {
  final seed = year * 17 + sign.index * 31;
  return List.generate(
    12,
    (i) => (
      month: i + 1,
      score: 60 + (seed * 7 + i * 17 + i * i * 3) % 39,
      focus: _focus[(seed + i * 5) % 12],
      work: _work[(seed * 5 + i * 7) % 12],
      love: _love[(seed + i * 11) % 12],
      care: _care[(seed * 7 + i) % 12],
    ),
  );
}

const _focus = [
  'အစသစ်ကို ကြိုဆိုချိန်',
  'အဟောင်းတွေ ရှင်းလင်းချိန်',
  'မိတ်ဆွေဟောင်းနဲ့ ပြန်ဆုံချိန်',
  'စိတ်ကူးကို ပုံဖော်ချိန်',
  'အခြေခံကို ခိုင်မာစေချိန်',
  'အပြောင်းအလဲကို လေ့လာချိန်',
  'အတူတူ ကြိုးစားချိန်',
  'အနားယူဖို့ အချိန်ပေးရမယ့်လ',
  'လမ်းသစ် စူးစမ်းချိန်',
  'မိသားစုကို ဦးစားပေးချိန်',
  'ကြိုးစားမှုကို ပြန်ကြည့်ချိန်',
  'မျှဝေခြင်းနဲ့ ပျော်ရွှင်ရမယ့်လ',
];
const _work = [
  'လအစမှာ အချိန်ယူခဲ့ရတဲ့ အလုပ်တစ်ခုကို အဆင့်ငယ်လေးတွေ ခွဲပြီး ပြန်စကြည့်ပါ။',
  'လလယ်လောက်မှာ အဖွဲ့ထဲက အကြံသစ်တစ်ခုက အလုပ်ပိုချောမွေ့စေနိုင်ပါတယ်။',
  'အတွေ့အကြုံရှိသူနဲ့ စကားစမြည်ပြောရင်း မမြင်မိတဲ့ နည်းလမ်းကို တွေ့နိုင်ပါတယ်။',
  'ဒီလထဲမှာ ကိုယ်တတ်ထားတာကို တစ်ယောက်ယောက်ဆီ ပြန်သင်ပေးကြည့်ပါ။',
  'တစ်ပတ်ကို တစ်ကြိမ် ကိုယ့်လုပ်ငန်းတိုးတက်ပုံကို ချရေးရင် ရှေ့ဆက်ဖို့ ရှင်းလာနိုင်ပါတယ်။',
  'လကုန်မှာ အချိန်မကျပ်ရအောင် လက်ကျန်အလုပ်ကို စောစောညှိထားပါ။',
  'စမ်းချင်တဲ့ စိတ်ကူးကို ပုံကြမ်းလေးဆွဲပြီး လုပ်ဖော်ကိုင်ဖက်ရဲ့ အမြင်ကို မေးကြည့်ပါ။',
  'အသစ်တစ်ခု လက်ခံချင်ရင် လက်ရှိပေးထားတဲ့ ကတိတွေအတွက် အချိန်ချန်ထားပါ။',
  'နေရာတကျ ပြန်စီထားတဲ့ စာရွက်စာတမ်းတွေက အလုပ်များချိန်မှာ အထောက်အကူရနိုင်ပါတယ်။',
  'တိတ်တိတ်လေး အာရုံစိုက်နိုင်မယ့် အချိန်ကို ပုံမှန်ဖယ်ထားကြည့်ပါ။',
  'အသင်းဖော်နဲ့ တာဝန်ခွဲတဲ့အခါ မျှော်လင့်ထားတာကို အစကတည်းက ပြောပြပါ။',
  'သင်ယူချင်တာတစ်ခုကို ရွေးပြီး လကုန်မှာ လက်တွေ့စမ်းဖို့ ရည်မှန်းကြည့်ပါ။',
];
const _love = [
  'ချစ်ရသူရဲ့ အမှတ်တရနေ့လေးကို အတူပြန်ပြောကြည့်ပါ။',
  'ဝေးနေတဲ့ မိသားစုဆီ အသံလေးပို့ပါ။',
  'အတူလမ်းလျှောက်ရင်း ရင်ထဲက စကားပြောဖို့ အချိန်ယူပါ။',
  'တောင်းပန်စကားကို အကြောင်းပြချက်နဲ့ မဖုံးမိပါစေနဲ့။',
  'စိတ်ကောက်နေချိန်မှာ ခဏနားပြီးမှ ပြန်ဆွေးနွေးပါ။',
  'သေးငယ်တဲ့ ဂရုစိုက်မှုကို သတိထားပြီး ကျေးဇူးတင်ကြည့်ပါ။',
  'အိမ်မှာ အတူချက်စားရင်း ရင်းနှီးမှု တိုးလာနိုင်ပါတယ်။',
  'မိတ်ဆွေအသစ်ကို သူ့ဝါသနာအကြောင်း မေးကြည့်ပါ။',
  'အလုပ်များနေချိန်မှာတောင် သတိရကြောင်း ပြောပေးပါ။',
  'အကြံမပေးခင် ဘာကူညီရမလဲလို့ မေးကြည့်ပါ။',
  'ကိုယ့်အတွက် အရေးပါတဲ့ အရာကို ပွင့်ပွင့်လင်းလင်း ပြောပါ။',
  'ပျော်စရာသတင်းလေးတစ်ခု မျှဝေဖို့ မမေ့ပါနဲ့။',
];
const _care = [
  'နေ့စဉ်အလေ့အထတစ်ခုကို ရိုးရှင်းအောင် လျှော့ကြည့်ပါ။',
  'ဖုန်းကို ခဏချပြီး ကိုယ်နှစ်သက်တဲ့ စာအုပ်လေး ဖတ်ပါ။',
  'စိတ်ပင်ပန်းစေတဲ့ တာဝန်တစ်ခုအတွက် အကူအညီတောင်းပါ။',
  'လကုန်မှာ ကျေးဇူးတင်မိတာ သုံးခုကို ချရေးကြည့်ပါ။',
  'အပတ်စဉ် ကိုယ်ပိုင်အချိန်လေး ဖယ်ထားပါ။',
  'ငယ်ငယ်က ကြိုက်တဲ့ ဝါသနာလေး ပြန်လုပ်ကြည့်ပါ။',
  'ခဏနားတာကို အပြစ်မမြင်ပါနဲ့။',
  'သဘာဝနဲ့ နီးတဲ့နေရာမှာ အေးအေးဆေးဆေး ထိုင်ကြည့်ပါ။',
  'မပြီးသေးတာထက် ပြီးခဲ့တာကိုလည်း အသိအမှတ်ပြုပါ။',
  'ကိုယ်မအားတဲ့အခါ နူးညံ့စွာ ငြင်းတတ်ဖို့ လေ့ကျင့်ပါ။',
  'နေ့သစ်ကို ကိုယ်နှစ်သက်တဲ့ သီချင်းလေးနဲ့ စကြည့်ပါ။',
  'ဒီလရဲ့ အမှတ်တရလေးတစ်ခုကို မှတ်တမ်းတင်ထားပါ။',
];
