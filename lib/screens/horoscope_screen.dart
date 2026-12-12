import 'package:material_ui/material_ui.dart';
import '../models/user_profile.dart';
import '../services/starter_data_service.dart';
import '../theme/app_theme.dart';

/// Week 1 Horoscope tab (reads starter templates from `assets/data/horoscope_templates.json`).
/// Full modular content + 4:5 Share Card PNG export will be built in Week 3.
class HoroscopeScreen extends StatefulWidget {
  const HoroscopeScreen({
    super.key,
    required this.profile,
    required this.starterData,
    required this.onSelectSign,
  });

  final UserProfile profile;
  final StarterDataService starterData;
  final ValueChanged<MyanmarSign> onSelectSign;

  @override
  State<HoroscopeScreen> createState() => _HoroscopeScreenState();
}

class _HoroscopeScreenState extends State<HoroscopeScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final preview =
        widget.starterData.getDailyPreview(widget.profile.sign, DateTime.now());

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'နေ့စဉ် ဟောစာတမ်း',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),

          // 8 Birth-Day Selector Pills
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: MyanmarSign.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final sign = MyanmarSign.values[idx];
                final selected = sign == widget.profile.sign;
                return ChoiceChip(
                  label: Text(sign.nameMm),
                  selected: selected,
                  onSelected: (_) => widget.onSelectSign(sign),
                  selectedColor: ShweYatColors.tealDeep,
                  showCheckmark: false,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? Colors.white
                        : theme.colorScheme.onSurface,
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

          // Hero Sign Summary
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
                Text(
                  widget.profile.sign.fullNameMm,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  preview.summary,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.92),
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.only(top: 10),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: preview.luckyColor,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white54),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            preview.luckyColorNameMm,
                            style: const TextStyle(
                              fontSize: 12,
                              color: ShweYatColors.goldSoft,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.explore_outlined,
                            size: 14,
                            color: ShweYatColors.goldSoft,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'လာဘ်အရပ်: ${preview.luckyDirectionMm}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: ShweYatColors.goldSoft,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          _CategoryCard(
            icon: Icons.work_outline_rounded,
            title: 'အလုပ်အကိုင်',
            text: preview.work,
          ),
          const SizedBox(height: 10),
          _CategoryCard(
            icon: Icons.account_balance_wallet_outlined,
            title: 'ငွေကြေး',
            text: preview.money,
          ),
          const SizedBox(height: 10),
          _CategoryCard(
            icon: Icons.favorite_border_rounded,
            title: 'ကျန်းမာရေး',
            text: preview.health,
          ),
          const SizedBox(height: 10),
          _CategoryCard(
            icon: Icons.people_outline_rounded,
            title: 'ဆက်ဆံရေး / အချစ်ရေး',
            text: preview.love,
          ),

          const SizedBox(height: 16),
          Center(
            child: Text(
              'မှတ်ချက် — ${preview.disclaimer}',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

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
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              text,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
