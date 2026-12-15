import 'diagnostics_screen.dart';
import 'reminder_screen.dart';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/user_profile.dart';
import '../services/holiday_service.dart';
import '../theme/app_theme.dart';
import '../widgets/city_picker_sheet.dart';
import 'onboarding_screen.dart';

/// Settings Screen:
/// - Toggle Daily Morning Horoscope reminder + pick time (default 7:00 AM)
/// - Toggle Eve-of-Sabbath / Full Moon reminder (6:00 PM)
/// - Toggle Sunday 7:00 PM Weekly Horoscope reminder
/// - Edit Birth Date (နေ့နံ) & Change City / Country (Worldwide)
/// - Toggle Residence-Country Holidays
/// - Switch Light / Dark / System Theme
/// - About, Mandatory Disclaimer, Privacy Policy (`url_launcher`), & Clear Local Data
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.profile,
    required this.holidayService,
    required this.onUpdateProfile,
    required this.onRequestNotificationPermission,
    required this.onClearLocalData,
    this.isPrivacyOptionsRequired = false,
    this.onShowPrivacyOptions,
  });

  final UserProfile profile;
  final HolidayService holidayService;
  final ValueChanged<UserProfile> onUpdateProfile;
  final Future<void> Function() onRequestNotificationPermission;
  final Future<void> Function() onClearLocalData;
  final bool isPrivacyOptionsRequired;
  final Future<void> Function()? onShowPrivacyOptions;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const String _privacyPolicyUrl =
      'https://shwe-yat.sharedbyatt.workers.dev/privacy-policy';

  late UserProfile _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
  }

  void _update(UserProfile updated) {
    setState(() => _profile = updated);
    widget.onUpdateProfile(updated);
  }

  String _formatTime(int hour, int minute) {
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$h12:$m $period';
  }

  Future<void> _pickMorningTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _profile.morningReminderHour,
        minute: _profile.morningReminderMinute,
      ),
      helpText: 'မနက်ခင်း သတိပေးချိန် ရွေးချယ်ပါ',
      cancelText: 'မလုပ်တော့ပါ',
      confirmText: 'ရွေးမည်',
    );
    if (picked == null) return;
    _update(
      _profile.copyWith(
        morningReminderHour: picked.hour,
        morningReminderMinute: picked.minute,
      ),
    );
  }

  Future<void> _openCityPicker() async {
    final picked = await CityPickerSheet.show(
      context,
      selectedCity: _profile.city,
    );
    if (picked != null) {
      _update(_profile.copyWith(city: picked));
    }
  }

  Future<void> _openBirthDateEditor() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => OnboardingScreen(
          initialProfile: _profile,
          isEditing: true,
          onComplete: (updated) {
            _update(updated);
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  Future<void> _openPrivacyPolicy() async {
    final uri = Uri.parse(_privacyPolicyUrl);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (launched) return;
    } catch (_) {
      // Fall back to copying URL below if no browser handler is available.
    }
    await Clipboard.setData(const ClipboardData(text: _privacyPolicyUrl));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Privacy Policy လင့်ခ် ကူးပြီးပါပြီ'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _confirmClearLocalData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('ကိုယ်ရေးအချက်အလက် ဖျက်မည်'),
        content: const Text(
          'သိမ်းဆည်းထားသော မွေးနေ့၊ မြို့၊ အိမ်မက်မှတ်တမ်းနှင့် ဆက်တင်အားလုံးကို ဖျက်ပြီး အစမှ ပြန်စတင်ပါမည်။ သေချာပါသလား?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('မလုပ်တော့ပါ'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: ShweYatColors.rose,
              foregroundColor: Colors.white,
            ),
            child: const Text('ဖျက်မည်'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.onClearLocalData();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('အချက်အလက်အားလုံး ဖျက်မရသေးပါ။ ထပ်စမ်းကြည့်ပါ။'),
        ),
      );
      return;
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark
        ? ShweYatColors.goldMuted
        : ShweYatColors.tealDeep;
    final hasResidenceHolidays = widget.holidayService.hasCountryData(
      _profile.city.countryCode,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('ဆက်တင်များ')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Section 1: Notifications
          const _SectionLabel(title: 'သတိပေးချက်များ (Local Timezone)'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: _profile.dailyHoroscopeReminder,
                  activeThumbColor: accentColor,
                  title: const Text(
                    'မနက်ခင်း နေ့စဉ်အကျဉ်းချုပ်',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'မနက် ${_formatTime(_profile.morningReminderHour, _profile.morningReminderMinute)} တွင် အသိပေးမည်',
                    style: theme.textTheme.bodySmall,
                  ),
                  onChanged: (enabled) async {
                    if (enabled) {
                      await widget.onRequestNotificationPermission();
                    }
                    _update(_profile.copyWith(dailyHoroscopeReminder: enabled));
                  },
                ),
                if (_profile.dailyHoroscopeReminder) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.schedule_rounded,
                      size: 20,
                      color: accentColor,
                    ),
                    title: const Text(
                      'သတိပေးချိန် ပြောင်းရန်',
                      style: TextStyle(fontSize: 13),
                    ),
                    trailing: Text(
                      _formatTime(
                        _profile.morningReminderHour,
                        _profile.morningReminderMinute,
                      ),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: accentColor,
                      ),
                    ),
                    onTap: _pickMorningTime,
                  ),
                ],
                const Divider(height: 1),
                SwitchListTile(
                  value: _profile.sabbathEveReminder,
                  activeThumbColor: accentColor,
                  title: const Text(
                    'ဥပုသ်နေ့ အကြို သတိပေးချက်',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'ဥပုသ်နေ့ / လပြည့်နေ့ မတိုင်မီ ညနေ ၆ နာရီ သို့မဟုတ် မွေးနေ့နှင့် ပေါင်းပို့မည်',
                    style: theme.textTheme.bodySmall,
                  ),
                  onChanged: (enabled) async {
                    if (enabled) {
                      await widget.onRequestNotificationPermission();
                    }
                    _update(_profile.copyWith(sabbathEveReminder: enabled));
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: _profile.weeklyHoroscopeReminder,
                  activeThumbColor: accentColor,
                  title: const Text(
                    'တစ်ပတ်စာ ဟောစာတမ်း သတိပေးချက်',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'တနင်္ဂနွေည ၇ နာရီ သို့မဟုတ် အခြားသတိပေးချက်နှင့် ပေါင်းပို့မည်',
                    style: theme.textTheme.bodySmall,
                  ),
                  onChanged: (enabled) async {
                    if (enabled) {
                      await widget.onRequestNotificationPermission();
                    }
                    _update(
                      _profile.copyWith(weeklyHoroscopeReminder: enabled),
                    );
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('မိုးရွာနိုင်ခြေ ၇၀% နှင့်အထက်'),
                  value: _profile.rainAlert,
                  onChanged: (enabled) async {
                    if (enabled) await widget.onRequestNotificationPermission();
                    if (mounted) _update(_profile.copyWith(rainAlert: enabled));
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('မွေးနေ့ဆုတောင်း'),
                  value: _profile.birthdayGreeting,
                  onChanged: (enabled) async {
                    if (enabled) await widget.onRequestNotificationPermission();
                    if (mounted) {
                      _update(_profile.copyWith(birthdayGreeting: enabled));
                    }
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('ကိုယ်ပိုင်သတိပေးချက်များ'),
                  value: _profile.personalReminders,
                  onChanged: (enabled) async {
                    if (enabled) await widget.onRequestNotificationPermission();
                    if (mounted) {
                      _update(_profile.copyWith(personalReminders: enabled));
                    }
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          if (ReminderScope.of(context) case final store?)
            Card(
              child: Column(
                children: [
                  const ListTile(
                    title: Text('သတိပေးချက်များ • JSON'),
                    subtitle: Text(
                      'မှတ်စုပါဝင်သော ဖိုင်ကို လုံခြုံစွာ သိမ်းပါ။',
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.file_download_outlined),
                    title: const Text('အရန်ဖိုင် သိမ်းမယ်'),
                    onTap: () => transferReminders(context, store, false),
                  ),
                  ListTile(
                    leading: const Icon(Icons.restore),
                    title: const Text('အရန်ဖိုင်မှ ပြန်ထည့်မယ်'),
                    onTap: () => transferReminders(context, store, true),
                  ),
                ],
              ),
            ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.monitor_heart_outlined),
              title: const Text('Diagnostics'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const DiagnosticsScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          // Section 2: Profile & Location
          const _SectionLabel(title: 'ကိုယ်ရေးအချက်အလက်နှင့် တည်နေရာ'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.auto_awesome,
                    size: 20,
                    color: accentColor,
                  ),
                  title: const Text(
                    'မွေးနေ့နှင့် နေ့နံ',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    _profile.sign.fullNameMm,
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _openBirthDateEditor,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.public_rounded,
                    size: 20,
                    color: accentColor,
                  ),
                  title: const Text(
                    'လက်ရှိမြို့ / နိုင်ငံ',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '${_profile.city.nameMm} (${_profile.city.countryNameMm})',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _openCityPicker,
                ),
                if (hasResidenceHolidays) ...[
                  const Divider(height: 1),
                  SwitchListTile(
                    value: _profile.showLocalHolidays,
                    activeThumbColor: accentColor,
                    title: Text(
                      '${_profile.city.countryNameMm} ရုံးပိတ်ရက် ပြမည်',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'ပြက္ခဒိန်တွင် မြန်မာရုံးပိတ်ရက်နှင့် တွဲဖက်ပြသမည်',
                      style: theme.textTheme.bodySmall,
                    ),
                    onChanged: (enabled) =>
                        _update(_profile.copyWith(showLocalHolidays: enabled)),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Section 3: Appearance (System / Light / Dark)
          const _SectionLabel(title: 'အသွင်အပြင် (Theme)'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<AppThemeMode>(
                  style: ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    padding: WidgetStateProperty.all(
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                    ),
                  ),
                  segments: const <ButtonSegment<AppThemeMode>>[
                    ButtonSegment<AppThemeMode>(
                      value: AppThemeMode.system,
                      label: Text(
                        'စနစ်',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12),
                      ),
                      icon: Icon(Icons.brightness_auto_outlined, size: 15),
                    ),
                    ButtonSegment<AppThemeMode>(
                      value: AppThemeMode.light,
                      label: Text(
                        'အလင်း',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12),
                      ),
                      icon: Icon(Icons.light_mode_outlined, size: 15),
                    ),
                    ButtonSegment<AppThemeMode>(
                      value: AppThemeMode.dark,
                      label: Text(
                        'အမှောင်',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12),
                      ),
                      icon: Icon(Icons.dark_mode_outlined, size: 15),
                    ),
                  ],
                  selected: <AppThemeMode>{_profile.themeMode},
                  onSelectionChanged: (selection) {
                    if (selection.isEmpty) return;
                    _update(_profile.copyWith(themeMode: selection.first));
                  },
                  showSelectedIcon: false,
                ),
              ),
            ),
          ),

          const SizedBox(height: 18),

          // Section 4: About, Mandatory Disclaimer, Privacy Policy & Clear Data
          const _SectionLabel(title: 'အကြောင်းအရာနှင့် ရှင်းလင်းချက်'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.info_outline_rounded,
                    size: 20,
                    color: accentColor,
                  ),
                  title: const Text(
                    'Shwe Yat',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    'ဗားရှင်း 1.1.0',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        size: 18,
                        color: accentColor,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'ဖျော်ဖြေရေးနှင့် အကြံပြုချက်အတွက်သာ ဖြစ်ပါသည်',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.privacy_tip_outlined,
                    size: 20,
                    color: accentColor,
                  ),
                  title: const Text(
                    'ကိုယ်ရေးလုံခြုံမှု မူဝါဒ (Privacy Policy)',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    _privacyPolicyUrl,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: _openPrivacyPolicy,
                ),
                if (widget.isPrivacyOptionsRequired &&
                    widget.onShowPrivacyOptions != null) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.tune_rounded,
                      size: 20,
                      color: accentColor,
                    ),
                    title: const Text(
                      'ကြော်ငြာနှင့် ကိုယ်ရေးလုံခြုံမှု ရွေးချယ်မှုများ',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      'Privacy / Ad Preferences (EU/UK)',
                      style: theme.textTheme.bodySmall,
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                    onTap: () => widget.onShowPrivacyOptions!(),
                  ),
                ],
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: ShweYatColors.rose,
                  ),
                  title: const Text(
                    'ကိုယ်ရေးအချက်အလက် ဖျက်မည်',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: ShweYatColors.rose,
                    ),
                  ),
                  subtitle: Text(
                    'စက်ထဲတွင် သိမ်းထားသော ဒေတာအားလုံးကို ရှင်းလင်းမည်',
                    style: theme.textTheme.bodySmall,
                  ),
                  onTap: _confirmClearLocalData,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelMedium
            ?.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}
