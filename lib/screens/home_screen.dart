import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../core/myanmar_calendar/myanmar_calendar_engine.dart';
import '../core/myanmar_calendar/myanmar_date.dart';
import '../models/earthquake_event.dart';
import '../models/user_profile.dart';
import '../models/weather_data.dart';
import '../services/analytics_service.dart';
import '../services/horoscope_service.dart';
import '../theme/app_theme.dart';
import '../widgets/share_card_modal.dart';
import '../widgets/weather_forecast_sheet.dart';

/// Home Screen (Single-Screen Morning Digest):
/// - Greeting + Sign pill + Theme toggle + Profile edit
/// - Hero Card: Myanmar Date, Sabbath/Auspicious badges, live MMT clock badge when outside UTC+6:30
/// - Compact Weather Strip (live/cached Open-Meteo data, tap -> 7-Day Forecast sheet, city tap -> Worldwide City Picker)
/// - Daily Horoscope Summary Card
/// - Quick Dream Search Bar
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.profile,
    required this.horoscopeService,
    required this.analytics,
    required this.weather,
    required this.weatherLoading,
    required this.weatherOfflineFallback,
    required this.earthquakeSnapshot,
    required this.onRefreshWeather,
    required this.onOpenCityPicker,
    required this.onOpenEarthquakeFeed,
    required this.onToggleTheme,
    required this.onOpenSettings,
    required this.onNavigateTab,
    required this.onOpenDreamSearch,
  });

  final UserProfile profile;
  final HoroscopeService horoscopeService;
  final AnalyticsService analytics;
  final WeatherReport? weather;
  final bool weatherLoading;
  final bool weatherOfflineFallback;
  final EarthquakeFeedSnapshot? earthquakeSnapshot;
  final Future<void> Function() onRefreshWeather;
  final Future<void> Function() onOpenCityPicker;
  final VoidCallback onOpenEarthquakeFeed;
  final VoidCallback onToggleTheme;
  final VoidCallback onOpenSettings;
  final ValueChanged<int> onNavigateTab;
  final VoidCallback onOpenDreamSearch;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late DateTime _now;
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  String _greetingMm(int hour) {
    if (hour < 12) return 'မင်္ဂလာနံနက်ခင်းပါ';
    if (hour < 17) return 'မင်္ဂလာနေ့လယ်ခင်းပါ';
    return 'မင်္ဂလာညနေခင်းပါ';
  }

  bool get _shouldShowMmtClock {
    const mmtOffset = Duration(hours: 6, minutes: 30);
    return _now.timeZoneOffset != mmtOffset || !widget.profile.city.isMyanmar;
  }

  String _formattedMmtTime() {
    final mmt = _now.toUtc().add(const Duration(hours: 6, minutes: 30));
    final hour24 = mmt.hour;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = mmt.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    return '${hour12.toString().padLeft(2, '0')}:$minute $period';
  }

  void _openForecastSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return WeatherForecastSheet(
          city: widget.profile.city,
          report: widget.weather,
          isLoading: widget.weatherLoading,
          isOfflineFallback: widget.weatherOfflineFallback,
          onRefresh: () {
            Navigator.of(sheetCtx).pop();
            widget.onRefreshWeather();
          },
          onChangeCity: () {
            Navigator.of(sheetCtx).pop();
            widget.onOpenCityPicker();
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final todayMm = MyanmarCalendarEngine.fromGregorian(_now);
    final nextSabbath = MyanmarCalendarEngine.nextSabbath(_now);
    final horoscope =
        widget.horoscopeService.getDailyHoroscope(widget.profile.sign, _now);

    final gregorianLabel =
        '${_now.year} ${MyanmarCalendarEngine.gregorianMonthNameMm(_now.month)} ${MyanmarDate.toMyanmarDigits(_now.day)} ရက်';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Greeting Row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _greetingMm(_now.hour),
                      style: theme.textTheme.labelMedium,
                    ),
                    Text(
                      'ရွှေရက်',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => widget.onNavigateTab(2),
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDark
                        ? ShweYatColors.cardDark
                        : ShweYatColors.goldSoft,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: isDark
                          ? ShweYatColors.borderDark
                          : ShweYatColors.goldMuted.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        size: 14,
                        color: ShweYatColors.goldMuted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        widget.profile.sign.nameMm,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? ShweYatColors.goldMuted
                              : ShweYatColors.textPrimaryLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: widget.onToggleTheme,
                tooltip: isDark ? 'Light Mode' : 'Dark Mode',
                icon: Icon(
                  isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  size: 20,
                ),
              ),
              IconButton(
                onPressed: widget.onOpenSettings,
                tooltip: 'ဆက်တင်များ',
                icon: const Icon(Icons.settings_outlined, size: 21),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Top Hero Card: Myanmar Date + Sabbath/Auspicious + MMT Clock Badge
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [ShweYatColors.tealDeep, ShweYatColors.tealDark],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: ShweYatColors.tealDark.withValues(alpha: 0.22),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${todayMm.yearMm} ခုနှစ် • ${todayMm.weekdayNameMm}',
                            style: TextStyle(
                              fontSize: 12,
                              color:
                                  ShweYatColors.goldSoft.withValues(alpha: 0.9),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            todayMm.fullLunarLabelMm,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            gregorianLabel,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: todayMm.isPyathada
                                ? ShweYatColors.rose
                                : ShweYatColors.goldMuted,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            todayMm.auspiciousLabelMm,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: todayMm.isPyathada
                                  ? Colors.white
                                  : const Color(0xFF1C1917),
                            ),
                          ),
                        ),
                        if (todayMm.isSabbath) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              'ဥပုသ်နေ့',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: ShweYatColors.goldSoft,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.only(top: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                  ),
                  child: _shouldShowMmtClock
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.schedule_rounded,
                                    size: 15,
                                    color: ShweYatColors.goldSoft
                                        .withValues(alpha: 0.9),
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'မြန်မာစံတော်ချိန် (MMT)',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: ShweYatColors.goldSoft
                                            .withValues(alpha: 0.92),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _formattedMmtTime(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                'နောက်လာမည့် ဥပုသ်နေ့',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: ShweYatColors.goldSoft
                                      .withValues(alpha: 0.9),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${MyanmarCalendarEngine.gregorianMonthNameMm(nextSabbath.gregorianDate.month)} ${MyanmarDate.toMyanmarDigits(nextSabbath.gregorianDate.day)} (${nextSabbath.shortLunarLabelMm})',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Compact Weather Strip (Live + Offline-First Cache)
          _WeatherStripCard(
            city: widget.profile.city,
            weather: widget.weather,
            isLoading: widget.weatherLoading,
            isOfflineFallback: widget.weatherOfflineFallback,
            onTapCard: _openForecastSheet,
            onTapCity: widget.onOpenCityPicker,
            onTapRetry: widget.onRefreshWeather,
          ),

          const SizedBox(height: 12),

          // Myanmar Region Earthquake Alert Banner / Calm Strip
          _EarthquakeEntryCard(
            snapshot: widget.earthquakeSnapshot,
            onTap: widget.onOpenEarthquakeFeed,
          ),

          const SizedBox(height: 14),

          // Daily Horoscope Summary Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'ယနေ့ ဟောစာတမ်း',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? ShweYatColors.goldMuted
                              : ShweYatColors.tealDeep,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '• ${widget.profile.sign.fullNameMm}',
                          style: theme.textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List<Widget>.generate(5, (i) {
                          final filled = i < horoscope.starRating;
                          return Icon(
                            Icons.star_rounded,
                            size: 14,
                            color: filled
                                ? ShweYatColors.goldMuted
                                : ShweYatColors.goldMuted
                                    .withValues(alpha: 0.25),
                          );
                        }),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    horoscope.summary,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF223030)
                          : ShweYatColors.cream,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: horoscope.luckyColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? Colors.white24
                                  : Colors.black.withValues(alpha: 0.15),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'ကံကောင်းအရောင်: ${horoscope.luckyColorNameMm}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: () => widget.onNavigateTab(2),
                          child: const Text(
                            'အပြည့်အစုံ ဖတ်မည်',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => ShareCardModal.show(
                            context,
                            horoscope: horoscope,
                            analytics: widget.analytics,
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: isDark
                                ? const Color(0xFF263333)
                                : ShweYatColors.goldSoft,
                            foregroundColor: isDark
                                ? ShweYatColors.goldMuted
                                : ShweYatColors.textPrimaryLight,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 13,
                            ),
                          ),
                          icon: const Icon(Icons.share_rounded, size: 16),
                          label: const Text(
                            'Share',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Quick Dream Search Bar
          Card(
            child: InkWell(
              onTap: widget.onOpenDreamSearch,
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: theme.textTheme.bodySmall?.color,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'မနေ့ညက ဘာအိမ်မက် မက်လဲ? ရှာကြည့်ပါ...',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeatherStripCard extends StatelessWidget {
  const _WeatherStripCard({
    required this.city,
    required this.weather,
    required this.isLoading,
    required this.isOfflineFallback,
    required this.onTapCard,
    required this.onTapCity,
    required this.onTapRetry,
  });

  final CityPreset city;
  final WeatherReport? weather;
  final bool isLoading;
  final bool isOfflineFallback;
  final VoidCallback onTapCard;
  final Future<void> Function() onTapCity;
  final Future<void> Function() onTapRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor =
        isDark ? ShweYatColors.goldMuted : ShweYatColors.tealDeep;
    final info = weather?.currentInfo;

    return Card(
      child: InkWell(
        onTap: onTapCard,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: ShweYatColors.tealDeep
                      .withValues(alpha: isDark ? 0.35 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: isLoading && weather == null
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: ShweYatColors.tealDeep,
                        ),
                      )
                    : Icon(
                        info?.icon ?? Icons.wb_cloudy_outlined,
                        color: accentColor,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: InkWell(
                            onTap: onTapCity,
                            borderRadius: BorderRadius.circular(8),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    city.nameMm,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF263333)
                                        : const Color(0xFFF5F5F4),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    city.countryCode,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: theme.textTheme.bodySmall?.color,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    if (weather != null) ...[
                      Text(
                        '${info!.labelMm} • မိုးရွာနိုင်ခြေ ${weather!.precipitationProbability}%',
                        style: theme.textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (isOfflineFallback)
                        Text(
                          'Offline Cache • ${weather!.lastUpdatedLabelMm}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10,
                            color: ShweYatColors.goldMuted,
                          ),
                        ),
                    ] else if (isLoading)
                      Text(
                        'မိုးလေဝသ ရယူနေပါသည်...',
                        style: theme.textTheme.bodySmall,
                      )
                    else
                      Text(
                        'Offline ဖြစ်နေပါသည် • ပြန်စစ်ရန် နှိပ်ပါ',
                        style: theme.textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (weather != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${weather!.roundedTemp}°C',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                    Text(
                      '၇ ရက်စာ ›',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: accentColor,
                      ),
                    ),
                  ],
                )
              else if (!isLoading)
                IconButton(
                  onPressed: onTapRetry,
                  tooltip: 'ပြန်လည်စစ်ဆေးမည်',
                  icon: Icon(Icons.refresh_rounded, color: accentColor),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EarthquakeEntryCard extends StatelessWidget {
  const _EarthquakeEntryCard({
    required this.snapshot,
    required this.onTap,
  });

  final EarthquakeFeedSnapshot? snapshot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final alert = snapshot?.latestSignificantAlert();
    final latest = snapshot?.latest;

    if (alert != null) {
      final isSevere = alert.magnitude >= 5.0;
      final accent =
          isSevere ? const Color(0xFFDC2626) : const Color(0xFFD97706);
      final bg = isDark
          ? accent.withValues(alpha: 0.16)
          : accent.withValues(alpha: 0.10);
      final nearest = alert.nearestMyanmarCity;

      return Material(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: accent.withValues(alpha: 0.65)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    alert.magnitude.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ငလျင်သတိပေးချက် • ${nearest.cityNameMm}အနီး',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : accent,
                        ),
                      ),
                      Text(
                        'M ${alert.magnitude.toStringAsFixed(1)} • ${alert.relativeTimeMm()}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: accent),
              ],
            ),
          ),
        ),
      );
    }

    // Calm compact strip when no M >= 4.5 quake occurred in the last 48 hours
    final accentColor =
        isDark ? ShweYatColors.goldMuted : ShweYatColors.tealDeep;
    final subtitle = latest != null
        ? 'နောက်ဆုံး: M ${latest.magnitude.toStringAsFixed(1)} • ${latest.nearestMyanmarCity.cityNameMm}အနီး (${latest.relativeTimeMm()})'
        : 'USGS မြန်မာပြည်အနီး ငလျင်မှတ်တမ်း ကြည့်ရန်';

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Icon(Icons.waves_rounded, size: 19, color: accentColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ငလျင်သတင်း • မြန်မာပြည်အနီး',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: theme.textTheme.bodySmall?.color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
