import '../models/user_profile.dart';
import '../models/weather_data.dart';
import '../core/myanmar_calendar/myanmar_calendar_engine.dart';
import 'reminders.dart';

typedef Alert = ({DateTime at, String message, String payload, bool personal});

/// One repeating morning slot plus one combined smart slot per civil date.
/// Include elapsed candidates in priority decisions so refreshes cannot refill
/// a delivered slot. Personal reminders are grouped separately by fire date.
List<Alert> planAlerts(
  UserProfile profile,
  DateTime now,
  List<Reminder> items,
  WeatherReport? weather, {
  int horizon = 90,
}) {
  if (!profile.onboardingCompleted) return [];
  final result = <Alert>[];
  final personal = <DateTime, List<int>>{};
  if (profile.personalReminders) {
    for (final item in items) {
      var next = item.next(civil(now, item.lead));
      while (next != null) {
        final day = civil(next, -item.lead);
        final at = DateTime(day.year, day.month, day.day, 8);
        if (at.isAfter(now)) (personal[at] ??= []).add(item.lead);
        if (daysUntil(day, now) >= horizon || item.repeat == RepeatRule.once) {
          break;
        }
        next = item.next(civil(next, 1));
      }
    }
  }
  for (final e in personal.entries) {
    final labels = e.value
        .toSet()
        .map((n) => n == 0 ? 'ယနေ့' : '$n ရက်အကြာ')
        .join('၊ ');
    result.add((
      at: e.key,
      message: '$labels • ကိုယ်ပိုင်သတိပေးချက် ${e.value.length} ခု ရှိပါတယ်။',
      payload: 'calendar',
      personal: true,
    ));
  }
  final birthday = profile.birthDate;
  for (var i = 0; i < horizon; i++) {
    final day = civil(now, i);
    final birthdayToday =
        profile.birthdayGreeting &&
        birthday?.month == day.month &&
        birthday?.day == day.day;
    final eve =
        profile.sabbathEveReminder &&
        MyanmarCalendarEngine.fromGregorian(civil(day, 1)).isSabbath;
    final weekly =
        profile.weeklyHoroscopeReminder && day.weekday == DateTime.sunday;
    final rain =
        profile.rainAlert &&
        weather != null &&
        weather.cityId == profile.city.id &&
        !weather.isOutdated(now) &&
        weather.daily.any(
          (d) => d.dateOnly == day && (d.rainChance ?? 0) >= 70,
        );
    final messages = [
      if (birthdayToday) 'မွေးနေ့မှာ ပျော်ရွှင်ပါစေ။',
      if (rain) 'မိုးရွာနိုင်ခြေများလို့ ထီးယူဖို့ သတိရပါ။',
      if (eve) 'မနက်ဖြန် ဥပုသ်နေ့ပါ။',
      if (weekly) 'လာမယ့်အပတ်စာ ဟောစာတမ်းကို ကြည့်နိုင်ပါပြီ။',
    ];
    if (messages.isEmpty) continue;
    // A weather refresh must not cause a second non-personal alert
    // for an evening event already included earlier in the day.
    final hour = birthdayToday
        ? 9
        : eve
        ? 18
        : weekly
        ? 19
        : 9;
    final at = DateTime(day.year, day.month, day.day, hour);
    if (at.isAfter(now)) {
      result.add((
        at: at,
        message: messages.join(' '),
        payload: weekly
            ? 'weekly_horoscope'
            : eve
            ? 'calendar'
            : 'home',
        personal: false,
      ));
    }
  }
  return result..sort((a, b) => a.at.compareTo(b.at));
}
