import 'package:material_ui/material_ui.dart';
import 'models/user_profile.dart';
import 'models/weather_data.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/holiday_service.dart';
import 'services/home_widget_sync_service.dart';
import 'services/horoscope_service.dart';
import 'services/preferences_service.dart';
import 'services/starter_data_service.dart';
import 'services/weather_service.dart';
import 'theme/app_theme.dart';

class ShweYatApp extends StatefulWidget {
  const ShweYatApp({
    super.key,
    this.initialProfile,
    this.holidayService,
    this.horoscopeService,
    this.starterDataService,
    this.weatherService,
    this.homeWidgetSyncService,
    this.enableNetworkOnBoot = true,
  });

  final UserProfile? initialProfile;
  final HolidayService? holidayService;
  final HoroscopeService? horoscopeService;
  final StarterDataService? starterDataService;
  final WeatherService? weatherService;
  final HomeWidgetSyncService? homeWidgetSyncService;
  final bool enableNetworkOnBoot;

  @override
  State<ShweYatApp> createState() => _ShweYatAppState();
}

class _ShweYatAppState extends State<ShweYatApp> {
  final PreferencesService _prefs = PreferencesService();
  late final HolidayService _holidayService;
  late final HoroscopeService _horoscopeService;
  late final StarterDataService _starterData;
  late final WeatherService _weatherService;
  late final HomeWidgetSyncService _widgetSync;

  UserProfile? _profile;
  WeatherReport? _weather;
  bool _weatherLoading = false;
  bool _weatherOfflineFallback = false;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _holidayService = widget.holidayService ?? HolidayService();
    _horoscopeService = widget.horoscopeService ?? HoroscopeService();
    _starterData = widget.starterDataService ?? StarterDataService();
    _weatherService = widget.weatherService ?? WeatherService();
    _widgetSync = widget.homeWidgetSyncService ?? const HomeWidgetSyncService();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final profile = widget.initialProfile ?? await _prefs.loadProfile();
    await Future.wait<void>([
      _holidayService.load(),
      _horoscopeService.load(),
      _starterData.load(),
    ]);
    final cachedWeather = await _weatherService.loadCachedWeather(profile.city);

    if (!mounted) return;
    setState(() {
      _profile = profile;
      _weather = cachedWeather;
      _ready = true;
    });

    // Push immediate cached/offline date + weather to Android Home Screen Widget.
    await _widgetSync.sync(city: profile.city, weather: cachedWeather);

    if (widget.enableNetworkOnBoot && profile.onboardingCompleted) {
      await _refreshWeatherFor(profile.city);
    }
  }

  Future<void> _refreshWeatherFor(CityPreset city) async {
    if (!mounted) return;
    setState(() => _weatherLoading = true);

    final result = await _weatherService.fetchWeather(city);
    if (!mounted) return;

    // Ignore stale response if user already switched to another city.
    if (_profile?.city.id != city.id) return;

    setState(() {
      _weather = result.report;
      _weatherLoading = false;
      _weatherOfflineFallback = result.isOfflineFallback;
    });

    await _widgetSync.sync(city: city, weather: result.report);
  }

  Future<void> _handleProfileUpdate(UserProfile updated) async {
    final previousCityId = _profile?.city.id;
    final wasOnboarded = _profile?.onboardingCompleted ?? false;
    setState(() => _profile = updated);
    await _prefs.saveProfile(updated);

    final cityChanged = previousCityId != updated.city.id;
    final justFinishedOnboarding = !wasOnboarded && updated.onboardingCompleted;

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

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final isDark = profile?.isDarkMode ?? false;

    return MaterialApp(
      title: 'ရွှေရက် (Shwe Yat)',
      debugShowCheckedModeBanner: false,
      theme: ShweYatTheme.light(),
      darkTheme: ShweYatTheme.dark(),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: !_ready || profile == null
          ? const Scaffold(
              body: Center(
                child: CircularProgressIndicator(
                  color: ShweYatColors.tealDeep,
                ),
              ),
            )
          : profile.onboardingCompleted
              ? MainShell(
                  profile: profile,
                  holidayService: _holidayService,
                  horoscopeService: _horoscopeService,
                  starterData: _starterData,
                  weather: _weather,
                  weatherLoading: _weatherLoading,
                  weatherOfflineFallback: _weatherOfflineFallback,
                  onRefreshWeather: () => _refreshWeatherFor(profile.city),
                  onUpdateProfile: _handleProfileUpdate,
                )
              : OnboardingScreen(
                  initialProfile: profile,
                  onComplete: _handleProfileUpdate,
                ),
    );
  }
}
