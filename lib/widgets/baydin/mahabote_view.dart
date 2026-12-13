import 'package:material_ui/material_ui.dart';
import '../../core/baydin/mahabote_engine.dart';
import '../../core/myanmar_calendar/myanmar_calendar_engine.dart';
import '../../core/myanmar_calendar/myanmar_date.dart';
import '../../models/user_profile.dart';
import '../../theme/app_theme.dart';

/// Offline Mahabote (မဟာဘုတ် ၇ ဖွား) view inside the `ဟောစာတမ်း` Pro Suite.
class MahaboteView extends StatefulWidget {
  const MahaboteView({
    super.key,
    required this.profile,
  });

  final UserProfile profile;

  @override
  State<MahaboteView> createState() => _MahaboteViewState();
}

class _MahaboteViewState extends State<MahaboteView> {
  late DateTime _selectedBirthDate;

  @override
  void initState() {
    super.initState();
    _selectedBirthDate = widget.profile.birthDate ?? DateTime(1996, 6, 15);
  }

  @override
  void didUpdateWidget(covariant MahaboteView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.birthDate != widget.profile.birthDate &&
        widget.profile.birthDate != null) {
      _selectedBirthDate = widget.profile.birthDate!;
    }
  }

  Future<void> _pickAnyBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate,
      firstDate: DateTime(1920, 1, 1),
      lastDate: DateTime.now(),
      helpText: 'မဟာဘုတ် တွက်လိုသော မွေးနေ့ ရွေးချယ်ပါ',
      cancelText: 'မလုပ်တော့ပါ',
      confirmText: 'တွက်မည်',
    );
    if (picked != null && mounted) {
      setState(() => _selectedBirthDate = picked);
    }
  }

  String _formatDateMm(DateTime d) {
    return '${d.year} ${MyanmarCalendarEngine.gregorianMonthNameMm(d.month)} ${MyanmarDate.toMyanmarDigits(d.day)} ရက်';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor =
        isDark ? ShweYatColors.goldMuted : ShweYatColors.tealDeep;
    final result = MahaboteEngine.calculate(_selectedBirthDate);
    final isOwnBirthDate = widget.profile.birthDate != null &&
        DateUtils.isSameDay(_selectedBirthDate, widget.profile.birthDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Birth Date Selector Strip (supports checking family/friends too)
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.cake_outlined, size: 20, color: accentColor),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isOwnBirthDate
                            ? 'မိမိမွေးနေ့'
                            : 'ရွေးချယ်ထားသော မွေးနေ့',
                        style: theme.textTheme.labelSmall,
                      ),
                      Text(
                        _formatDateMm(_selectedBirthDate),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _pickAnyBirthDate,
                  child: Text(
                    'အခြားမွေးနေ့ တွက်မည်',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // Mahabote Hero Card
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
                          'မြန်မာသက္ကရာဇ် ${result.myanmarBirthYearMm} ခုနှစ် • အကြွင်း ${MyanmarDate.toMyanmarDigits(result.remainder)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color:
                                ShweYatColors.goldSoft.withValues(alpha: 0.92),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${result.userHouse.nameMm}ဖွား',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(
                      color: ShweYatColors.goldMuted,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${MahaboteResult.weekdayShortMm(result.birthWeekday)}သား/သမီး',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1C1917),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                result.profile.taglineMm,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.white.withValues(alpha: 0.92),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Traditional 7-House Mahabote Diagram Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'မဟာဘုတ် ၇ ဖွား ဇယားခွင်',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                // Row 1: Center Adipati
                Row(
                  children: [
                    const Expanded(child: SizedBox.shrink()),
                    Expanded(
                      child: _MahaboteCell(
                        house: MahaboteHouse.adipati,
                        weekday: result.houseToWeekday[MahaboteHouse.adipati]!,
                        isHighlighted:
                            result.userHouse == MahaboteHouse.adipati,
                      ),
                    ),
                    const Expanded(child: SizedBox.shrink()),
                  ],
                ),
                const SizedBox(height: 6),
                // Row 2: Ahtun | Thike | Yaza
                Row(
                  children: [
                    Expanded(
                      child: _MahaboteCell(
                        house: MahaboteHouse.ahtun,
                        weekday: result.houseToWeekday[MahaboteHouse.ahtun]!,
                        isHighlighted: result.userHouse == MahaboteHouse.ahtun,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _MahaboteCell(
                        house: MahaboteHouse.thike,
                        weekday: result.houseToWeekday[MahaboteHouse.thike]!,
                        isHighlighted: result.userHouse == MahaboteHouse.thike,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _MahaboteCell(
                        house: MahaboteHouse.yaza,
                        weekday: result.houseToWeekday[MahaboteHouse.yaza]!,
                        isHighlighted: result.userHouse == MahaboteHouse.yaza,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Row 3: Marana | Binga | Puti
                Row(
                  children: [
                    Expanded(
                      child: _MahaboteCell(
                        house: MahaboteHouse.marana,
                        weekday: result.houseToWeekday[MahaboteHouse.marana]!,
                        isHighlighted: result.userHouse == MahaboteHouse.marana,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _MahaboteCell(
                        house: MahaboteHouse.binga,
                        weekday: result.houseToWeekday[MahaboteHouse.binga]!,
                        isHighlighted: result.userHouse == MahaboteHouse.binga,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _MahaboteCell(
                        house: MahaboteHouse.puti,
                        weekday: result.houseToWeekday[MahaboteHouse.puti]!,
                        isHighlighted: result.userHouse == MahaboteHouse.puti,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        _MahaboteInfoCard(
          icon: Icons.person_outline_rounded,
          title: 'စရိုက်လက္ခဏာ',
          body: result.profile.personalityMm,
        ),
        const SizedBox(height: 10),
        _MahaboteInfoCard(
          icon: Icons.bolt_rounded,
          title: 'အားသာချက်များ',
          body: result.profile.strengthsMm,
        ),
        const SizedBox(height: 10),
        _MahaboteInfoCard(
          icon: Icons.work_outline_rounded,
          title: 'သင့်လျော်သော အသက်မွေးဝမ်းကျောင်း',
          body: result.profile.careerMm,
        ),
        const SizedBox(height: 10),
        _MahaboteInfoCard(
          icon: Icons.lightbulb_outline_rounded,
          title: 'ဘဝအကြံပြုချက်',
          body: result.profile.guidanceMm,
        ),
      ],
    );
  }
}

class _MahaboteCell extends StatelessWidget {
  const _MahaboteCell({
    required this.house,
    required this.weekday,
    required this.isHighlighted,
  });

  final MahaboteHouse house;
  final int weekday;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isHighlighted
        ? ShweYatColors.tealDeep
        : (isDark ? const Color(0xFF223030) : ShweYatColors.cream);
    final border = isHighlighted
        ? ShweYatColors.goldMuted
        : (isDark ? ShweYatColors.borderDark : ShweYatColors.borderLight);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: border,
          width: isHighlighted ? 1.8 : 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            house.nameMm,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: isHighlighted
                  ? ShweYatColors.goldSoft
                  : Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${MahaboteResult.weekdayNumberMm(weekday)} (${MahaboteResult.weekdayShortMm(weekday)})',
            style: TextStyle(
              fontSize: 11,
              fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w500,
              color: isHighlighted
                  ? Colors.white
                  : Theme.of(context).textTheme.bodySmall?.color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MahaboteInfoCard extends StatelessWidget {
  const _MahaboteInfoCard({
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
