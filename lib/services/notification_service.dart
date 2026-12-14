import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../core/myanmar_calendar/myanmar_calendar_engine.dart';
import '../models/user_profile.dart';

/// Timezone-aware local notification scheduler for worldwide Myanmar users:
/// 1) Daily morning horoscope reminder (default 7:00 AM local time, customizable)
///    -> tap payload `'horoscope'` opens Horoscope tab
/// 2) Eve-of-Sabbath / Full Moon reminder at 6:00 PM local time for the next 30 days
///    -> tap payload `'calendar'` opens Calendar tab
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const int _dailyHoroscopeId = 100;
  static const int _weeklyHoroscopeId = 101;
  static const int _sabbathBaseId = 200;
  static const int _maxSabbathSlots = 20;
  static const int sabbathScheduleHorizonDays = 90;

  static const String payloadHoroscope = 'horoscope';
  static const String payloadWeeklyHoroscope = 'weekly_horoscope';
  static const String payloadCalendar = 'calendar';

  static const AndroidNotificationDetails _horoscopeAndroidDetails =
      AndroidNotificationDetails(
    'shwe_yat_daily_horoscope',
    'နေ့စဉ် ဟောစာတမ်း',
    channelDescription: 'မနက်ခင်း နေ့စဉ် ဟောစာတမ်း သတိပေးချက်',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  static const AndroidNotificationDetails _sabbathAndroidDetails =
      AndroidNotificationDetails(
    'shwe_yat_sabbath_eve',
    'ဥပုသ်နေ့ အကြို သတိပေးချက်',
    channelDescription: 'ဥပုသ်နေ့နှင့် လပြည့်နေ့ အကြို ညနေ ၆:၀၀ သတိပေးချက်',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  bool get _isMobilePlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<String?> initialize({
    required void Function(String payload) onTapPayload,
  }) async {
    if (_initialized || !_isMobilePlatform) return null;

    try {
      tz_data.initializeTimeZones();
      try {
        final tzInfo = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(tzInfo.identifier));
      } catch (_) {
        tz.setLocalLocation(tz.UTC);
      }

      const androidInit = AndroidInitializationSettings('ic_stat_shwe_yat');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );

      await _plugin.initialize(
        settings: settings,
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) {
            onTapPayload(payload);
          }
        },
      );

      _initialized = true;

      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp ?? false) {
        return launchDetails?.notificationResponse?.payload;
      }
    } catch (_) {
      // Never crash app startup if notification host is unavailable.
    }
    return null;
  }

  Future<void> requestPermissions() async {
    if (!_isMobilePlatform) return;
    try {
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (_) {
      // Ignore permission request errors on unsupported hosts.
    }
  }

  Future<void> syncSchedules(UserProfile profile) async {
    if (!_initialized || !_isMobilePlatform) return;

    try {
      // Clear previous schedules cleanly.
      await _plugin.cancel(id: _dailyHoroscopeId);
      await _plugin.cancel(id: _weeklyHoroscopeId);
      for (var i = 0; i < _maxSabbathSlots; i++) {
        await _plugin.cancel(id: _sabbathBaseId + i);
      }

      final now = tz.TZDateTime.now(tz.local);

      // 1. Daily Horoscope Morning Reminder (user's local device timezone)
      if (profile.dailyHoroscopeReminder) {
        var nextMorning = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day,
          profile.morningReminderHour,
          profile.morningReminderMinute,
        );
        if (!nextMorning.isAfter(now)) {
          nextMorning = nextMorning.add(const Duration(days: 1));
        }

        await _plugin.zonedSchedule(
          id: _dailyHoroscopeId,
          title: 'Shwe Yat • နေ့စဉ် ဟောစာတမ်း',
          body: 'မင်္ဂလာနံနက်ခင်းပါ — ယနေ့ ဟောစာတမ်း ရောက်ပါပြီ',
          scheduledDate: nextMorning,
          notificationDetails: const NotificationDetails(
            android: _horoscopeAndroidDetails,
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: payloadHoroscope,
        );
      }

      // 2. Optional Sunday 7:00 PM Weekly Horoscope Reminder
      if (profile.weeklyHoroscopeReminder) {
        final daysUntilSunday = (DateTime.sunday - now.weekday) % 7;
        var nextSunday = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + daysUntilSunday,
          19,
          0,
        );
        if (!nextSunday.isAfter(now)) {
          nextSunday = nextSunday.add(const Duration(days: 7));
        }

        await _plugin.zonedSchedule(
          id: _weeklyHoroscopeId,
          title: 'Shwe Yat • တစ်ပတ်စာ ဟောစာတမ်း',
          body: 'လာမည့်အပတ်စာ ဟောစာတမ်း ရောက်ပါပြီ',
          scheduledDate: nextSunday,
          notificationDetails: const NotificationDetails(
            android: _horoscopeAndroidDetails,
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          payload: payloadWeeklyHoroscope,
        );
      }

      // 3. Eve-of-Sabbath / Full Moon Reminders at 6:00 PM for next 90 days
      if (profile.sabbathEveReminder) {
        var slot = 0;
        for (var offset = 1;
            offset <= sabbathScheduleHorizonDays && slot < _maxSabbathSlots;
            offset++) {
          final targetDate = DateTime(now.year, now.month, now.day + offset);
          final mm = MyanmarCalendarEngine.fromGregorian(targetDate);
          if (!mm.isSabbath) continue;

          final eveDate = targetDate.subtract(const Duration(days: 1));
          final fireAt = tz.TZDateTime(
            tz.local,
            eveDate.year,
            eveDate.month,
            eveDate.day,
            18,
            0,
          );
          if (!fireAt.isAfter(now)) continue;

          final body = mm.isFullMoon
              ? 'မနက်ဖြန် ${mm.fullLunarLabelMm} (ဥပုသ်နေ့) ဖြစ်ပါသည်'
              : 'မနက်ဖြန် ဥပုသ်နေ့ ဖြစ်ပါသည်';

          await _plugin.zonedSchedule(
            id: _sabbathBaseId + slot,
            title: 'Shwe Yat • ဥပုသ်နေ့ သတိပေးချက်',
            body: body,
            scheduledDate: fireAt,
            notificationDetails: const NotificationDetails(
              android: _sabbathAndroidDetails,
              iOS: DarwinNotificationDetails(),
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            payload: payloadCalendar,
          );
          slot++;
        }
      }
    } catch (_) {
      // Never crash if OS alarm scheduling is restricted.
    }
  }
}
