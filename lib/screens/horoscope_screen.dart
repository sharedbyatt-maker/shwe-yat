import '../widgets/baydin/companion_view.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/baydin/baydin_engine.dart';
import '../models/daily_horoscope.dart';
import '../models/user_profile.dart';
import '../services/ad_service.dart';
import '../services/analytics_service.dart';
import '../services/baydin_store.dart';
import '../services/horoscope_service.dart';
import '../services/reading_history.dart';
import '../theme/app_theme.dart';
import '../widgets/baydin/compatibility_view.dart';
import '../widgets/baydin/destiny_card.dart';
import '../widgets/baydin/mahabote_view.dart';
import '../widgets/baydin/weekly_view.dart';
import '../widgets/share_card_modal.dart';
import 'chant_screen.dart';
import 'fortune_screen.dart';
import 'number_screen.dart';
import 'wallpaper_screen.dart';

/// Top sub-sections inside the `ဟောစာတမ်း` Pro Suite.
enum HoroscopeSubTab {
  today('ယနေ့'),
  weekly('တစ်ပတ်စာ'),
  mahabote('မဟာဘုတ်'),
  compatibility('တွဲဖက်');

  const HoroscopeSubTab(this.labelMm);
  final String labelMm;
}

/// Complete Offline Myanmar Baydin & Horoscope Pro Suite:
/// - `ယနေ့`: Authentic planetary alignment badge + tone-matched daily reading + Rewarded Yadaya + 4:5 Share Card
/// - `တစ်ပတ်စာ`: Deterministic ISO-week outlook + best day of the week
/// - `မဟာဘုတ်`: Traditional 7-house Mahabote calculator & diagram
/// - `တွဲဖက်`: Day-sign Love & Business compatibility checker + 4:5 Share Card
class HoroscopeScreen extends StatefulWidget {
  const HoroscopeScreen({
    super.key,
    required this.profile,
    required this.horoscopeService,
    required this.adService,
    required this.analytics,
    this.onUpdateProfile,
    this.active = true,
    this.externalSubTab,
    this.externalSubTabToken = 0,
  });

  final ValueChanged<UserProfile>? onUpdateProfile;
  final bool active;
  final UserProfile profile;
  final HoroscopeService horoscopeService;
  final AdService adService;
  final AnalyticsService analytics;
  final HoroscopeSubTab? externalSubTab;
  final int externalSubTabToken;

  @override
  State<HoroscopeScreen> createState() => _HoroscopeScreenState();
}

class _HoroscopeScreenState extends State<HoroscopeScreen>
    with WidgetsBindingObserver {
  late MyanmarSign _viewedSign;
  ReadingHistory get _history => widget.horoscopeService.history;
  ReadingProfile? get _selected => _history.active;

  void _select(ReadingProfile? person) {
    setState(() {
      _history.active = person;
      _viewedSign = person?.sign ?? widget.profile.sign;
    });
  }

  Future<void> _visit() async {
    await _history.visit(DateTime.now());
    if (mounted) setState(() {});
  }

  Future<void> _addProfile() async {
    final person = await showDialog<ReadingProfile>(
      context: context,
      builder: (_) => const _ProfileDialog(),
    );
    if (!mounted || person == null) return;
    final saved = await _history.add(person);
    if (!mounted) return;
    if (saved) {
      _select(person);
    } else {
      _storageError();
    }
  }

  Future<void> _deleteProfile(ReadingProfile person) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${person.name} ကို စာရင်းမှ ဖယ်မလား'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('မဖယ်တော့ပါ'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ဖယ်မည်'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    final removed = await _history.remove(person);
    if (!mounted) return;
    if (removed) {
      _select(_selected == person ? null : _selected);
    } else {
      _storageError();
    }
  }

  Future<void> _addBirth() async {
    final person = await showDialog<ReadingProfile>(
      context: context,
      builder: (_) => const _ProfileDialog(owner: true),
    );
    if (!mounted || person == null) return;
    widget.onUpdateProfile?.call(
      widget.profile.copyWith(birthDate: person.birthDate, sign: person.sign),
    );
  }

  bool _opening = false;
  Future<void> _openTool(int index) async {
    if (_opening) return;
    _opening = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final store = BaydinStore(prefs);
      widget.analytics.logEvent(
        const [
          'sticks',
          'numbers',
          'wallpaper',
          'chants',
          'finder',
          'yearly',
        ][index],
      );
      if (!mounted) return;
      final sign = _selected?.sign ?? widget.profile.sign;
      final ads = widget.adService;
      final page = switch (index) {
        0 => FortuneScreen(_selected?.id ?? 'self', store, ads),
        1 => NumberScreen(sign, ads),
        2 => WallpaperScreen(sign, ads),
        3 => ChantScreen(store),
        _ => CompanionView(
          sign,
          _selected?.id ?? 'self',
          ads,
          prefs,
          yearly: index == 5,
        ),
      };
      ads.completedAction();
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => index == 3 ? page : _ToolRoute(ads: ads, child: page),
        ),
      );
    } finally {
      _opening = false;
    }
  }

  Widget _hub(BuildContext context) {
    final theme = Theme.of(context);
    const tools = [
      (Icons.auto_awesome, 'ကံတုတ်ဆွဲ'),
      (Icons.numbers, 'ဖုန်း / ယာဉ်နံပါတ်'),
      (Icons.wallpaper, 'ကံပွင့် Wallpaper'),
      (Icons.menu_book_outlined, 'ဂါထာတော်များ'),
      (Icons.event_available_outlined, 'ရက်ကောင်းရွေးစက်'),
      (Icons.date_range_outlined, 'လစဉ် / နှစ်စဉ်'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('ဗေဒင်ကိရိယာများ', style: Theme.of(context).textTheme.titleMedium),
        for (final start in [0, 2, 4])
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final i in [start, start + 1])
                  Expanded(
                    child: Card(
                      margin: EdgeInsets.only(
                        top: 8,
                        right: i.isEven ? 4 : 0,
                        left: i.isOdd ? 4 : 0,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: ValueKey('baydin-$i'),
                        onTap: () => _openTool(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                tools[i].$1,
                                size: 21,
                                color: theme.brightness == Brightness.dark
                                    ? ShweYatColors.goldMuted
                                    : ShweYatColors.tealDeep,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  tools[i].$2,
                                  style: theme.textTheme.labelLarge,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  void _storageError() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('အပြောင်းအလဲ သိမ်းမရပါ။ ပြန်စမ်းကြည့်ပါ။')),
    );
  }

  Widget _personChip(ReadingProfile? person) {
    final selected = _selected == person;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InputChip(
        selected: selected,
        showCheckmark: false,
        selectedColor: ShweYatColors.tealDeep,
        labelStyle: TextStyle(color: selected ? Colors.white : null),
        deleteIconColor: selected ? Colors.white : null,
        label: Text(person?.name ?? 'ကိုယ်တိုင်'),
        onPressed: () => _select(person),
        onDeleted: person == null ? null : () => _deleteProfile(person),
      ),
    );
  }

  HoroscopeSubTab _subTab = HoroscopeSubTab.today;
  bool _yadayaUnlockedToday = false;
  bool _isUnlocking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _viewedSign = _selected?.sign ?? widget.profile.sign;
    if (widget.active) _visit();
    if (widget.externalSubTab != null) {
      _subTab = widget.externalSubTab!;
    }
    _loadDailyUnlockState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (widget.active && ModalRoute.of(context)?.isCurrent == true) _visit();
      // Re-check today's date so Yadaya unlock resets properly after midnight.
      _loadDailyUnlockState();
    }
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
    if (widget.active && !oldWidget.active) {
      _visit();
      _loadDailyUnlockState();
    }
    if (_selected == null && oldWidget.profile.sign != widget.profile.sign) {
      _viewedSign = _selected?.sign ?? widget.profile.sign;
    }
    if (widget.externalSubTabToken != oldWidget.externalSubTabToken &&
        widget.externalSubTab != null) {
      setState(() => _subTab = widget.externalSubTab!);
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
          if (widget.adService.canRequestAds) {
            await widget.analytics.logYadayaUnlocked(_viewedSign.id);
          }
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
              content: Text(
                'ကြော်ငြာပြီးဆုံးအောင် ကြည့်ရှုမှ ယတြာဖွင့်ပေးနိုင်ပါမည်',
              ),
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

    final person = _selected;
    final readingProfile = person == null
        ? widget.profile
        : widget.profile.copyWith(
            birthDate: person.birthDate,
            sign: person.sign,
          );

    final birth = readingProfile.birthDate;
    final active =
        person ??
        (birth == null
            ? null
            : ReadingProfile(
                'ကိုယ်တိုင်',
                birth,
                afternoon: readingProfile.sign == MyanmarSign.rahu,
                id: 'self',
              ));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Header + Share Card Button (on Daily tab)
          Row(
            children: [
              Expanded(
                child: Text(
                  'ဗေဒင်နှင့် ဟောစာတမ်း',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (_subTab == HoroscopeSubTab.today)
                IconButton(
                  tooltip: 'ယနေ့ဟောစာတမ်း မျှဝေမယ်',
                  onPressed: () => ShareCardModal.show(
                    context,
                    horoscope: horoscope,
                    analytics: widget.analytics,
                  ),
                  icon: const Icon(Icons.ios_share_rounded),
                ),
            ],
          ),

          if (_history.count > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: ShweYatColors.goldMuted.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: ShweYatColors.goldMuted,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      '${_history.count} ရက်ဆက်တိုက်',
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                ],
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _personChip(null),
                for (final member in _history.people) _personChip(member),
                if (_history.people.length < ReadingHistory.maxExtras)
                  ActionChip(
                    avatar: const Icon(Icons.person_add_outlined, size: 18),
                    label: const Text('ထပ်ထည့်မည်'),
                    onPressed: _addProfile,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // 4-Tab Top Segmented Control: ယနေ့ | တစ်ပတ်စာ | မဟာဘုတ် | တွဲဖက်
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark ? ShweYatColors.cardDark : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? ShweYatColors.borderDark
                    : ShweYatColors.borderLight,
              ),
            ),
            child: Row(
              children: HoroscopeSubTab.values.map((tab) {
                final selected = tab == _subTab;
                return Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _subTab = tab),
                    borderRadius: BorderRadius.circular(10),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 4,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? ShweYatColors.tealDeep
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          tab.labelMm,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: selected
                                ? Colors.white
                                : theme.textTheme.bodySmall?.color,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 14),

          if (_subTab == HoroscopeSubTab.today) ...[
            if (active != null &&
                active.birthDate.year >= 1920 &&
                active.birthDate.year <= 2035)
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                child: DestinyCard(active.destiny, key: ValueKey(active.id)),
              )
            else if (widget.onUpdateProfile != null)
              OutlinedButton(
                onPressed: _addBirth,
                child: const Text('ကံကြမ္မာ အကျဉ်းချုပ်အတွက် မွေးနေ့ထည့်ပါ'),
              ),
            const SizedBox(height: 12),
            _hub(context),
          ],
          // Active Sub-Section Content
          switch (_subTab) {
            HoroscopeSubTab.today => _buildTodayContent(
              context: context,
              theme: theme,
              isDark: isDark,
              horoscope: horoscope,
            ),
            HoroscopeSubTab.weekly => WeeklyView(
              viewedSign: _viewedSign,
              horoscopeService: widget.horoscopeService,
              onSelectSign: (sign) {
                setState(() => _viewedSign = sign);
                widget.analytics.logHoroscopeViewed(sign.id);
              },
            ),
            HoroscopeSubTab.mahabote => MahaboteView(
              key: ValueKey(person),
              profile: readingProfile,
            ),
            HoroscopeSubTab.compatibility => CompatibilityView(
              ads: widget.adService,
              key: ValueKey(person),
              profile: readingProfile,
              analytics: widget.analytics,
            ),
          },

          const SizedBox(height: 16),

          // Mandatory Policy Disclaimer Footer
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

  Widget _buildTodayContent({
    required BuildContext context,
    required ThemeData theme,
    required bool isDark,
    required DailyHoroscope horoscope,
  }) {
    final alignment = horoscope.alignment;
    final badgeBg = switch (alignment.relation) {
      PlanetaryRelation.innerFriend ||
      PlanetaryRelation.harmonyPair => ShweYatColors.goldMuted,
      PlanetaryRelation.innerEnemy => ShweYatColors.rose,
      PlanetaryRelation.neutral => Colors.white.withValues(alpha: 0.18),
    };
    final badgeFg = switch (alignment.relation) {
      PlanetaryRelation.innerFriend ||
      PlanetaryRelation.harmonyPair => const Color(0xFF1C1917),
      PlanetaryRelation.innerEnemy => Colors.white,
      PlanetaryRelation.neutral => ShweYatColors.goldSoft,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Scrollable 8-Sign Pill Selector
        SizedBox(
          height:
              48 + (MediaQuery.textScalerOf(context).scale(12) - 12).abs() * 2,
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
                  color: selected ? Colors.white : theme.colorScheme.onSurface,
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

        // Hero Sign Summary Card with Planetary Relationship Badge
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
                            : ShweYatColors.goldMuted.withValues(alpha: 0.28),
                      );
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      alignment.pairNameMm.isNotEmpty
                          ? '${alignment.badgeMm} • ${alignment.pairNameMm}'
                          : alignment.badgeMm,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: badgeFg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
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
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.explore_outlined,
                            size: 14,
                            color: ShweYatColors.goldSoft,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              'လာဘ်အရပ်: ${horoscope.luckyDirectionMm}',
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
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        if (horoscope.quote.isNotEmpty) ...[
          _CategoryCard(
            icon: Icons.wb_sunny_outlined,
            title: 'ယနေ့ စိတ်ခွန်အား',
            text: horoscope.quote,
          ),
          const SizedBox(height: 10),
          _CategoryCard(
            icon: Icons.schedule_rounded,
            title: 'ယနေ့ ကံကောင်းအချိန်',
            text: horoscope.luckyTime,
          ),
          const SizedBox(height: 10),
          _CategoryCard(
            icon: Icons.lightbulb_outline,
            title: 'ယနေ့ ရှောင်ရန်',
            text: horoscope.avoidTip,
          ),
          const SizedBox(height: 10),
        ],
        _CategoryCard(
          icon: Icons.work_outline_rounded,
          title: 'အလုပ်အကိုင်',
          text: horoscope.work,
          score: horoscope.scores['work'],
        ),
        const SizedBox(height: 10),
        _CategoryCard(
          icon: Icons.account_balance_wallet_outlined,
          title: 'ငွေကြေး',
          text: horoscope.money,
          score: horoscope.scores['money'],
        ),
        const SizedBox(height: 10),
        _CategoryCard(
          icon: Icons.favorite_border_rounded,
          title: 'ကျန်းမာရေး',
          text: horoscope.health,
          score: horoscope.scores['health'],
        ),
        const SizedBox(height: 10),
        _CategoryCard(
          icon: Icons.people_outline_rounded,
          title: 'ဆက်ဆံရေး / အချစ်ရေး',
          text: horoscope.love,
          score: horoscope.scores['love'],
        ),

        const SizedBox(height: 14),

        // Rewarded Ad Yadaya Unlock Card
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
                      _yadayaUnlockedToday ? 'ဖွင့်ပြီး' : 'Rewarded Ad',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_yadayaUnlockedToday)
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
                        : const Icon(
                            Icons.play_circle_outline_rounded,
                            size: 18,
                          ),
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
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.icon,
    required this.title,
    required this.text,
    this.score,
  });

  final IconData icon;
  final String title;
  final String text;
  final int? score;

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
                if (score != null)
                  Text('$score%', style: theme.textTheme.labelLarge),
              ],
            ),
            if (score != null) ...[
              const SizedBox(height: 8),
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 480),
                curve: Curves.easeOutCubic,
                tween: Tween(begin: 0.0, end: score! / 100),
                builder: (context, value, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    semanticsLabel: title,
                    value: value,
                    minHeight: 6,
                    color: isDark
                        ? ShweYatColors.goldMuted
                        : ShweYatColors.tealDeep,
                    backgroundColor: ShweYatColors.goldMuted.withValues(
                      alpha: 0.18,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(text, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog({this.owner = false});
  final bool owner;

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  late String _name = widget.owner ? 'ကိုယ်တိုင်' : '';
  DateTime? _birth;
  bool _afternoon = false;

  Future<void> _chooseDate() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(1920),
      lastDate: DateTime.now(),
      initialDate: _birth ?? DateTime(1996, 6, 15),
      helpText: 'မွေးနေ့ ရွေးချယ်ပါ',
      confirmText: 'ရွေးမည်',
      cancelText: 'မရွေးတော့ပါ',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _birth = picked;
      _afternoon = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final date = _birth;
    final person = date == null
        ? null
        : ReadingProfile(_name, date, afternoon: _afternoon);
    return AlertDialog(
      scrollable: true,
      title: Text(widget.owner ? 'ကိုယ်တိုင်' : 'မိသားစုဝင် ထည့်မည်'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!widget.owner)
            TextField(
              maxLength: 24,
              decoration: const InputDecoration(labelText: 'အမည် (ဥပမာ အမေ)'),
              onChanged: (value) => setState(() => _name = value.trim()),
            ),
          OutlinedButton.icon(
            onPressed: _chooseDate,
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(
              date == null
                  ? 'မွေးနေ့ ရွေးချယ်ပါ'
                  : '${date.day}/${date.month}/${date.year}',
            ),
          ),
          if (date?.weekday == DateTime.wednesday)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('မွန်းလွဲပိုင်းဖွား (ရာဟု)'),
              value: _afternoon,
              onChanged: (value) => setState(() => _afternoon = value),
            ),
          if (person != null) Text('နေ့နံ • ${person.sign.nameMm}'),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('မလုပ်တော့ပါ'),
        ),
        FilledButton(
          onPressed: person == null || _name.isEmpty
              ? null
              : () => Navigator.pop(context, person),
          child: const Text('သိမ်းမည်'),
        ),
      ],
    );
  }
}

/// Finish the break while the outgoing tool is still visible.
class _ToolRoute extends StatefulWidget {
  const _ToolRoute({required this.ads, required this.child});
  final AdService ads;
  final Widget child;
  @override
  State<_ToolRoute> createState() => _ToolRouteState();
}

class _ToolRouteState extends State<_ToolRoute> {
  bool _leaving = false;
  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: false,
    onPopInvokedWithResult: (popped, _) async {
      if (popped || _leaving) return;
      _leaving = true;
      await widget.ads.naturalBreak();
      if (!context.mounted) return;
      widget.ads.completedAction();
      Navigator.of(context).pop();
    },
    child: widget.child,
  );
}
