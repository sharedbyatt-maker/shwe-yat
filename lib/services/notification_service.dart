import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'notification_plan.dart';
import 'reminders.dart';
import '../models/weather_data.dart';
import '../models/user_profile.dart';

/// Device-local alarms rebuilt on edits, forecast refresh and app resume.
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const int _dailyHoroscopeId = 100;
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

  static const _smart = AndroidNotificationDetails(
    'shwe_yat_smart',
    'နေ့စဉ် အသိပေးချက်များ',
  );
  static const _personal = AndroidNotificationDetails(
    'shwe_yat_personal',
    'ကိုယ်ပိုင်သတိပေးချက်များ',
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
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    } catch (_) {
      // Ignore permission request errors on unsupported hosts.
    }
  }

  List<Reminder> reminders = const [];
  WeatherReport? forecast;
  Future<void> _tail = Future.value();
  Future<void> syncSchedules(UserProfile profile) =>
      _tail = _tail.then((_) => _sync(profile));
  Future<void> _sync(UserProfile profile) async {
    if (!_initialized || !_isMobilePlatform) return;
    try {
      await _plugin.cancelAllPendingNotifications();
      if (!profile.onboardingCompleted) {
        await _plugin.cancelAll();
        return;
      }
      final now = tz.TZDateTime.now(tz.local);
      final local = DateTime(
        now.year,
        now.month,
        now.day,
        now.hour,
        now.minute,
        now.second,
      );
      final plan = planAlerts(profile, local, reminders, forecast);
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
          nextMorning = tz.TZDateTime(
            tz.local,
            now.year,
            now.month,
            now.day + 1,
            profile.morningReminderHour,
            profile.morningReminderMinute,
          );
        }

        await _plugin.zonedSchedule(
          id: _dailyHoroscopeId,
          title: 'Shwe Yat • နေ့စဉ်အကျဉ်းချုပ်',
          body: 'ယနေ့ ဟောစာတမ်း၊ ရာသီဥတုနဲ့ သတိပေးချက်တွေ ကြည့်ရအောင်။',
          scheduledDate: nextMorning,
          notificationDetails: const NotificationDetails(
            android: _horoscopeAndroidDetails,
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: 'home',
        );
      }

      var id = 300;
      // Reserve one of the iOS 64 pending slots for the morning briefing.
      for (final alert in plan.take(Platform.isIOS ? 63 : 450)) {
        final d = alert.at;
        await _plugin.zonedSchedule(
          id: id++,
          title: 'Shwe Yat',
          body: alert.message,
          scheduledDate: tz.TZDateTime(
            tz.local,
            d.year,
            d.month,
            d.day,
            d.hour,
          ),
          notificationDetails: NotificationDetails(
            android: alert.personal ? _personal : _smart,
            iOS: const DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          payload: alert.payload,
        );
      }
    } catch (_) {
      // Restricted alarm hosts must not block startup or subsequent syncs.
    }
  }
}
