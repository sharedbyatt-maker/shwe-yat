import 'reminder_screen.dart';

import 'package:material_ui/material_ui.dart';

import '../core/myanmar_calendar/myanmar_calendar_engine.dart';
import '../core/myanmar_calendar/myanmar_date.dart';
import '../models/user_profile.dart';
import '../services/holiday_service.dart';
import '../theme/app_theme.dart';

/// Full Week 1 Offline Myanmar Calendar Screen:
/// - Month switcher + quick jump to Today
/// - Dynamic Myanmar year & month range header
/// - Myanmar public holidays (default) + optional Residence Country holiday toggle
///   loaded from `assets/data/holidays_2026_2027.json`
/// - Monthly grid with lunar labels, Sabbath, Yatyaza, and Holiday dots
/// - Selected Day detail card
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    required this.profile,
    required this.holidayService,
    required this.onToggleLocalHolidays,
  });

  final UserProfile profile;
  final HolidayService holidayService;
  final ValueChanged<bool> onToggleLocalHolidays;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _visibleMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _visibleMonth = DateTime(now.year, now.month, 1);
  }

  void _changeMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + delta,
        1,
      );
      final daysInMonth = DateUtils.getDaysInMonth(
        _visibleMonth.year,
        _visibleMonth.month,
      );
      final clampedDay = _selectedDate.day.clamp(1, daysInMonth);
      _selectedDate = DateTime(
        _visibleMonth.year,
        _visibleMonth.month,
        clampedDay,
      );
    });
  }

  void _jumpToToday() {
    final now = DateTime.now();
    setState(() {
      _selectedDate = DateTime(now.year, now.month, now.day);
      _visibleMonth = DateTime(now.year, now.month, 1);
    });
  }

  String _monthRangeSubtitle(List<MyanmarDate> days) {
    if (days.isEmpty) return '';
    final first = days.first;
    final last = days.last;
    final yearPart = first.myanmarYear == last.myanmarYear
        ? '${first.yearMm} ခုနှစ်'
        : '${first.yearMm} - ${last.yearMm} ခုနှစ်';
    final monthPart = first.monthNameMm == last.monthNameMm
        ? first.monthNameMm
        : '${first.monthNameMm} - ${last.monthNameMm}';
    return '$yearPart • $monthPart';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final daysInMonth = DateUtils.getDaysInMonth(
      _visibleMonth.year,
      _visibleMonth.month,
    );
    final monthDays = List<MyanmarDate>.generate(
      daysInMonth,
      (i) => MyanmarCalendarEngine.fromGregorian(
        DateTime(_visibleMonth.year, _visibleMonth.month, i + 1),
      ),
    );

    // Sun = 0, Mon = 1, ..., Sat = 6
    final leadingEmpty = _visibleMonth.weekday % 7;
    final reminders = ReminderScope.of(context);
    final selectedMm = MyanmarCalendarEngine.fromGregorian(_selectedDate);
    final selectedMmHoliday = widget.holidayService.getMyanmarHoliday(
      _selectedDate,
    );
    final hasResidenceHolidays = widget.holidayService.hasCountryData(
      widget.profile.city.countryCode,
    );
    final selectedLocalHoliday =
        hasResidenceHolidays && widget.profile.showLocalHolidays
        ? widget.holidayService.getCountryHoliday(
            widget.profile.city.countryCode,
            _selectedDate,
          )
        : null;

    const weekdays = <String>['နွေ', 'လာ', 'ဂါ', 'ဟူး', 'တေး', 'ကြာ', 'နေ'];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Month Header + Nav Controls
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${MyanmarCalendarEngine.gregorianMonthNameMm(_visibleMonth.month)} ${_visibleMonth.year}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _monthRangeSubtitle(monthDays),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _jumpToToday,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  'ယနေ့',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? ShweYatColors.goldMuted
                        : ShweYatColors.tealDeep,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _changeMonth(-1),
                icon: const Icon(Icons.chevron_left_rounded),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: EdgeInsets.zero,
                tooltip: 'ယခင်လ',
              ),
              IconButton(
                onPressed: () => _changeMonth(1),
                icon: const Icon(Icons.chevron_right_rounded),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                padding: EdgeInsets.zero,
                tooltip: 'နောက်လ',
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Legend + Optional Residence Country Holiday Toggle
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LegendDot(color: ShweYatColors.goldMuted, label: 'ဥပုသ်'),
                  SizedBox(width: 10),
                  _LegendDot(color: ShweYatColors.emerald, label: 'ရက်ရာဇာ'),
                  SizedBox(width: 10),
                  _LegendDot(color: ShweYatColors.rose, label: 'ရုံးပိတ်ရက်'),
                ],
              ),
              if (hasResidenceHolidays)
                InkWell(
                  onTap: () => widget.onToggleLocalHolidays(
                    !widget.profile.showLocalHolidays,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark
                          ? ShweYatColors.cardDark
                          : ShweYatColors.cardLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: widget.profile.showLocalHolidays
                            ? ShweYatColors.tealDeep
                            : (isDark
                                  ? ShweYatColors.borderDark
                                  : ShweYatColors.borderLight),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.profile.showLocalHolidays
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          size: 16,
                          color: widget.profile.showLocalHolidays
                              ? (isDark
                                    ? ShweYatColors.goldMuted
                                    : ShweYatColors.tealDeep)
                              : theme.textTheme.bodySmall?.color,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${widget.profile.city.countryNameMm} ရုံးပိတ်ရက်',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 12),

          // Weekday Headers
          Row(
            children: List.generate(7, (idx) {
              final isWeekend = idx == 0 || idx == 6;
              return Expanded(
                child: Center(
                  child: Text(
                    weekdays[idx],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isWeekend
                          ? ShweYatColors.rose
                          : theme.textTheme.bodySmall?.color,
                    ),
                  ),
                ),
              );
            }),
          ),

          const SizedBox(height: 6),

          // Monthly Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
              mainAxisExtent: 62,
            ),
            itemCount: leadingEmpty + daysInMonth,
            itemBuilder: (context, index) {
              if (index < leadingEmpty) {
                return const SizedBox.shrink();
              }
              final mmDay = monthDays[index - leadingEmpty];
              final gDate = mmDay.gregorianDate;
              final isSelected = DateUtils.isSameDay(gDate, _selectedDate);
              final isToday = DateUtils.isSameDay(gDate, today);

              final hasMmHol =
                  widget.holidayService.getMyanmarHoliday(gDate) != null;
              final hasLocalHol =
                  hasResidenceHolidays &&
                  widget.profile.showLocalHolidays &&
                  widget.holidayService.getCountryHoliday(
                        widget.profile.city.countryCode,
                        gDate,
                      ) !=
                      null;
              final hasAnyHol = hasMmHol || hasLocalHol;

              Color bgColor;
              Color borderColor;
              if (isSelected) {
                bgColor = ShweYatColors.tealDeep;
                borderColor = ShweYatColors.tealDeep;
              } else if (isToday) {
                bgColor = isDark
                    ? ShweYatColors.tealDeep.withValues(alpha: 0.32)
                    : ShweYatColors.goldSoft.withValues(alpha: 0.7);
                borderColor = ShweYatColors.goldMuted;
              } else {
                bgColor = isDark
                    ? ShweYatColors.cardDark
                    : ShweYatColors.cardLight;
                borderColor = isDark
                    ? ShweYatColors.borderDark
                    : ShweYatColors.borderLight;
              }

              final dayNumberColor = isSelected
                  ? Colors.white
                  : (hasAnyHol
                        ? ShweYatColors.rose
                        : theme.colorScheme.onSurface);

              final lunarColor = isSelected
                  ? ShweYatColors.goldSoft
                  : theme.textTheme.bodySmall?.color;

              return InkWell(
                onTap: () => setState(() => _selectedDate = gDate),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: borderColor),
                  ),
                  padding: const EdgeInsets.symmetric(
                    vertical: 4,
                    horizontal: 2,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${gDate.day}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          height: 1.5,
                          color: dayNumberColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          mmDay.shortLunarLabelMm,
                          style: TextStyle(
                            fontSize: 9.5,
                            height: 1.5,
                            color: lunarColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      SizedBox(
                        height: 6,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if ((reminders?.count(gDate) ?? 0) > 0)
                              Tooltip(
                                message: 'ကိုယ်ပိုင်သတိပေးချက်',
                                child: _CellDot(
                                  color: isSelected
                                      ? Colors.white
                                      : theme.colorScheme.primary,
                                ),
                              ),
                            if (mmDay.isSabbath)
                              const _CellDot(color: ShweYatColors.goldMuted),
                            if (mmDay.isYatyaza)
                              _CellDot(
                                color: isSelected
                                    ? const Color(0xFF6EE7B7)
                                    : ShweYatColors.emerald,
                              ),
                            if (hasAnyHol)
                              const _CellDot(color: ShweYatColors.rose),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 16),

          ReminderLink(_selectedDate),
          // Selected Day Detail Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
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
                              '${_selectedDate.year} ${MyanmarCalendarEngine.gregorianMonthNameMm(_selectedDate.month)} ${MyanmarDate.toMyanmarDigits(_selectedDate.day)} ရက် • ${selectedMm.weekdayNameMm}',
                              style: theme.textTheme.bodySmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${selectedMm.yearMm} ခုနှစ်၊ ${selectedMm.fullLunarLabelMm}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _AuspiciousBadge(
                        auspicious: selectedMm.auspiciousDay,
                        label: selectedMm.auspiciousLabelMm,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (selectedMm.isSabbath)
                        _DetailTag(
                          label: selectedMm.isFullMoon
                              ? 'ဥပုသ်နေ့ (လပြည့်)'
                              : (selectedMm.isNewMoon
                                    ? 'ဥပုသ်နေ့ (လကွယ်)'
                                    : 'ဥပုသ်နေ့'),
                          bg: isDark
                              ? ShweYatColors.goldMuted.withValues(alpha: 0.2)
                              : ShweYatColors.goldSoft,
                          fg: isDark
                              ? ShweYatColors.goldMuted
                              : ShweYatColors.textPrimaryLight,
                        ),
                      if (selectedMm.isSabbathEve)
                        _DetailTag(
                          label: 'အဖိတ်နေ့',
                          bg: isDark
                              ? const Color(0xFF263333)
                              : const Color(0xFFF5F5F4),
                          fg: theme.colorScheme.onSurface,
                        ),
                      if (selectedMmHoliday != null)
                        _DetailTag(
                          label: '$selectedMmHoliday (MM)',
                          bg: isDark
                              ? ShweYatColors.roseBgDark
                              : ShweYatColors.roseBgLight,
                          fg: isDark
                              ? ShweYatColors.roseTextDark
                              : ShweYatColors.roseTextLight,
                        ),
                      if (selectedLocalHoliday != null)
                        _DetailTag(
                          label: selectedLocalHoliday,
                          bg: isDark
                              ? ShweYatColors.indigoBgDark
                              : ShweYatColors.indigoBgLight,
                          fg: isDark
                              ? ShweYatColors.indigoTextDark
                              : ShweYatColors.indigoTextLight,
                        ),
                      if (!selectedMm.isSabbath &&
                          !selectedMm.isSabbathEve &&
                          selectedMmHoliday == null &&
                          selectedLocalHoliday == null)
                        Text(
                          'အထူးရုံးပိတ်ရက် မရှိပါ',
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}

class _CellDot extends StatelessWidget {
  const _CellDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 5,
      height: 5,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _AuspiciousBadge extends StatelessWidget {
  const _AuspiciousBadge({required this.auspicious, required this.label});

  final AuspiciousDay auspicious;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Color bg;
    Color fg;
    switch (auspicious) {
      case AuspiciousDay.yatyaza:
        bg = isDark
            ? ShweYatColors.emeraldBgDark
            : ShweYatColors.emeraldBgLight;
        fg = isDark
            ? ShweYatColors.emeraldTextDark
            : ShweYatColors.emeraldTextLight;
      case AuspiciousDay.pyathada:
      case AuspiciousDay.afternoonPyathada:
        bg = isDark ? ShweYatColors.roseBgDark : ShweYatColors.roseBgLight;
        fg = isDark ? ShweYatColors.roseTextDark : ShweYatColors.roseTextLight;
      case AuspiciousDay.normal:
        bg = isDark ? const Color(0xFF263333) : const Color(0xFFF5F5F4);
        fg = isDark
            ? ShweYatColors.textSecondaryDark
            : ShweYatColors.textSecondaryLight;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}

class _DetailTag extends StatelessWidget {
  const _DetailTag({required this.label, required this.bg, required this.fg});

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
