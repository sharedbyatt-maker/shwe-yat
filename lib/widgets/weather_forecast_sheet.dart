import 'package:material_ui/material_ui.dart';
import '../models/user_profile.dart';
import '../models/weather_data.dart';
import '../theme/app_theme.dart';

/// 7-Day Weather Forecast bottom sheet matching `docs/ui_prototype.html`.
class WeatherForecastSheet extends StatelessWidget {
  const WeatherForecastSheet({
    super.key,
    required this.city,
    required this.report,
    required this.isLoading,
    required this.isOfflineFallback,
    required this.onRefresh,
    required this.onChangeCity,
  });

  final CityPreset city;
  final WeatherReport? report;
  final bool isLoading;
  final bool isOfflineFallback;
  final VoidCallback onRefresh;
  final VoidCallback onChangeCity;

  static String _dayLabelMm(DateTime date, int index) {
    if (index == 0) return 'ယနေ့';
    switch (date.weekday) {
      case DateTime.sunday:
        return 'တနင်္ဂနွေ';
      case DateTime.monday:
        return 'တနင်္လာ';
      case DateTime.tuesday:
        return 'အင်္ဂါ';
      case DateTime.wednesday:
        return 'ဗုဒ္ဓဟူး';
      case DateTime.thursday:
        return 'ကြာသပတေး';
      case DateTime.friday:
        return 'သောကြာ';
      case DateTime.saturday:
        return 'စနေ';
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sheetBg = isDark ? ShweYatColors.cardDark : ShweYatColors.cardLight;
    final rowBg = isDark ? const Color(0xFF223030) : ShweYatColors.cream;
    final borderColor =
        isDark ? ShweYatColors.borderDark : ShweYatColors.borderLight;
    final accentColor =
        isDark ? ShweYatColors.goldMuted : ShweYatColors.tealDeep;

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Header
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${city.nameMm} (${city.countryNameMm})',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '၇ ရက် မိုးလေဝသ ခန့်မှန်းချက် (Open-Meteo)',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: onChangeCity,
                  style: TextButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(Icons.public_rounded, size: 15, color: accentColor),
                  label: Text(
                    'မြို့ပြောင်း',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, size: 20),
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Status bar: Last updated + Retry
            Row(
              children: [
                Expanded(
                  child: Text(
                    report != null
                        ? (isOfflineFallback
                            ? 'Offline Cache • နောက်ဆုံးအချိန် ${report!.lastUpdatedLabelMm}'
                            : 'နောက်ဆုံးအချိန် • ${report!.lastUpdatedLabelMm}')
                        : 'အင်တာနက်ချိတ်ဆက်မှု စစ်ဆေးပါ',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
                if (isLoading)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: ShweYatColors.tealDeep,
                    ),
                  )
                else
                  TextButton.icon(
                    onPressed: onRefresh,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: Icon(Icons.refresh_rounded,
                        size: 15, color: accentColor),
                    label: Text(
                      'ပြန်စစ်မည်',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: accentColor,
                      ),
                    ),
                  ),
              ],
            ),

            const SizedBox(height: 10),

            if (report == null || report!.daily.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: rowBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 32,
                      color: theme.textTheme.bodySmall?.color,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'မိုးလေဝသ အချက်အလက် မရရှိသေးပါ',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'အင်တာနက်ဖွင့်ပြီး ထပ်မံစမ်းကြည့်ပါ။ တစ်ကြိမ်ရရှိပြီးပါက Offline ကြည့်နိုင်ပါမည်။',
                      style: theme.textTheme.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: onRefresh,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('ထပ်မံကြိုးစားမည်'),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: report!.daily.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final day = report!.daily[index];
                    final info = day.info;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: rowBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 82,
                            child: Text(
                              _dayLabelMm(day.date, index),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(info.icon, size: 18, color: accentColor),
                                const SizedBox(width: 6),
                                Text(
                                  '${day.precipitationProbability}%',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          RichText(
                            text: TextSpan(
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                              children: [
                                TextSpan(text: '${day.tempMax.round()}°'),
                                TextSpan(
                                  text: ' / ${day.tempMin.round()}°',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
