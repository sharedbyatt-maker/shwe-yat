import 'package:material_ui/material_ui.dart';

import '../models/earthquake_event.dart';
import '../models/user_profile.dart';
import '../models/weather_data.dart';
import '../services/ad_service.dart';
import '../services/analytics_service.dart';
import '../services/dream_service.dart';
import '../services/earthquake_service.dart';
import '../services/holiday_service.dart';
import '../services/horoscope_service.dart';
import '../theme/app_theme.dart';
import '../widgets/adaptive_banner_ad.dart';
import '../widgets/brand_emblem.dart';
import '../widgets/city_picker_sheet.dart';
import 'calendar_screen.dart';
import 'dreams_screen.dart';
import 'earthquake_feed_screen.dart';
import 'home_screen.dart';
import 'horoscope_screen.dart';
import 'settings_screen.dart';

/// Main 4-tab shell: ယနေ့ | ပြက္ခဒိန် | ဟောစာတမ်း | အိမ်မက်
/// Hosts the anchored Adaptive Banner above the Bottom Navigation Bar and
/// triggers frequency-capped Interstitial ads only on intentional tab switches.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.profile,
    required this.holidayService,
    required this.horoscopeService,
    required this.dreamService,
    required this.adService,
    required this.analytics,
    required this.earthquakeService,
    required this.earthquakeSnapshot,
    required this.earthquakeOfflineFallback,
    required this.onEarthquakeUpdated,
    required this.weather,
    required this.weatherLoading,
    required this.weatherOfflineFallback,
    required this.onRefreshWeather,
    required this.onUpdateProfile,
    required this.onRequestNotificationPermission,
    required this.onClearLocalData,
    this.externalTabIndex,
    this.externalTabToken = 0,
    this.externalHoroscopeSubTab,
    this.externalHoroscopeSubTabToken = 0,
  });

  final UserProfile profile;
  final HolidayService holidayService;
  final HoroscopeService horoscopeService;
  final DreamService dreamService;
  final AdService adService;
  final AnalyticsService analytics;
  final EarthquakeService earthquakeService;
  final EarthquakeFeedSnapshot? earthquakeSnapshot;
  final bool earthquakeOfflineFallback;
  final ValueChanged<EarthquakeFetchResult> onEarthquakeUpdated;
  final WeatherReport? weather;
  final bool weatherLoading;
  final bool weatherOfflineFallback;
  final Future<void> Function() onRefreshWeather;
  final ValueChanged<UserProfile> onUpdateProfile;
  final Future<void> Function() onRequestNotificationPermission;
  final Future<void> Function() onClearLocalData;

  /// Optional tab index pushed by notification tap deep-linking.
  final int? externalTabIndex;
  final int externalTabToken;
  final HoroscopeSubTab? externalHoroscopeSubTab;
  final int externalHoroscopeSubTabToken;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  bool _background = false;
  bool _resuming = false;

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    final ads = widget.adService;
    if (state == AppLifecycleState.paused) {
      _background =
          ads.canResume &&
          !_resuming &&
          ModalRoute.of(context)?.isCurrent == true;
    }
    if (state != AppLifecycleState.resumed || !_background) return;
    _background = false;
    if (!ads.readyForResume || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    setState(() => _resuming = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (mounted &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true) {
        await ads.onResume();
      }
    } finally {
      if (mounted) setState(() => _resuming = false);
    }
  }

  int _tabIndex = 0;
  int _dreamFocusToken = 0;
  int _snapshotToken = 0;
  HoroscopeSubTab? _snapshot;
  void _openDaily(int index) {
    _snapshot = HoroscopeSubTab.today;
    _snapshotToken++;
    _selectTab(index);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.externalTabIndex != null) {
      _tabIndex = widget.externalTabIndex!;
    }
  }

  @override
  void didUpdateWidget(covariant MainShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.externalTabToken != oldWidget.externalTabToken &&
        widget.externalTabIndex != null) {
      _snapshot = null;
      setState(() => _tabIndex = widget.externalTabIndex!);
    }
  }

  void _selectTab(int idx) {
    if (idx == _tabIndex) return;
    widget.analytics.logEvent(
      const ['home', 'calendar', 'baydin', 'dreams'][idx],
    );
    setState(() => _tabIndex = idx);
    if (idx == 2) {
      widget.analytics.logHoroscopeViewed(widget.profile.sign.id);
    }
    widget.adService.completedAction();
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => SettingsScreen(
          profile: widget.profile,
          holidayService: widget.holidayService,
          onUpdateProfile: widget.onUpdateProfile,
          onRequestNotificationPermission:
              widget.onRequestNotificationPermission,
          onClearLocalData: widget.onClearLocalData,
          isPrivacyOptionsRequired: widget.adService.isPrivacyOptionsRequired,
          onShowPrivacyOptions: widget.adService.showPrivacyOptionsForm,
        ),
      ),
    );
  }

  Future<void> _openCityPicker() async {
    final picked = await CityPickerSheet.show(
      context,
      selectedCity: widget.profile.city,
    );
    if (picked != null) {
      widget.onUpdateProfile(widget.profile.copyWith(city: picked));
    }
  }

  void _openEarthquakeFeed() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => EarthquakeFeedScreen(
          earthquakeService: widget.earthquakeService,
          initialSnapshot: widget.earthquakeSnapshot,
          initialOfflineFallback: widget.earthquakeOfflineFallback,
          onSnapshotUpdated: widget.onEarthquakeUpdated,
        ),
      ),
    );
  }

  void _openDreamSearch() {
    _selectTab(3);
    setState(() => _dreamFocusToken++);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark
        ? ShweYatColors.goldMuted
        : ShweYatColors.tealDeep;

    final screens = <Widget>[
      HomeScreen(
        profile: widget.profile,
        horoscopeService: widget.horoscopeService,
        analytics: widget.analytics,
        weather: widget.weather,
        weatherLoading: widget.weatherLoading,
        weatherOfflineFallback: widget.weatherOfflineFallback,
        earthquakeSnapshot: widget.earthquakeSnapshot,
        onRefreshWeather: widget.onRefreshWeather,
        onOpenCityPicker: _openCityPicker,
        onOpenEarthquakeFeed: _openEarthquakeFeed,
        onToggleTheme: () => widget.onUpdateProfile(
          widget.profile.copyWith(
            themeMode: isDark ? AppThemeMode.light : AppThemeMode.dark,
          ),
        ),
        onOpenSettings: _openSettings,
        onNavigateTab: _openDaily,
        onOpenDreamSearch: _openDreamSearch,
      ),
      CalendarScreen(
        profile: widget.profile,
        holidayService: widget.holidayService,
        onToggleLocalHolidays: (enabled) => widget.onUpdateProfile(
          widget.profile.copyWith(showLocalHolidays: enabled),
        ),
      ),
      HoroscopeScreen(
        onUpdateProfile: widget.onUpdateProfile,
        active: _tabIndex == 2,
        profile: widget.profile,
        horoscopeService: widget.horoscopeService,
        adService: widget.adService,
        analytics: widget.analytics,
        externalSubTab: _snapshot ?? widget.externalHoroscopeSubTab,
        externalSubTabToken:
            _snapshotToken + widget.externalHoroscopeSubTabToken,
      ),
      DreamsScreen(
        ads: widget.adService,
        dreamService: widget.dreamService,
        focusRequestToken: _dreamFocusToken,
      ),
    ];

    return Stack(
      children: [
        Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                if (MediaQuery.sizeOf(context).height >= 540)
                  Offstage(
                    offstage: MediaQuery.viewInsetsOf(context).bottom > 0,
                    child: ListenableBuilder(
                      listenable: widget.adService,
                      builder: (context, _) => AdaptiveBannerAdWidget(
                        key: ValueKey(widget.adService.consentGeneration),
                        enabled:
                            !_resuming &&
                            widget.adService.isInitialized &&
                            widget.adService.canRequestAds,
                      ),
                    ),
                  ),
                Expanded(
                  key: const ValueKey('main-tabs'),
                  child: IndexedStack(index: _tabIndex, children: screens),
                ),
              ],
            ),
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? ShweYatColors.cardDark
                      : ShweYatColors.cardLight,
                  border: Border(
                    top: BorderSide(
                      color: isDark
                          ? ShweYatColors.borderDark
                          : ShweYatColors.borderLight,
                    ),
                  ),
                ),
                child: NavigationBar(
                  selectedIndex: _tabIndex,
                  onDestinationSelected: _selectTab,
                  backgroundColor: isDark
                      ? ShweYatColors.cardDark
                      : ShweYatColors.cardLight,
                  indicatorColor: ShweYatColors.tealDeep.withValues(
                    alpha: isDark ? 0.32 : 0.12,
                  ),
                  height: 68,
                  destinations: [
                    NavigationDestination(
                      icon: const Icon(Icons.wb_sunny_outlined),
                      selectedIcon: Icon(
                        Icons.wb_sunny_rounded,
                        color: activeColor,
                      ),
                      label: 'ယနေ့',
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.calendar_month_outlined),
                      selectedIcon: Icon(
                        Icons.calendar_month_rounded,
                        color: activeColor,
                      ),
                      label: 'ပြက္ခဒိန်',
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.auto_awesome_outlined),
                      selectedIcon: Icon(
                        Icons.auto_awesome,
                        color: activeColor,
                      ),
                      label: 'ဟောစာတမ်း',
                    ),
                    NavigationDestination(
                      icon: const Icon(Icons.nights_stay_outlined),
                      selectedIcon: Icon(
                        Icons.nights_stay_rounded,
                        color: activeColor,
                      ),
                      label: 'အိမ်မက်',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_resuming)
          const Positioned.fill(
            child: ColoredBox(
              color: ShweYatColors.tealDeep,
              child: Center(child: BrandEmblem(142)),
            ),
          ),
      ],
    );
  }
}
