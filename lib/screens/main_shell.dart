import 'package:material_ui/material_ui.dart';
import '../models/user_profile.dart';
import '../models/weather_data.dart';
import '../services/holiday_service.dart';
import '../services/horoscope_service.dart';
import '../services/starter_data_service.dart';
import '../theme/app_theme.dart';
import '../widgets/city_picker_sheet.dart';
import 'calendar_screen.dart';
import 'dreams_screen.dart';
import 'home_screen.dart';
import 'horoscope_screen.dart';
import 'onboarding_screen.dart';

/// Main 4-tab shell: ယနေ့ | ပြက္ခဒိန် | ဟောစာတမ်း | အိမ်မက်
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.profile,
    required this.holidayService,
    required this.horoscopeService,
    required this.starterData,
    required this.weather,
    required this.weatherLoading,
    required this.weatherOfflineFallback,
    required this.onRefreshWeather,
    required this.onUpdateProfile,
  });

  final UserProfile profile;
  final HolidayService holidayService;
  final HoroscopeService horoscopeService;
  final StarterDataService starterData;
  final WeatherReport? weather;
  final bool weatherLoading;
  final bool weatherOfflineFallback;
  final Future<void> Function() onRefreshWeather;
  final ValueChanged<UserProfile> onUpdateProfile;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;

  void _openProfileEditor() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => OnboardingScreen(
          initialProfile: widget.profile,
          isEditing: true,
          onComplete: (updated) {
            widget.onUpdateProfile(updated);
            Navigator.of(context).pop();
          },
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor =
        isDark ? ShweYatColors.goldMuted : ShweYatColors.tealDeep;

    final screens = <Widget>[
      HomeScreen(
        profile: widget.profile,
        horoscopeService: widget.horoscopeService,
        weather: widget.weather,
        weatherLoading: widget.weatherLoading,
        weatherOfflineFallback: widget.weatherOfflineFallback,
        onRefreshWeather: widget.onRefreshWeather,
        onOpenCityPicker: _openCityPicker,
        onToggleTheme: () => widget.onUpdateProfile(
          widget.profile.copyWith(isDarkMode: !widget.profile.isDarkMode),
        ),
        onOpenProfileEdit: _openProfileEditor,
        onNavigateTab: (index) => setState(() => _tabIndex = index),
      ),
      CalendarScreen(
        profile: widget.profile,
        holidayService: widget.holidayService,
        onToggleLocalHolidays: (enabled) => widget.onUpdateProfile(
          widget.profile.copyWith(showLocalHolidays: enabled),
        ),
      ),
      HoroscopeScreen(
        profile: widget.profile,
        horoscopeService: widget.horoscopeService,
      ),
      DreamsScreen(
        starterData: widget.starterData,
      ),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _tabIndex,
          children: screens,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: isDark ? ShweYatColors.cardDark : ShweYatColors.cardLight,
          border: Border(
            top: BorderSide(
              color:
                  isDark ? ShweYatColors.borderDark : ShweYatColors.borderLight,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
          backgroundColor:
              isDark ? ShweYatColors.cardDark : ShweYatColors.cardLight,
          indicatorColor: ShweYatColors.tealDeep
              .withValues(alpha: isDark ? 0.32 : 0.12),
          height: 68,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.wb_sunny_outlined),
              selectedIcon: Icon(Icons.wb_sunny_rounded, color: activeColor),
              label: 'ယနေ့',
            ),
            NavigationDestination(
              icon: const Icon(Icons.calendar_month_outlined),
              selectedIcon:
                  Icon(Icons.calendar_month_rounded, color: activeColor),
              label: 'ပြက္ခဒိန်',
            ),
            NavigationDestination(
              icon: const Icon(Icons.auto_awesome_outlined),
              selectedIcon: Icon(Icons.auto_awesome, color: activeColor),
              label: 'ဟောစာတမ်း',
            ),
            NavigationDestination(
              icon: const Icon(Icons.nights_stay_outlined),
              selectedIcon: Icon(Icons.nights_stay_rounded, color: activeColor),
              label: 'အိမ်မက်',
            ),
          ],
        ),
      ),
    );
  }
}
