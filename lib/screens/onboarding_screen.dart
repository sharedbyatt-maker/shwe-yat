import 'package:material_ui/material_ui.dart';
import '../core/myanmar_calendar/myanmar_calendar_engine.dart';
import '../core/myanmar_calendar/myanmar_date.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';
import '../widgets/city_picker_sheet.dart';

/// 10-second login-free onboarding:
/// 1) Birth date -> auto-detect 8 နေ့နံ (with Wed AM/PM -> ဗုဒ္ဓဟူး / ရာဟု)
/// 2) City / Country quick selector
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.initialProfile,
    required this.onComplete,
    this.isEditing = false,
  });

  final UserProfile initialProfile;
  final ValueChanged<UserProfile> onComplete;
  final bool isEditing;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  DateTime? _birthDate;
  late MyanmarSign _selectedSign;
  late CityPreset _selectedCity;
  bool _isWednesdayAfternoon = false;

  @override
  void initState() {
    super.initState();
    _birthDate = widget.initialProfile.birthDate;
    _selectedSign = widget.initialProfile.sign;
    _selectedCity = widget.initialProfile.city;
    _isWednesdayAfternoon = _selectedSign == MyanmarSign.rahu;
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(1996, 6, 15),
      firstDate: DateTime(1920, 1, 1),
      lastDate: now,
      helpText: 'မွေးနေ့ ရွေးချယ်ပါ',
      cancelText: 'မလုပ်တော့ပါ',
      confirmText: 'ရွေးမည်',
    );
    if (picked == null) return;
    setState(() {
      _birthDate = picked;
      _selectedSign = MyanmarSign.fromBirthDate(
        picked,
        isWednesdayAfternoon: _isWednesdayAfternoon,
      );
    });
  }

  String _formatBirthDate(DateTime date) {
    final mmMonth = MyanmarCalendarEngine.gregorianMonthNameMm(date.month);
    final mmDay = MyanmarDate.toMyanmarDigits(date.day);
    return '${date.year} $mmMonth $mmDay ရက်';
  }

  Future<void> _openWorldwideCityPicker() async {
    final picked = await CityPickerSheet.show(
      context,
      selectedCity: _selectedCity,
    );
    if (picked != null && mounted) {
      setState(() => _selectedCity = picked);
    }
  }

  void _submit() {
    widget.onComplete(
      widget.initialProfile.copyWith(
        onboardingCompleted: true,
        birthDate: _birthDate,
        sign: _selectedSign,
        city: _selectedCity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isWedBirth = _birthDate?.weekday == DateTime.wednesday;

    return Scaffold(
      appBar: widget.isEditing
          ? AppBar(
              title: const Text('ကိုယ်ရေးအချက်အလက် ပြင်ဆင်မည်'),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!widget.isEditing) ...[
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: ShweYatColors.tealDeep,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'ရွှေ',
                              style: TextStyle(
                                color: ShweYatColors.goldMuted,
                                fontWeight: FontWeight.w700,
                                fontSize: 18,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ရွှေရက် (Shwe Yat)',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'အကောင့်ဖွင့်စရာမလို • ၁၀ စက္ကန့်အတွင်း စတင်နိုင်သည်',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                    ],

                    // Step 1: Birth Date & 8 နေ့နံ
                    _SectionCard(
                      stepLabel: 'အဆင့် ၁',
                      title: 'မွေးနေ့ နှင့် နေ့နံ ရွေးချယ်ပါ',
                      subtitle:
                          'မွေးနေ့ရွေးလိုက်သည်နှင့် နေ့နံ ၈ မျိုးကို အလိုအလျောက် တွက်ပေးပါမည်။',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            onTap: _pickBirthDate,
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF223030)
                                    : ShweYatColors.cream,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _birthDate != null
                                      ? ShweYatColors.tealDeep
                                      : (isDark
                                          ? ShweYatColors.borderDark
                                          : ShweYatColors.borderLight),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.cake_outlined,
                                    size: 20,
                                    color: isDark
                                        ? ShweYatColors.goldMuted
                                        : ShweYatColors.tealDeep,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _birthDate != null
                                          ? _formatBirthDate(_birthDate!)
                                          : 'မွေးနေ့ ရွေးချယ်ရန် နှိပ်ပါ (Optional)',
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: _birthDate != null
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: _birthDate != null
                                            ? theme.colorScheme.onSurface
                                            : null,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.calendar_today_rounded,
                                    size: 16,
                                    color: theme.textTheme.bodySmall?.color,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (isWedBirth) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: _SegmentButton(
                                    label: 'မနက်ပိုင်း (ဗုဒ္ဓဟူး)',
                                    selected: !_isWednesdayAfternoon,
                                    onTap: () {
                                      setState(() {
                                        _isWednesdayAfternoon = false;
                                        _selectedSign = MyanmarSign.wed;
                                      });
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _SegmentButton(
                                    label: 'ညနေပိုင်း (ရာဟု)',
                                    selected: _isWednesdayAfternoon,
                                    onTap: () {
                                      setState(() {
                                        _isWednesdayAfternoon = true;
                                        _selectedSign = MyanmarSign.rahu;
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: MyanmarSign.values.map((sign) {
                              final selected = sign == _selectedSign;
                              return ChoiceChip(
                                label: Text(sign.nameMm),
                                selected: selected,
                                onSelected: (_) {
                                  setState(() {
                                    _selectedSign = sign;
                                    if (sign == MyanmarSign.rahu) {
                                      _isWednesdayAfternoon = true;
                                    } else if (sign == MyanmarSign.wed) {
                                      _isWednesdayAfternoon = false;
                                    }
                                  });
                                },
                                selectedColor: ShweYatColors.tealDeep,
                                labelStyle: TextStyle(
                                  fontSize: 12.5,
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
                                showCheckmark: false,
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Step 2: City / Country selector
                    _SectionCard(
                      stepLabel: 'အဆင့် ၂',
                      title: 'လက်ရှိနေထိုင်ရာ မြို့ / နိုင်ငံ',
                      subtitle:
                          'ပြည်ပရောက် မြန်မာများအတွက် မြန်မာစံတော်ချိန် (MMT) နှင့် သက်ဆိုင်ရာနိုင်ငံ ရုံးပိတ်ရက်များ တွဲဖက်ပြပေးပါမည်။',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            onTap: _openWorldwideCityPicker,
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF223030)
                                    : ShweYatColors.cream,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: ShweYatColors.tealDeep
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.public_rounded,
                                    size: 19,
                                    color: isDark
                                        ? ShweYatColors.goldMuted
                                        : ShweYatColors.tealDeep,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      '${_selectedCity.nameMm} (${_selectedCity.countryCode}) • အခြားမြို့ ရှာမည်',
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.search_rounded,
                                    size: 18,
                                    color: theme.textTheme.bodySmall?.color,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: CityPreset.presets.map((city) {
                              final selected = city.id == _selectedCity.id;
                              return ChoiceChip(
                                label:
                                    Text('${city.nameMm} (${city.countryCode})'),
                                selected: selected,
                                onSelected: (_) {
                                  setState(() {
                                    _selectedCity = city;
                                  });
                                },
                                selectedColor: ShweYatColors.tealDeep,
                                labelStyle: TextStyle(
                                  fontSize: 12.5,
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
                                showCheckmark: false,
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom CTA
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submit,
                  child: Text(
                    widget.isEditing ? 'သိမ်းဆည်းမည်' : 'စတင်အသုံးပြုမည်',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.stepLabel,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String stepLabel;
  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: isDark
                    ? ShweYatColors.goldMuted.withValues(alpha: 0.18)
                    : ShweYatColors.goldSoft,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                stepLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? ShweYatColors.goldMuted
                      : ShweYatColors.tealDark,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? ShweYatColors.tealDeep
              : (isDark ? const Color(0xFF223030) : ShweYatColors.cream),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? ShweYatColors.tealDeep
                : (isDark
                    ? ShweYatColors.borderDark
                    : ShweYatColors.borderLight),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: selected
                ? Colors.white
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
