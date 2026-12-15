import 'screens/reminder_screen.dart';
import 'services/reminders.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/earthquake_event.dart';
import 'models/user_profile.dart';
import 'models/weather_data.dart';
import 'screens/horoscope_screen.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/ad_service.dart';
import 'services/analytics_service.dart';
import 'services/dream_service.dart';
import 'services/earthquake_service.dart';
import 'services/holiday_service.dart';
import 'services/home_widget_sync_service.dart';
import 'services/horoscope_service.dart';
import 'services/notification_service.dart';
import 'services/preferences_service.dart';
import 'services/reading_exports.dart';
import 'services/weather_service.dart';
import 'widgets/brand_emblem.dart';
import 'theme/app_theme.dart';

/// Stop at both edges without stretching, glowing or bouncing. Keep Material's
/// normal drag devices, scrollbars and page snapping on every route.
class ShweYatScrollBehavior extends MaterialScrollBehavior {
  const ShweYatScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const ClampingScrollPhysics();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

class ShweYatApp extends StatefulWidget {
  const ShweYatApp({
    super.key,
    this.initialProfile,
    this.clearReadingExports = ReadingExports.clear,
    this.holidayService,
    this.horoscopeService,
    this.dreamService,
    this.weatherService,
    this.earthquakeService,
    this.homeWidgetSyncService,
    this.notificationService,
    this.adService,
    this.analyticsService,
    this.enableNetworkOnBoot = true,
  });

  final UserProfile? initialProfile;
  final Future<void> Function() clearReadingExports;
  final HolidayService? holidayService;
  final HoroscopeService? horoscopeService;
  final DreamService? dreamService;
  final WeatherService? weatherService;
  final EarthquakeService? earthquakeService;
  final HomeWidgetSyncService? homeWidgetSyncService;
  final NotificationService? notificationService;
  final AdService? adService;
  final AnalyticsService? analyticsService;
  final bool enableNetworkOnBoot;

  @override
  State<ShweYatApp> createState() => _ShweYatAppState();
}

class _ShweYatAppState extends State<ShweYatApp> with WidgetsBindingObserver {
  final _reminders = ReminderStore();
  void _schedule() {
    final profile = _profile;
    if (profile == null || !profile.onboardingCompleted) return;
    _notifications.reminders = _reminders.items;
    _notifications.forecast = _weather;
    _notifications.syncSchedules(profile);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted && _ready) {
      setState(() {});
      _schedule();
      if (_analytics is LocalAnalyticsService) {
        _analytics.visit(DateTime.now());
      }
      _analytics.logEvent('session');
    }
  }

  final PreferencesService _prefs = PreferencesService();
  late final AnalyticsService _analytics;
  late final HolidayService _holidayService;
  late final HoroscopeService _horoscopeService;
  late final DreamService _dreamService;
  late final WeatherService _weatherService;
  late final EarthquakeService _earthquakeService;
  late final HomeWidgetSyncService _widgetSync;
  late final NotificationService _notifications;
  late final AdService _adService;

  UserProfile? _profile;
  WeatherReport? _weather;
  EarthquakeFeedSnapshot? _earthquakeSnapshot;
  bool _earthquakeOfflineFallback = false;
  bool _weatherLoading = false;
  bool _weatherOfflineFallback = false;
  bool _ready = false;

  int? _externalTabIndex;
  int _externalTabToken = 0;
  HoroscopeSubTab? _externalHoroscopeSubTab;
  int _externalHoroscopeSubTabToken = 0;

  @override
  void initState() {
    super.initState();
    _analytics = widget.analyticsService ?? LocalAnalyticsService();
    _holidayService = widget.holidayService ?? HolidayService();
    _horoscopeService = widget.horoscopeService ?? HoroscopeService();
    _dreamService = widget.dreamService ?? DreamService(analytics: _analytics);
    _weatherService = widget.weatherService ?? WeatherService();
    _earthquakeService = widget.earthquakeService ?? EarthquakeService();
    _widgetSync = widget.homeWidgetSyncService ?? const HomeWidgetSyncService();
    _notifications = widget.notificationService ?? NotificationService();
    _adService = widget.adService ?? AdService();
    WidgetsBinding.instance.addObserver(this);
    _reminders.addListener(_schedule);
    _analytics.logEvent('app_open');
    if (_analytics is LocalAnalyticsService) _analytics.visit(DateTime.now());
    _analytics.logEvent('session');
    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reminders.dispose();
    if (widget.adService == null) {
      _adService.dispose();
    }
    super.dispose();
  }

  void _routeNotificationPayload(String payload) {
    int? targetTab;
    HoroscopeSubTab? targetSubTab;
    if (payload == 'home') {
      targetTab = 0;
    } else if (payload == NotificationService.payloadHoroscope) {
      targetTab = 2;
      targetSubTab = HoroscopeSubTab.today;
    } else if (payload == NotificationService.payloadWeeklyHoroscope) {
      targetTab = 2;
      targetSubTab = HoroscopeSubTab.weekly;
    } else if (payload == NotificationService.payloadCalendar) {
      targetTab = 1;
    }
    if (targetTab != null && mounted) {
      setState(() {
        _externalTabIndex = targetTab;
        _externalTabToken++;
        if (targetSubTab != null) {
          _externalHoroscopeSubTab = targetSubTab;
          _externalHoroscopeSubTabToken++;
        }
      });
    }
  }

  Future<void> _bootstrap() async {
    UserProfile profile;
    try {
      profile = widget.initialProfile ?? await _prefs.loadProfile();
    } catch (_) {
      profile = UserProfile(
        onboardingCompleted: false,
        sign: MyanmarSign.mon,
        city: CityPreset.presets.first,
        showLocalHolidays: true,
      );
    }

    // Wrap each asset loader individually so one bad JSON never freezes startup.
    await Future.wait<void>([
      _reminders.load().catchError((_) {}),
      _holidayService.load().catchError((_) {}),
      _horoscopeService.history.load().catchError((_) {}),
      _horoscopeService.load().catchError((_) {}),
      _dreamService.load().catchError((_) {}),
    ]);

    final cachedWeather = await _weatherService.loadCachedWeather(profile.city);
    final cachedQuakes = await _earthquakeService.loadCached();

    final launchPayload = await _notifications.initialize(
      onTapPayload: _routeNotificationPayload,
    );

    if (!mounted) return;
    setState(() {
      _profile = profile;
      _weather = cachedWeather;
      _earthquakeSnapshot = cachedQuakes;
      _ready = true;
    });

    if (launchPayload != null) {
      _routeNotificationPayload(launchPayload);
    }

    // Sync Android 4x2 Home Screen Widget & local timezone notifications.
    await _widgetSync.sync(city: profile.city, weather: cachedWeather);
    if (profile.onboardingCompleted) {
      _schedule();
    }

    if (widget.enableNetworkOnBoot) {
      // Initialize UMP consent + MobileAds in background without blocking UI.
      _adService.initialize();
      _refreshEarthquakesInBackground();
      if (profile.onboardingCompleted) {
        await _refreshWeatherFor(profile.city);
      }
    }
  }

  Future<void> _refreshEarthquakesInBackground() async {
    final res = await _earthquakeService.fetchRecentQuakes();
    if (!mounted) return;
    setState(() {
      _earthquakeSnapshot = res.snapshot;
      _earthquakeOfflineFallback = res.isOfflineFallback;
    });
  }

  Future<void> _refreshWeatherFor(
    CityPreset city, {
    bool forceRefresh = false,
  }) async {
    if (!mounted) return;
    setState(() => _weatherLoading = true);

    final result = await _weatherService.fetchWeather(
      city,
      forceRefresh: forceRefresh,
    );
    if (!mounted) return;

    if (_profile?.city.id != city.id) return;

    setState(() {
      _weather = result.report;
      _weatherLoading = false;
      _weatherOfflineFallback = result.isOfflineFallback;
    });

    _schedule();
    await _widgetSync.sync(city: city, weather: result.report);
  }

  Future<void> _handleProfileUpdate(UserProfile updated) async {
    final previous = _profile;
    final previousCityId = previous?.city.id;
    final wasOnboarded = previous?.onboardingCompleted ?? false;
    setState(() => _profile = updated);
    await _prefs.saveProfile(updated);

    final cityChanged = previousCityId != updated.city.id;
    final justFinishedOnboarding = !wasOnboarded && updated.onboardingCompleted;

    if (cityChanged) {
      await _analytics.logCityChanged(
        cityId: updated.city.id,
        countryCode: updated.city.countryCode,
      );
    }

    if (justFinishedOnboarding) {
      await _notifications.requestPermissions();
    }

    final notificationPrefsChanged =
        justFinishedOnboarding ||
        cityChanged ||
        previous?.birthdayGreeting != updated.birthdayGreeting ||
        previous?.birthDate != updated.birthDate ||
        previous?.personalReminders != updated.personalReminders ||
        previous?.rainAlert != updated.rainAlert ||
        previous?.dailyHoroscopeReminder != updated.dailyHoroscopeReminder ||
        previous?.morningReminderHour != updated.morningReminderHour ||
        previous?.morningReminderMinute != updated.morningReminderMinute ||
        previous?.sabbathEveReminder != updated.sabbathEveReminder ||
        previous?.weeklyHoroscopeReminder != updated.weeklyHoroscopeReminder;

    if (notificationPrefsChanged && updated.onboardingCompleted) {
      _schedule();
    }

    if (cityChanged || justFinishedOnboarding) {
      final cached = await _weatherService.loadCachedWeather(updated.city);
      if (mounted) {
        setState(() {
          _weather = cached;
          _weatherOfflineFallback = false;
        });
      }
      await _widgetSync.sync(city: updated.city, weather: cached);
      if (widget.enableNetworkOnBoot) {
        await _refreshWeatherFor(updated.city);
      }
    }
  }

  Future<void> _handleClearLocalData() async {
    final prefs = await SharedPreferences.getInstance();
    await widget.clearReadingExports();
    if (!await prefs.clear()) {
      throw StateError('Unable to clear local preferences');
    }
    _reminders.removeListener(_schedule);
    _reminders.reset();
    _reminders.addListener(_schedule);
    _notifications.reminders = const [];
    _notifications.forecast = null;
    _horoscopeService.history.resetInMemory();
    _adService.resetLocalState();
    _dreamService.resetInMemoryState();
    await _widgetSync.reset();
    final resetProfile = UserProfile(
      onboardingCompleted: false,
      sign: MyanmarSign.mon,
      city: CityPreset.presets.first,
      showLocalHolidays: true,
    );
    // Cancel old alarms without saving the temporary disabled preferences.
    await _notifications.syncSchedules(
      resetProfile.copyWith(
        dailyHoroscopeReminder: false,
        sabbathEveReminder: false,
        weeklyHoroscopeReminder: false,
      ),
    );
    if (!mounted) return;
    setState(() {
      _profile = resetProfile;
      _externalTabIndex = null;
      _externalHoroscopeSubTab = null;
      _weather = null;
      _weatherOfflineFallback = false;
      _earthquakeSnapshot = null;
      _earthquakeOfflineFallback = false;
    });
  }

  ThemeMode _resolveThemeMode(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;

    return MaterialApp(
      builder: (context, child) =>
          ReminderScope(store: _reminders, child: child!),
      title: 'Shwe Yat',
      scrollBehavior: const ShweYatScrollBehavior(),
      debugShowCheckedModeBanner: false,
      theme: ShweYatTheme.light(),
      darkTheme: ShweYatTheme.dark(),
      themeMode: _resolveThemeMode(profile?.themeMode ?? AppThemeMode.light),
      home: !_ready || profile == null
          ? Scaffold(
              backgroundColor:
                  MediaQuery.platformBrightnessOf(context) == Brightness.dark
                  ? const Color(0xFF0B1111)
                  : const Color(0xFF0B3F3F),
              body: const Center(child: BrandEmblem(172)),
            )
          : profile.onboardingCompleted
          ? MainShell(
              profile: profile,
              holidayService: _holidayService,
              horoscopeService: _horoscopeService,
              dreamService: _dreamService,
              adService: _adService,
              analytics: _analytics,
              earthquakeService: _earthquakeService,
              earthquakeSnapshot: _earthquakeSnapshot,
              earthquakeOfflineFallback: _earthquakeOfflineFallback,
              onEarthquakeUpdated: (res) {
                if (!mounted) return;
                setState(() {
                  _earthquakeSnapshot = res.snapshot;
                  _earthquakeOfflineFallback = res.isOfflineFallback;
                });
              },
              weather: _weather,
              weatherLoading: _weatherLoading,
              weatherOfflineFallback: _weatherOfflineFallback,
              onRefreshWeather: () =>
                  _refreshWeatherFor(profile.city, forceRefresh: true),
              onUpdateProfile: _handleProfileUpdate,
              onRequestNotificationPermission:
                  _notifications.requestPermissions,
              onClearLocalData: _handleClearLocalData,
              externalTabIndex: _externalTabIndex,
              externalTabToken: _externalTabToken,
              externalHoroscopeSubTab: _externalHoroscopeSubTab,
              externalHoroscopeSubTabToken: _externalHoroscopeSubTabToken,
            )
          : OnboardingScreen(
              initialProfile: profile,
              onComplete: _handleProfileUpdate,
            ),
    );
  }
}
