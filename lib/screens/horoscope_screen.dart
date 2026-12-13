import 'package:material_ui/material_ui.dart';
import '../models/user_profile.dart';
import '../services/ad_service.dart';
import '../services/analytics_service.dart';
import '../services/horoscope_service.dart';
import '../theme/app_theme.dart';
import '../widgets/share_card_modal.dart';

/// Horoscope Tab:
/// - Scrollable 8-sign pill selector (defaults to user's saved birth-day sign)
/// - Hero card with star rating (3-5), summary, lucky color, lucky direction
/// - 4 detail cards (work, money, health, love)
/// - Rewarded Ad Yadaya unlock (persisted once per `yyyy-MM-dd`)
/// - 4:5 Share Card button & policy disclaimer footer
class HoroscopeScreen extends StatefulWidget {
  const HoroscopeScreen({
    super.key,
    required this.profile,
    required this.horoscopeService,
    required this.adService,
    required this.analytics,
  });

  final UserProfile profile;
  final HoroscopeService horoscopeService;
  final AdService adService;
  final AnalyticsService analytics;

  @override
  State<HoroscopeScreen> createState() => _HoroscopeScreenState();
}

class _HoroscopeScreenState extends State<HoroscopeScreen> {
  late MyanmarSign _viewedSign;
  bool _yadayaUnlockedToday = false;
  bool _isUnlocking = false;

  @override
  void initState() {
    super.initState();
    _viewedSign = widget.profile.sign;
    _loadDailyUnlockState();
  }

  Future<void> _loadDailyUnlockState() async {
    final unlocked = await widget.adService.isYadayaUnlockedToday();
    if (mounted) {
      setState(() => _yadayaUnlockedToday = unlocked);
    }
  }

  @override
  void didUpdateWidget(covariant HoroscopeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.sign != widget.profile.sign) {
      _viewedSign = widget.profile.sign;
    }
  }

  Future<void> _handleUnlockYadaya() async {
    if (_isUnlocking) return;
    setState(() => _isUnlocking = true);

    try {
      final outcome = await widget.adService.showYadayaRewardedAd();
      if (!mounted) return;
      switch (outcome) {
        case RewardedAdOutcome.unlocked:
          setState(() => _yadayaUnlockedToday = true);
          await widget.analytics.logYadayaUnlocked(_viewedSign.id);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('ယနေ့ ယတြာ အသေးစိတ် ဖွင့်ပြီးပါပြီ'),
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 2),
            ),
          );
        case RewardedAdOutcome.dismissedBeforeReward:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('ကြော်ငြာပြီးဆုံးအောင် ကြည့်ရှုမှ ယတြာဖွင့်ပေးနိုင်ပါမည်'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        case RewardedAdOutcome.unavailable:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'ကြော်ငြာ မရရှိသေးပါ — အင်တာနက်စစ်ဆေးပြီး ခဏအကြာ ထပ်မံကြိုးစားပါ',
              ),
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    } finally {
      if (mounted) {
        setState(() => _isUnlocking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final horoscope = widget.horoscopeService.getDailyHoroscope(
      _viewedSign,
      DateTime.now(),
    );
    final isYadayaUnlocked = _yadayaUnlockedToday;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Header + Share Card Button
          Row(
            children: [
              Expanded(
                child: Text(
                  'နေ့စဉ် ဟောစာတမ်း',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              FilledButton.icon(
                onPressed: () => ShareCardModal.show(
                  context,
                  horoscope: horoscope,
                  analytics: widget.analytics,
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.share_rounded, size: 15),
                label: const Text(
                  'Share Card',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Scrollable 8-Sign Pill Selector
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: MyanmarSign.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final sign = MyanmarSign.values[idx];
                final selected = sign == _viewedSign;
                return ChoiceChip(
                  label: Text(sign.nameMm),
                  selected: selected,
                  onSelected: (_) {
                    setState(() => _viewedSign = sign);
                    widget.analytics.logHoroscopeViewed(sign.id);
                  },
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

          // Hero Sign Summary Card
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
              boxShadow: [
                BoxShadow(
                  color: ShweYatColors.tealDark.withValues(alpha: 0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        horoscope.sign.fullNameMm,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Row(
                      children: List<Widget>.generate(5, (i) {
                        final filled = i < horoscope.starRating;
                        return Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: filled
                              ? ShweYatColors.goldMuted
                              : ShweYatColors.goldMuted
                                  .withValues(alpha: 0.28),
                        );
                      }),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  horoscope.summary,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.94),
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
                      Flexible(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                color: horoscope.luckyColor,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white54),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                horoscope.luckyColorNameMm,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: ShweYatColors.goldSoft,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.explore_outlined,
                            size: 14,
                            color: ShweYatColors.goldSoft,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'လာဘ်အရပ်: ${horoscope.luckyDirectionMm}',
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

          // 4 Life Category Detail Cards
          _CategoryCard(
            icon: Icons.work_outline_rounded,
            title: 'အလုပ်အကိုင်',
            text: horoscope.work,
          ),
          const SizedBox(height: 10),
          _CategoryCard(
            icon: Icons.account_balance_wallet_outlined,
            title: 'ငွေကြေး',
            text: horoscope.money,
          ),
          const SizedBox(height: 10),
          _CategoryCard(
            icon: Icons.favorite_border_rounded,
            title: 'ကျန်းမာရေး',
            text: horoscope.health,
          ),
          const SizedBox(height: 10),
          _CategoryCard(
            icon: Icons.people_outline_rounded,
            title: 'ဆက်ဆံရေး / အချစ်ရေး',
            text: horoscope.love,
          ),

          const SizedBox(height: 14),

          // Unlockable Yadaya Card (Week 5 Rewarded Ad Hook)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark
                  ? ShweYatColors.goldMuted.withValues(alpha: 0.10)
                  : ShweYatColors.goldSoft.withValues(alpha: 0.48),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: ShweYatColors.goldMuted.withValues(alpha: 0.65),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      size: 18,
                      color: ShweYatColors.goldMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'ယနေ့ ယတြာ အကြံပြုချက်',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? ShweYatColors.goldMuted
                              : ShweYatColors.textPrimaryLight,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? ShweYatColors.cardDark : Colors.white,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        isYadayaUnlocked ? 'ဖွင့်ပြီး' : 'Rewarded Ad',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (isYadayaUnlocked)
                  Text(
                    horoscope.yadaya,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                    ),
                  )
                else ...[
                  Text(
                    'ယနေ့အတွက် အထူးယတြာ အသေးစိတ်ကို ကြည့်ရန် ကြော်ငြာတိုတစ်ခု ကြည့်ရှုပါ။',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isUnlocking ? null : _handleUnlockYadaya,
                      style: FilledButton.styleFrom(
                        backgroundColor: ShweYatColors.goldMuted,
                        foregroundColor: const Color(0xFF1C1917),
                      ),
                      icon: _isUnlocking
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF1C1917),
                              ),
                            )
                          : const Icon(Icons.play_circle_outline_rounded,
                              size: 18),
                      label: Text(
                        _isUnlocking
                            ? 'ကြော်ငြာဖွင့်နေပါသည်...'
                            : 'ကြော်ငြာကြည့်ပြီး ယတြာဖတ်မည်',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Required Policy Disclaimer Footer
          Center(
            child: Text(
              'မှတ်ချက် — ဟောစာတမ်းများသည် ဖျော်ဖြေရေးနှင့် အကြံပြုချက်အတွက်သာ ဖြစ်ပါသည်။',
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
