import '../../models/user_profile.dart';

/// Traditional Myanmar planetary relationship between two day-signs.
enum PlanetaryRelation {
  innerFriend, // အတွင်းမိတ် (အောင်-ပ၊ ကု-လား၊ ဆွေ-သား၊ တော်-ရင်း)
  harmonyPair, // အိမ်ထောင်ဖက် / သဟဇာတ (ဓမ္မာ-သောက-အင်းဝ-ရာဇာ)
  innerEnemy, // အတွင်းရန် (ဦး-ညို၊ ခေ-မာ၊ သု-တ၊ ဝေ-ရာ)
  neutral, // သာမန်
}

/// Daily planetary alignment result for a user's birth-day sign on a given date.
class DailyPlanetaryAlignment {
  const DailyPlanetaryAlignment({
    required this.birthSign,
    required this.daySign,
    required this.relation,
    required this.badgeMm,
    required this.starRating,
    required this.toneKey,
    required this.pairNameMm,
  });

  final MyanmarSign birthSign;
  final MyanmarSign daySign;
  final PlanetaryRelation relation;

  /// e.g. `မိတ်ဖက်နေ့`, `သဟဇာတနေ့`, `သတိထားရန်နေ့`, `သာမန်နေ့`
  final String badgeMm;

  /// 5 = Friend/Harmony, 4 = Neutral, 3 = Caution/Enemy
  final int starRating;

  /// `'positive'`, `'balanced'`, or `'cautious'`
  final String toneKey;

  /// Traditional mnemonic name if matched (e.g., `အောင်-ပ`, `ဓမ္မာ`, `ဦး-ညို`), else empty.
  final String pairNameMm;
}

/// Two-sign compatibility report for Love/Marriage and Friendship/Business.
class SignCompatibilityReport {
  const SignCompatibilityReport({
    required this.signA,
    required this.signB,
    required this.relation,
    required this.pairMnemonicMm,
    required this.loveScore,
    required this.loveBadgeMm,
    required this.loveSummaryMm,
    required this.businessScore,
    required this.businessBadgeMm,
    required this.businessSummaryMm,
    required this.sharedAdviceMm,
  });

  final MyanmarSign signA;
  final MyanmarSign signB;
  final PlanetaryRelation relation;
  final String pairMnemonicMm;

  /// 3..5 stars
  final int loveScore;
  final String loveBadgeMm;
  final String loveSummaryMm;

  /// 3..5 stars
  final int businessScore;
  final String businessBadgeMm;
  final String businessSummaryMm;

  final String sharedAdviceMm;
}

/// Pure-Dart traditional Myanmar Baydin planetary relationship engine.
class BaydinEngine {
  const BaydinEngine._();

  static bool _matchesPair(
    MyanmarSign a,
    MyanmarSign b,
    MyanmarSign p1,
    MyanmarSign p2,
  ) {
    return (a == p1 && b == p2) || (a == p2 && b == p1);
  }

  /// Evaluates traditional Myanmar planetary relationship between [a] and [b].
  static ({PlanetaryRelation relation, String mnemonic}) evaluatePair(
    MyanmarSign a,
    MyanmarSign b,
  ) {
    // Inner Friends (အတွင်းမိတ် — အောင်-ပ၊ ကု-လား၊ ဆွေ-သား၊ တော်-ရင်း)
    if (_matchesPair(a, b, MyanmarSign.sun, MyanmarSign.thu)) {
      return (relation: PlanetaryRelation.innerFriend, mnemonic: 'အောင်-ပ');
    }
    if (_matchesPair(a, b, MyanmarSign.mon, MyanmarSign.wed)) {
      return (relation: PlanetaryRelation.innerFriend, mnemonic: 'ကု-လား');
    }
    if (_matchesPair(a, b, MyanmarSign.tue, MyanmarSign.fri)) {
      return (relation: PlanetaryRelation.innerFriend, mnemonic: 'ဆွေ-သား');
    }
    if (_matchesPair(a, b, MyanmarSign.sat, MyanmarSign.rahu)) {
      return (relation: PlanetaryRelation.innerFriend, mnemonic: 'တော်-ရင်း');
    }

    // Marriage / Harmony Pairs (အိမ်ထောင်ဖက် — ဓမ္မာ-သောက-အင်းဝ-ရာဇာ)
    if (_matchesPair(a, b, MyanmarSign.sat, MyanmarSign.thu)) {
      return (relation: PlanetaryRelation.harmonyPair, mnemonic: 'ဓမ္မာ');
    }
    if (_matchesPair(a, b, MyanmarSign.fri, MyanmarSign.mon)) {
      return (relation: PlanetaryRelation.harmonyPair, mnemonic: 'သောက');
    }
    if (_matchesPair(a, b, MyanmarSign.sun, MyanmarSign.wed)) {
      return (relation: PlanetaryRelation.harmonyPair, mnemonic: 'အင်းဝ');
    }
    if (_matchesPair(a, b, MyanmarSign.rahu, MyanmarSign.tue)) {
      return (relation: PlanetaryRelation.harmonyPair, mnemonic: 'ရာဇာ');
    }

    // Inner Enemies (အတွင်းရန် — ဦး-ညို၊ ခေ-မာ၊ သု-တ၊ ဝေ-ရာ)
    if (_matchesPair(a, b, MyanmarSign.sun, MyanmarSign.tue)) {
      return (relation: PlanetaryRelation.innerEnemy, mnemonic: 'ဦး-ညို');
    }
    if (_matchesPair(a, b, MyanmarSign.mon, MyanmarSign.thu)) {
      return (relation: PlanetaryRelation.innerEnemy, mnemonic: 'ခေ-မာ');
    }
    if (_matchesPair(a, b, MyanmarSign.fri, MyanmarSign.sat)) {
      return (relation: PlanetaryRelation.innerEnemy, mnemonic: 'သု-တ');
    }
    if (_matchesPair(a, b, MyanmarSign.wed, MyanmarSign.rahu)) {
      return (relation: PlanetaryRelation.innerEnemy, mnemonic: 'ဝေ-ရာ');
    }

    return (relation: PlanetaryRelation.neutral, mnemonic: '');
  }

  /// Maps a Gregorian [DateTime] weekday to its Myanmar weekday sign.
  static MyanmarSign weekdaySignFor(DateTime date) {
    switch (date.weekday) {
      case DateTime.sunday:
        return MyanmarSign.sun;
      case DateTime.monday:
        return MyanmarSign.mon;
      case DateTime.tuesday:
        return MyanmarSign.tue;
      case DateTime.wednesday:
        return MyanmarSign.wed;
      case DateTime.thursday:
        return MyanmarSign.thu;
      case DateTime.friday:
        return MyanmarSign.fri;
      case DateTime.saturday:
        return MyanmarSign.sat;
      default:
        return MyanmarSign.mon;
    }
  }

  /// Computes today's planetary alignment for [birthSign] on [date].
  static DailyPlanetaryAlignment dailyAlignment(
    MyanmarSign birthSign,
    DateTime date,
  ) {
    final daySign = weekdaySignFor(date);
    final eval = evaluatePair(birthSign, daySign);

    switch (eval.relation) {
      case PlanetaryRelation.innerFriend:
        return DailyPlanetaryAlignment(
          birthSign: birthSign,
          daySign: daySign,
          relation: eval.relation,
          badgeMm: 'မိတ်ဖက်နေ့',
          starRating: 5,
          toneKey: 'positive',
          pairNameMm: eval.mnemonic,
        );
      case PlanetaryRelation.harmonyPair:
        return DailyPlanetaryAlignment(
          birthSign: birthSign,
          daySign: daySign,
          relation: eval.relation,
          badgeMm: 'သဟဇာတနေ့',
          starRating: 5,
          toneKey: 'positive',
          pairNameMm: eval.mnemonic,
        );
      case PlanetaryRelation.innerEnemy:
        return DailyPlanetaryAlignment(
          birthSign: birthSign,
          daySign: daySign,
          relation: eval.relation,
          badgeMm: 'သတိထားရန်နေ့',
          starRating: 3,
          toneKey: 'cautious',
          pairNameMm: eval.mnemonic,
        );
      case PlanetaryRelation.neutral:
        return DailyPlanetaryAlignment(
          birthSign: birthSign,
          daySign: daySign,
          relation: eval.relation,
          badgeMm: 'သာမန်နေ့',
          starRating: 4,
          toneKey: 'balanced',
          pairNameMm: '',
        );
    }
  }

  /// Evaluates both Love/Marriage and Friendship/Business compatibility for any two signs.
  static SignCompatibilityReport checkCompatibility(
    MyanmarSign a,
    MyanmarSign b,
  ) {
    if (a == b) {
      return SignCompatibilityReport(
        signA: a,
        signB: b,
        relation: PlanetaryRelation.neutral,
        pairMnemonicMm: 'နေ့နံတူ',
        loveScore: 4,
        loveBadgeMm: 'စိတ်တူကိုယ်တူ',
        loveSummaryMm:
            'နေ့နံတူညီကြသဖြင့် အတွေးအခေါ်နှင့် ခံစားချက်ချင်း နားလည်ရလွယ်ကူသည်။ တစ်ဦးနှင့်တစ်ဦး အလျှော့ပေး နားလည်ပေးပါက ပိုမိုခိုင်မာနွေးထွေးမည်။',
        businessScore: 4,
        businessBadgeMm: 'ရည်မှန်းချက်တူ',
        businessSummaryMm:
            'လုပ်ငန်းပုံစံနှင့် ရည်မှန်းချက်ချင်း တူညီတတ်သဖြင့် အတူတကွ ကြိုးစားလုပ်ဆောင်ရာတွင် ညီညွတ်မှုရှိသည်။ တာဝန်ခွဲဝေမှု ရှင်းလင်းထားပါက ပိုမိုထိရောက်မည်။',
        sharedAdviceMm:
            'တူညီသော အားသာချက်များကို စုစည်းပြီး စကားပြောဆိုရာတွင် စိတ်ရှည်နားထောင်ပေးခြင်းက အကောင်းဆုံးဖြစ်သည်။',
      );
    }

    final eval = evaluatePair(a, b);
    switch (eval.relation) {
      case PlanetaryRelation.harmonyPair:
        return SignCompatibilityReport(
          signA: a,
          signB: b,
          relation: eval.relation,
          pairMnemonicMm: '${eval.mnemonic} (အိမ်ထောင်ဖက်)',
          loveScore: 5,
          loveBadgeMm: 'အိမ်ထောင်ဖက် သဟဇာတ',
          loveSummaryMm:
              'မြန်မာ့ရိုးရာ ဓမ္မာ-သောက-အင်းဝ-ရာဇာ (${eval.mnemonic}) အတွဲဖြစ်သဖြင့် ချစ်ခင်နားလည်မှုနှင့် အိမ်တွင်းရေး သာယာအေးချမ်းမှု အားကောင်းသော တွဲဖက်ဖြစ်သည်။',
          businessScore: 4,
          businessBadgeMm: 'ပူးပေါင်းဆောင်ရွက်မှု ကောင်း',
          businessSummaryMm:
              'တစ်ဦး၏ လိုအပ်ချက်ကို တစ်ဦးက ဖြည့်ဆည်းပေးနိုင်သဖြင့် ရေရှည်လုပ်ငန်းနှင့် မိတ်ဆွေဆက်ဆံရေးတွင် ယုံကြည်မှု ခိုင်မာတတ်သည်။',
          sharedAdviceMm:
              'မေတ္တာစေတနာနှင့် ပွင့်လင်းမှုကို ဆက်လက်ထိန်းသိမ်းသွားပါက အတူတကွ တိုးတက်ပျော်ရွှင်နိုင်မည်။',
        );
      case PlanetaryRelation.innerFriend:
        return SignCompatibilityReport(
          signA: a,
          signB: b,
          relation: eval.relation,
          pairMnemonicMm: '${eval.mnemonic} (အတွင်းမိတ်)',
          loveScore: 4,
          loveBadgeMm: 'မေတ္တာမိတ်ဖက်',
          loveSummaryMm:
              'အတွင်းမိတ် (${eval.mnemonic}) တွဲဖက်ဖြစ်သဖြင့် မိတ်ဆွေကောင်းသဖွယ် နွေးထွေးဖေးမတတ်ပြီး စိတ်ချမ်းသာဖွယ် ဆက်ဆံရေးကို တည်ဆောက်နိုင်သည်။',
          businessScore: 5,
          businessBadgeMm: 'အတွင်းမိတ် စီးပွားဖက်',
          businessSummaryMm:
              'စီးပွားရေးနှင့် အလုပ်အကိုင် ပူးပေါင်းဆောင်ရွက်ရာတွင် အထူးသင့်လျော်သော အတွင်းမိတ်ဖြစ်သည်။ အချင်းချင်း အကြံကောင်းပေး၍ အောင်မြင်မှုရနိုင်သည်။',
          sharedAdviceMm:
              'အတူတကွ စိတ်ကူးသစ်များ ဖန်တီးပြီး အချင်းချင်း အားပေးဖေးမခြင်းဖြင့် ရလဒ်ကောင်းများ ရရှိနိုင်သည်။',
        );
      case PlanetaryRelation.innerEnemy:
        return SignCompatibilityReport(
          signA: a,
          signB: b,
          relation: eval.relation,
          pairMnemonicMm: '${eval.mnemonic} (အတွင်းရန်)',
          loveScore: 3,
          loveBadgeMm: 'နားလည်မှု ညှိနှိုင်းသင့်',
          loveSummaryMm:
              'ရိုးရာအရ အတွင်းရန် (${eval.mnemonic}) အတွဲဟု ခေါ်သော်လည်း အမြင်မတူမှုလေးများကို စိတ်ရှည်သည်းခံ၍ ညှိနှိုင်းပြောဆိုတတ်ပါက ခိုင်မာသော ဆက်ဆံရေးဖြစ်လာနိုင်သည်။',
          businessScore: 3,
          businessBadgeMm: 'စည်းကမ်းတကျ ညှိနှိုင်းသင့်',
          businessSummaryMm:
              'အလုပ်လုပ်ပုံနှင့် ဆုံးဖြတ်ချက်ချပုံ ကွဲပြားတတ်သဖြင့် တာဝန်နှင့် စည်းကမ်းများကို အစကတည်းက ပွင့်လင်းစွာ သတ်မှတ်ထားလျှင် အဆင်ပြေနိုင်သည်။',
          sharedAdviceMm:
              'စိတ်လိုက်မာန်ပါ စကားမပြောဘဲ တစ်ဖက်သား၏ အမြင်ကို ခဏနားထောင်ပေးခြင်းက အကောင်းဆုံး သော့ချက်ဖြစ်သည်။',
        );
      case PlanetaryRelation.neutral:
        return SignCompatibilityReport(
          signA: a,
          signB: b,
          relation: eval.relation,
          pairMnemonicMm: 'သာမန်တွဲဖက်',
          loveScore: 4,
          loveBadgeMm: 'တည်ငြိမ်အေးချမ်း',
          loveSummaryMm:
              'အစွန်းမရောက်ဘဲ တည်ငြိမ်အေးချမ်းသော တွဲဖက်ဖြစ်သည်။ နေ့စဉ် ဂရုစိုက်မှုနှင့် ရိုးသားပွင့်လင်းမှုဖြင့် ချစ်ခင်မှု ပိုမိုနက်ရှိုင်းလာနိုင်သည်။',
          businessScore: 4,
          businessBadgeMm: 'သင့်တင့်မျှတ',
          businessSummaryMm:
              'မိတ်ဆွေနှင့် လုပ်ငန်းတွဲဖက်ရာတွင် မျှတတည်ငြိမ်မှုရှိသည်။ ပုံမှန်ဆက်သွယ်ညှိနှိုင်းမှုဖြင့် ရေရှည်အဆင်ပြေချောမွေ့နိုင်သည်။',
          sharedAdviceMm:
              'အချင်းချင်း လေးစားမှုနှင့် ပုံမှန်ဆက်သွယ်မှုကို ထိန်းထားခြင်းဖြင့် ငြိမ်းချမ်းသာယာသော ဆက်ဆံရေး ဖြစ်စေမည်။',
        );
    }
  }
}
