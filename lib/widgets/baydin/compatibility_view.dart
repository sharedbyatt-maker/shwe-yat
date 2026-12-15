import '../../core/baydin/companion.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/baydin/baydin_engine.dart';
import '../../models/user_profile.dart';
import '../../services/ad_service.dart';
import '../../services/analytics_service.dart';
import '../../theme/app_theme.dart';
import '../compatibility_share_card_modal.dart';

/// Day-Sign Compatibility Checker (နေ့နံ တွဲဖက်ဟောကိန်း) inside `ဟောစာတမ်း`.
class CompatibilityView extends StatefulWidget {
  const CompatibilityView({
    super.key,
    required this.profile,
    required this.ads,
    required this.analytics,
  });

  final UserProfile profile;
  final AdService ads;
  final AnalyticsService analytics;

  @override
  State<CompatibilityView> createState() => _CompatibilityViewState();
}

class _CompatibilityViewState extends State<CompatibilityView> {
  bool _shown = false;
  bool _checking = false;

  Future<void> _check() async {
    if (_checking) return;
    setState(() => _checking = true);
    await widget.ads.naturalBreak();
    if (!mounted) return;
    widget.analytics.logEvent('compatibility');
    widget.ads.completedAction();
    setState(() {
      _shown = true;
      _checking = false;
    });
  }

  late MyanmarSign _signA;
  late MyanmarSign _signB;

  @override
  void initState() {
    super.initState();
    _signA = widget.profile.sign;
    // Start with a different second sign. Results require an explicit check.
    _signB = _signA == MyanmarSign.fri ? MyanmarSign.mon : MyanmarSign.fri;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final report = BaydinEngine.checkCompatibility(_signA, _signB);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Two-Sign Picker Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'နေ့နံ ၂ ခု ရွေးချယ်ပြီး တွဲဖက်စစ်ဆေးပါ',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _SignDropdown(
                        label: 'ပထမ နေ့နံ',
                        value: _signA,
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _signA = v;
                              _shown = false;
                            });
                          }
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(
                        Icons.favorite_rounded,
                        color: ShweYatColors.goldMuted,
                        size: 22,
                      ),
                    ),
                    Expanded(
                      child: _SignDropdown(
                        label: 'ဒုတိယ နေ့နံ',
                        value: _signB,
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _signB = v;
                              _shown = false;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        Center(
          child: FilledButton(
            onPressed: _checking || _shown ? null : _check,
            child: const Text('စစ်ဆေးမယ်'),
          ),
        ),
        if (_shown) ...[
          const SizedBox(height: 12),
          // Summary Hero Card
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
                      child: Text(
                        '${report.signA.nameMm} ♥ ${report.signB.nameMm}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: ShweYatColors.goldMuted,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        report.pairMnemonicMm,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1C1917),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'နှစ်ဦးကြား လိုက်ဖက်မှု • ${report.percent}%',
                  style: const TextStyle(
                    color: ShweYatColors.goldSoft,
                    fontSize: 18,
                    height: 1.55,
                  ),
                ),
                Text(
                  report.sharedAdviceMm,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.white.withValues(alpha: 0.92),
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => CompatibilityShareCardModal.show(
                      context,
                      report: report,
                      analytics: widget.analytics,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: ShweYatColors.goldMuted,
                      foregroundColor: const Color(0xFF1C1917),
                    ),
                    icon: const Icon(Icons.share_rounded, size: 17),
                    label: const Text(
                      'တွဲဖက် Share Card ထုတ်မည် (4:5)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final e in report.sections.entries) ...[
                    Text(e.key, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 6),
                    Text(
                      e.value,
                      style: theme.textTheme.bodyMedium?.copyWith(height: 1.55),
                    ),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Friendship / Business Compatibility Card (အတွင်းမိတ် / အတွင်းရန်)
          _CompatDetailCard(
            icon: Icons.handshake_outlined,
            title: 'မိတ်ဆွေ / စီးပွားဖက် (အတွင်းမိတ် • အတွင်းရန်)',
            badge: report.businessBadgeMm,
            score: report.businessScore,
            body: report.businessSummaryMm,
            isDark: isDark,
          ),
        ],
      ],
    );
  }
}

class _SignDropdown extends StatelessWidget {
  const _SignDropdown({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final MyanmarSign value;
  final ValueChanged<MyanmarSign?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelSmall),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF223030) : ShweYatColors.cream,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark
                  ? ShweYatColors.borderDark
                  : ShweYatColors.borderLight,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<MyanmarSign>(
              value: value,
              isExpanded: true,
              dropdownColor: isDark
                  ? ShweYatColors.cardDark
                  : ShweYatColors.cardLight,
              items: MyanmarSign.values
                  .map(
                    (s) => DropdownMenuItem<MyanmarSign>(
                      value: s,
                      child: Text(
                        s.nameMm,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

class _CompatDetailCard extends StatelessWidget {
  const _CompatDetailCard({
    required this.icon,
    required this.title,
    required this.badge,
    required this.score,
    required this.body,
    required this.isDark,
  });

  final IconData icon;
  final String title;
  final String badge;
  final int score;
  final String body;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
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
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? ShweYatColors.goldMuted.withValues(alpha: 0.18)
                        : ShweYatColors.goldSoft,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? ShweYatColors.goldMuted
                          : ShweYatColors.tealDark,
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List<Widget>.generate(5, (i) {
                    return Icon(
                      Icons.star_rounded,
                      size: 15,
                      color: i < score
                          ? ShweYatColors.goldMuted
                          : ShweYatColors.goldMuted.withValues(alpha: 0.25),
                    );
                  }),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(body, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
