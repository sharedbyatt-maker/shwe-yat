import 'package:material_ui/material_ui.dart';
import '../../models/user_profile.dart';
import '../../services/horoscope_service.dart';
import '../../theme/app_theme.dart';

/// Weekly Horoscope Outlook (တစ်ပတ်စာ ဟောစာတမ်း) seeded by `signId + ISO_year_week`.
class WeeklyView extends StatelessWidget {
  const WeeklyView({
    super.key,
    required this.viewedSign,
    required this.horoscopeService,
    required this.onSelectSign,
  });

  final MyanmarSign viewedSign;
  final HoroscopeService horoscopeService;
  final ValueChanged<MyanmarSign> onSelectSign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();
    final reference = HoroscopeService.weeklyReference(now);
    final weekly = horoscopeService.getWeeklyHoroscope(viewedSign, reference);
    final label = reference.isAfter(now) ? 'လာမည့်အပတ်' : 'တစ်ပတ်စာ';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 8-sign pill selector
        SizedBox(
          height: 48 + (MediaQuery.textScalerOf(context).scale(12) - 12).abs() * 2,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: MyanmarSign.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final sign = MyanmarSign.values[idx];
              final selected = sign == viewedSign;
              return ChoiceChip(
                label: Text(sign.nameMm),
                selected: selected,
                onSelected: (_) => onSelectSign(sign),
                selectedColor: ShweYatColors.tealDeep,
                showCheckmark: false,
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color:
                      selected ? Colors.white : theme.colorScheme.onSurface,
                ),
                side: BorderSide(
                  color: selected
                      ? ShweYatColors.tealDeep
                      : (isDark
                          ? ShweYatColors.borderDark
                          : ShweYatColors.borderLight),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 14),

        // Weekly Hero Card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [ShweYatColors.tealDeep, ShweYatColors.tealDark],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          weekly.weekRangeLabelMm,
                          style: TextStyle(
                            fontSize: 11.5,
                            color:
                                ShweYatColors.goldSoft.withValues(alpha: 0.92),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${weekly.sign.fullNameMm} • $label',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                weekly.overviewMm,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.94),
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      size: 18,
                      color: ShweYatColors.goldMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'တစ်ပတ်တာ အကောင်းဆုံးနေ့ (${weekly.bestDayBadgeMm})',
                            style: TextStyle(
                              fontSize: 10.5,
                              color: ShweYatColors.goldSoft
                                  .withValues(alpha: 0.92),
                            ),
                          ),
                          Text(
                            weekly.bestDayLabelMm,
                            style: const TextStyle(
                              fontSize: 12.5,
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
            ],
          ),
        ),

        const SizedBox(height: 14),

        _WeeklyFocusCard(
          icon: Icons.work_outline_rounded,
          title: 'အလုပ်အကိုင် ဦးစားပေး',
          body: weekly.careerFocusMm,
        ),
        const SizedBox(height: 10),
        _WeeklyFocusCard(
          icon: Icons.people_outline_rounded,
          title: 'ဆက်ဆံရေးနှင့် မိသားစု',
          body: weekly.relationshipFocusMm,
        ),
        const SizedBox(height: 10),
        _WeeklyFocusCard(
          icon: Icons.spa_outlined,
          title: 'ကျန်းမာရေးနှင့် စိတ်အေးချမ်းမှု',
          body: weekly.wellbeingFocusMm,
        ),
      ],
    );
  }
}

class _WeeklyFocusCard extends StatelessWidget {
  const _WeeklyFocusCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: isDark
                      ? ShweYatColors.goldMuted
                      : ShweYatColors.tealDeep,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(body, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
