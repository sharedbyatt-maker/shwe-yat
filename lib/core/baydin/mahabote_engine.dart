import '../myanmar_calendar/myanmar_calendar_engine.dart';
import '../myanmar_calendar/myanmar_date.dart';

/// Traditional 7 Mahabote houses (မဟာဘုတ် ၇ ဖွား).
enum MahaboteHouse {
  binga('ဘင်္ဂ', 'Binga'),
  marana('မရဏ', 'Marana'),
  ahtun('အထွန်း', 'Ahtun'),
  thike('သိုက်', 'Thike'),
  yaza('ရာဇ', 'Yaza'),
  puti('ပုတိ', 'Puti'),
  adipati('အဓိပတိ', 'Adipati');

  const MahaboteHouse(this.nameMm, this.nameEn);
  final String nameMm;
  final String nameEn;
}

class MahaboteProfile {
  const MahaboteProfile({
    required this.house,
    required this.taglineMm,
    required this.personalityMm,
    required this.strengthsMm,
    required this.careerMm,
    required this.guidanceMm,
  });

  final MahaboteHouse house;
  final String taglineMm;
  final String personalityMm;
  final String strengthsMm;
  final String careerMm;
  final String guidanceMm;
}

/// Complete offline Mahabote calculation result for a Gregorian birth date.
class MahaboteResult {
  const MahaboteResult({
    required this.birthDate,
    required this.myanmarBirthYear,
    required this.remainder,
    required this.birthWeekday,
    required this.userHouse,
    required this.houseToWeekday,
    required this.profile,
  });

  final DateTime birthDate;

  /// Exact Myanmar Era (ME) birth year (accounts for Thingyan / Myanmar New Year).
  final int myanmarBirthYear;

  /// `r = ME % 7` (0 = Sat, 1 = Sun, ..., 6 = Fri).
  final int remainder;

  /// `0 = Sat, 1 = Sun, 2 = Mon, 3 = Tue, 4 = Wed, 5 = Thu, 6 = Fri`.
  final int birthWeekday;

  final MahaboteHouse userHouse;

  /// Maps each of the 7 Mahabote houses to its weekday index (0..6).
  final Map<MahaboteHouse, int> houseToWeekday;

  final MahaboteProfile profile;

  String get myanmarBirthYearMm => MyanmarDate.toMyanmarDigits(myanmarBirthYear);

  /// Myanmar traditional numeral for a weekday index (`0=၀(စနေ)`, `1=၁(နွေ)` .. `6=၆(ကြာ)`).
  static String weekdayNumberMm(int wd) {
    final normalized = wd % 7;
    return MyanmarDate.toMyanmarDigits(normalized);
  }

  static String weekdayShortMm(int wd) {
    const names = <String>['စနေ', 'နွေ', 'လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ'];
    return names[wd % 7];
  }
}

/// Pure-Dart 100% offline Mahabote (မဟာဘုတ် ၇ ဖွား) calculator.
class MahaboteEngine {
  const MahaboteEngine._();

  /// Calculates the traditional Mahabote chart from [birthDate].
  /// Uses [MyanmarCalendarEngine] so dates before/after Thingyan get their
  /// exact Myanmar Era (ME) birth year.
  static MahaboteResult calculate(DateTime birthDate) {
    final normalized = DateTime(birthDate.year, birthDate.month, birthDate.day);
    final mmDate = MyanmarCalendarEngine.fromGregorian(normalized);
    final meYear = mmDate.myanmarYear;
    final r = meYear % 7; // 0=Sat, 1=Sun, 2=Mon, 3=Tue, 4=Wed, 5=Thu, 6=Fri
    final birthWd = mmDate.weekday; // 0=Sat .. 6=Fri

    // Exact traditional +3 mod 7 sequence starting from r:
    // r -> ဘင်္ဂ, (r+3)%7 -> မရဏ, (r+6)%7 -> အထွန်း, (r+2)%7 -> သိုက်,
    // (r+5)%7 -> ရာဇ, (r+1)%7 -> ပုတိ, (r+4)%7 -> အဓိပတိ.
    final houseMap = <MahaboteHouse, int>{
      MahaboteHouse.binga: r,
      MahaboteHouse.marana: (r + 3) % 7,
      MahaboteHouse.ahtun: (r + 6) % 7,
      MahaboteHouse.thike: (r + 2) % 7,
      MahaboteHouse.yaza: (r + 5) % 7,
      MahaboteHouse.puti: (r + 1) % 7,
      MahaboteHouse.adipati: (r + 4) % 7,
    };

    final userHouse = houseMap.entries
        .firstWhere((e) => e.value == birthWd)
        .key;

    return MahaboteResult(
      birthDate: normalized,
      myanmarBirthYear: meYear,
      remainder: r,
      birthWeekday: birthWd,
      userHouse: userHouse,
      houseToWeekday: houseMap,
      profile: profileFor(userHouse),
    );
  }

  static MahaboteProfile profileFor(MahaboteHouse house) {
    switch (house) {
      case MahaboteHouse.binga:
        return const MahaboteProfile(
          house: MahaboteHouse.binga,
          taglineMm: 'လွတ်လပ်တွေးခေါ်တတ်ပြီး ကိုယ်ပိုင်လမ်းဖောက်တတ်သူ',
          personalityMm:
              'ဘင်္ဂဖွားများသည် စိတ်ဓာတ်ခိုင်မာပြီး အပြောင်းအလဲများကြားတွင် လိုက်လျောညီထွေ ရှင်သန်နိုင်စွမ်း မြင့်မားသူများဖြစ်သည်။ မိမိယုံကြည်ရာကို ရဲရင့်စွာ လျှောက်လှမ်းတတ်သည်။',
          strengthsMm:
              'အခက်အခဲကို မကြောက်ဘဲ ပြန်လည်ထူထောင်နိုင်စွမ်း၊ စူးစမ်းလေ့လာလိုစိတ်နှင့် လွတ်လပ်သော အတွေးအမြင်ရှိခြင်း။',
          careerMm:
              'နည်းပညာ၊ ခရီးသွားလာရေး၊ ကိုယ်ပိုင်လုပ်ငန်း၊ ဖန်တီးမှုနှင့် အပြောင်းအလဲမြန်သော ကဏ္ဍများနှင့် သင့်လျော်သည်။',
          guidanceMm:
              'အရေးကြီးဆုံးဖြတ်ချက်များတွင် စိတ်အေးအေးထား၍ အစီအစဉ်တကျ ဆောင်ရွက်ခြင်းဖြင့် ရေရှည်တည်ငြိမ်မှု ပိုမိုရရှိနိုင်သည်။',
        );
      case MahaboteHouse.marana:
        return const MahaboteProfile(
          house: MahaboteHouse.marana,
          taglineMm: 'စိတ်ရှည်သည်းခံပြီး နက်နဲစွာ စဉ်းစားတတ်သူ',
          personalityMm:
              'မရဏဖွားများသည် အပေါ်ယံထက် အနှစ်သာရကို တန်ဖိုးထားတတ်ပြီး စိတ်ထားနူးညံ့သိမ်မွေ့သည်။ အခြေအနေများကို နက်နက်နဲနဲ သုံးသပ်နိုင်စွမ်း ရှိသူများဖြစ်သည်။',
          strengthsMm:
              'ဇွဲလုံ့လကြီးမားခြင်း၊ သစ္စာရှိခြင်း၊ စာနာနားလည်တတ်ခြင်းနှင့် ခက်ခဲသော ကိစ္စများကို စိတ်ရှည်စွာ ဖြေရှင်းနိုင်ခြင်း။',
          careerMm:
              'သုတေသန၊ ပညာရေး၊ စာရင်းအင်း၊ အကြံပေးလုပ်ငန်း၊ ကျန်းမာရေးနှင့် လူမှုကူညီရေး ကဏ္ဍများနှင့် သင့်လျော်သည်။',
          guidanceMm:
              'စိတ်ပူပန်မှုများကို တစ်ဦးတည်း ကြိတ်မခံဘဲ မိမိ၏ အားသာချက်ကို ယုံကြည်၍ တစ်ဆင့်ချင်း ရှေ့ဆက်ပါ။',
        );
      case MahaboteHouse.ahtun:
        return const MahaboteProfile(
          house: MahaboteHouse.ahtun,
          taglineMm: 'ထင်ပေါ်ကျော်ကြားပြီး ဉာဏ်ပညာထွန်းလင်းသူ',
          personalityMm:
              'အထွန်းဖွားများသည် ဆွဲဆောင်မှုရှိပြီး လူအများကြား ထင်ရှားတတ်သူများဖြစ်သည်။ စကားပြောဆိုမှု ပြေပြစ်ကာ ဉာဏ်ပညာနှင့် အမြင်ကျယ်ပြန့်မှု ရှိသည်။',
          strengthsMm:
              'ဆက်သွယ်ပြောဆိုမှု ကောင်းမွန်ခြင်း၊ သင်ယူလွယ်ခြင်း၊ တီထွင်ဖန်တီးနိုင်စွမ်းနှင့် လူချစ်လူခင် ပေါများခြင်း။',
          careerMm:
              'မီဒီယာ၊ အနုပညာ၊ ဒီဇိုင်း၊ ပညာရေး၊ ဈေးကွက်ရှာဖွေရေးနှင့် လူထုဆက်ဆံရေး ကဏ္ဍများတွင် ထွန်းပေါက်တတ်သည်။',
          guidanceMm:
              'အောင်မြင်မှုရရှိချိန်တိုင်း နှိမ့်ချရိုးသားမှုနှင့် စဉ်ဆက်မပြတ် လေ့လာမှုကို ဆက်ထိန်းသွားပါ။',
        );
      case MahaboteHouse.thike:
        return const MahaboteProfile(
          house: MahaboteHouse.thike,
          taglineMm: 'စနစ်တကျ စုဆောင်းစီမံတတ်ပြီး တည်ငြိမ်သူ',
          personalityMm:
              'သိုက်ဖွားများသည် လက်တွေ့ကျကျ စဉ်းစားတတ်ပြီး မိသားစုနှင့် အနာဂတ်တည်ငြိမ်ရေးကို အလေးထားသူများဖြစ်သည်။ စည်းကမ်းရှိပြီး ယုံကြည်စိတ်ချရသည်။',
          strengthsMm:
              'စီမံခန့်ခွဲမှု ကောင်းမွန်ခြင်း၊ စနစ်တကျ စုဆောင်းထိန်းသိမ်းနိုင်ခြင်းနှင့် တာဝန်ယူမှု မြင့်မားခြင်း။',
          careerMm:
              'စီးပွားရေးစီမံခန့်ခွဲမှု၊ ဘဏ္ဍာရေး၊ ကုန်သွယ်ရေး၊ အိမ်ခြံမြေနှင့် ရေရှည်တည်ဆောက်ရသော လုပ်ငန်းများနှင့် သင့်လျော်သည်။',
          guidanceMm:
              'စနစ်တကျ စီမံခြင်းအပြင် အခွင့်အလမ်းသစ်များကိုလည်း ပွင့်လင်းစွာ လေ့လာကြည့်ခြင်းက ပိုမိုတိုးတက်စေမည်။',
        );
      case MahaboteHouse.yaza:
        return const MahaboteProfile(
          house: MahaboteHouse.yaza,
          taglineMm: 'ခေါင်းဆောင်နိုင်စွမ်းရှိပြီး ဂုဏ်သိက္ခာတည်ကြည်သူ',
          personalityMm:
              'ရာဇဖွားများသည် ကိုယ်ပိုင်ယုံကြည်မှု မြင့်မားပြီး အများ၏ လေးစားယုံကြည်မှုကို ရရှိတတ်သူများဖြစ်သည်။ ရည်မှန်းချက်ကြီးမားကာ တာဝန်ယူလိုစိတ် ပြင်းထန်သည်။',
          strengthsMm:
              'ဦးဆောင်နိုင်စွမ်း၊ ဆုံးဖြတ်ချက်ပြတ်သားခြင်း၊ မေတ္တာစိတ်ကြီးမားခြင်းနှင့် အဖွဲ့အစည်းကို စုစည်းနိုင်ခြင်း။',
          careerMm:
              'စီမံအုပ်ချုပ်ရေး၊ ခေါင်းဆောင်မှုကဏ္ဍ၊ ဥပဒေ၊ စွန့်ဦးတီထွင်လုပ်ငန်းနှင့် ပရောဂျက်ဦးဆောင်မှုများနှင့် သင့်လျော်သည်။',
          guidanceMm:
              'ပတ်ဝန်းကျင်၏ အကြံဉာဏ်ကို နွေးထွေးစွာ နားထောင်ပေးခြင်းဖြင့် မိမိ၏ ခေါင်းဆောင်မှု ပိုမိုတောက်ပလာမည်။',
        );
      case MahaboteHouse.puti:
        return const MahaboteProfile(
          house: MahaboteHouse.puti,
          taglineMm: 'ဖန်တီးမှုအားကောင်းပြီး စိတ်နှလုံးနွေးထွေးသူ',
          personalityMm:
              'ပုတိဖွားများသည် အနုပညာစိတ်ထားနှင့် စိတ်ကူးဉာဏ်ကြွယ်ဝသူများဖြစ်သည်။ ပတ်ဝန်းကျင်ကို နွေးထွေးပျော်ရွှင်စေတတ်ပြီး လိုက်လျောညီထွေ နေထိုင်တတ်သည်။',
          strengthsMm:
              'ဖန်တီးမှုစွမ်းရည်၊ ဖော်ရွေပျူငှာခြင်း၊ အခြေအနေသစ်များနှင့် အလွယ်တကူ ညှိယူနိုင်ခြင်း။',
          careerMm:
              'အနုပညာ၊ ဝန်ဆောင်မှုလုပ်ငန်း၊ အစားအသောက်၊ ဒီဇိုင်း၊ ဖျော်ဖြေရေးနှင့် ဖန်တီးမှုအခြေခံ လုပ်ငန်းများနှင့် သင့်လျော်သည်။',
          guidanceMm:
              'စိတ်ကူးကောင်းများကို အချိန်ဇယားဆွဲ၍ လက်တွေ့ပြီးမြောက်အောင် ဆက်လုပ်သွားပါက အောင်မြင်မှုကြီး ရရှိနိုင်သည်။',
        );
      case MahaboteHouse.adipati:
        return const MahaboteProfile(
          house: MahaboteHouse.adipati,
          taglineMm: 'ရည်မှန်းချက်မြင့်မားပြီး အမြင်ကျယ်ပြန့်သူ',
          personalityMm:
              'အဓိပတိဖွားများသည် ကြီးမားသော ရည်မှန်းချက်နှင့် ကိုယ်ပိုင်မူဝါဒ ခိုင်မာသူများဖြစ်သည်။ ဘဝတွင် အဆင့်အတန်းမြင့်မားစွာ ရပ်တည်လိုစိတ်နှင့် ကြိုးစားအားထုတ်မှု ရှိသည်။',
          strengthsMm:
              'မဟာဗျူဟာကျကျ တွေးခေါ်နိုင်ခြင်း၊ မိမိကိုယ်ကို ယုံကြည်ခြင်း၊ ခံနိုင်ရည်ရှိခြင်းနှင့် ကြီးမားသော တာဝန်များ ထမ်းဆောင်နိုင်ခြင်း။',
          careerMm:
              'အကြီးတန်းစီမံခန့်ခွဲမှု၊ စွန့်ဦးတီထွင်လုပ်ငန်း၊ ဗိသုကာ၊ နည်းပညာဦးဆောင်မှုနှင့် နိုင်ငံတကာလုပ်ငန်းများနှင့် သင့်လျော်သည်။',
          guidanceMm:
              'ရည်မှန်းချက်ကြီးမားသလောက် မိသားစုနှင့် ကျန်းမာရေးအတွက် အနားယူချိန် မျှတအောင် ထိန်းညှိပေးပါ။',
        );
    }
  }
}
