import 'package:material_ui/material_ui.dart';
import 'models/user_profile.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/holiday_service.dart';
import 'services/preferences_service.dart';
import 'services/starter_data_service.dart';
import 'theme/app_theme.dart';

class ShweYatApp extends StatefulWidget {
  const ShweYatApp({
    super.key,
    this.initialProfile,
    this.holidayService,
    this.starterDataService,
  });

  final UserProfile? initialProfile;
  final HolidayService? holidayService;
  final StarterDataService? starterDataService;

  @override
  State<ShweYatApp> createState() => _ShweYatAppState();
}

class _ShweYatAppState extends State<ShweYatApp> {
  final PreferencesService _prefs = PreferencesService();
  late final HolidayService _holidayService;
  late final StarterDataService _starterData;

  UserProfile? _profile;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _holidayService = widget.holidayService ?? HolidayService();
    _starterData = widget.starterDataService ?? StarterDataService();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final profile = widget.initialProfile ?? await _prefs.loadProfile();
    await Future.wait<void>([
      _holidayService.load(),
      _starterData.load(),
    ]);
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _ready = true;
    });
  }

  Future<void> _handleProfileUpdate(UserProfile updated) async {
    setState(() => _profile = updated);
    await _prefs.saveProfile(updated);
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
                  starterData: _starterData,
                  onUpdateProfile: _handleProfileUpdate,
                )
              : OnboardingScreen(
                  initialProfile: profile,
                  onComplete: _handleProfileUpdate,
                ),
    );
  }
}
