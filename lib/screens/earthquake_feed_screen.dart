import 'package:material_ui/material_ui.dart';
import '../core/myanmar_calendar/myanmar_date.dart';
import '../models/earthquake_event.dart';
import '../services/earthquake_service.dart';
import '../theme/app_theme.dart';

/// Full Myanmar Region Earthquake Feed screen (USGS GeoJSON + offline cache +
/// pull-to-refresh + collapsible Burmese Safety Tips).
class EarthquakeFeedScreen extends StatefulWidget {
  const EarthquakeFeedScreen({
    super.key,
    required this.earthquakeService,
    this.initialSnapshot,
    this.initialOfflineFallback = false,
    this.onSnapshotUpdated,
  });

  final EarthquakeService earthquakeService;
  final EarthquakeFeedSnapshot? initialSnapshot;
  final bool initialOfflineFallback;
  final ValueChanged<EarthquakeFetchResult>? onSnapshotUpdated;

  @override
  State<EarthquakeFeedScreen> createState() => _EarthquakeFeedScreenState();
}

class _EarthquakeFeedScreenState extends State<EarthquakeFeedScreen> {
  EarthquakeFeedSnapshot? _snapshot;
  bool _loading = false;
  bool _offlineFallback = false;

  @override
  void initState() {
    super.initState();
    _snapshot = widget.initialSnapshot;
    _offlineFallback = widget.initialOfflineFallback;
    if (_snapshot == null) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    if (_loading) return;
    setState(() => _loading = true);
    final result = await widget.earthquakeService.fetchRecentQuakes();
    if (!mounted) return;
    setState(() {
      _snapshot = result.snapshot;
      _offlineFallback = result.isOfflineFallback;
      _loading = false;
    });
    widget.onSnapshotUpdated?.call(result);
  }

  static Color _magnitudeColor(double mag) {
    if (mag >= 5.0) return const Color(0xFFDC2626); // Red
    if (mag >= 4.0) return const Color(0xFFD97706); // Amber
    return ShweYatColors.tealDeep; // Teal / Green
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final events = _snapshot?.events ?? const <EarthquakeEvent>[];

    return Scaffold(
      appBar: AppBar(
        title: const Text('ငလျင်သတင်း • မြန်မာပြည်အနီး'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _refresh,
            tooltip: 'ပြန်လည်စစ်ဆေးမည်',
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: ShweYatColors.tealDeep,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // Source & Last Updated row
            Row(
              children: [
                Expanded(
                  child: Text(
                    _snapshot != null
                        ? (_offlineFallback
                            ? 'Offline Cache • နောက်ဆုံးအချိန် ${_snapshot!.lastUpdatedLabelMm}'
                            : 'USGS အချက်အလက် • နောက်ဆုံးအချိန် ${_snapshot!.lastUpdatedLabelMm}')
                        : 'USGS (M 3.0+ • မြန်မာပြည်အနီး)',
                    style: theme.textTheme.labelSmall,
                  ),
                ),
                Text(
                  '${MyanmarDate.toMyanmarDigits(events.length)} ကြိမ်',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: isDark
                        ? ShweYatColors.goldMuted
                        : ShweYatColors.tealDeep,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Collapsible Burmese Earthquake Safety Tips Card
            Card(
              clipBehavior: Clip.antiAlias,
              child: Theme(
                data: theme.copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  leading: Icon(
                    Icons.health_and_safety_outlined,
                    color: isDark
                        ? ShweYatColors.goldMuted
                        : ShweYatColors.tealDeep,
                  ),
                  title: const Text(
                    'ငလျင်လှုပ်ပါက လိုက်နာရန် အချက်များ',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  children: const [
                    _SafetyTipRow(
                      text:
                          '၁။ စိတ်အေးအေးထား၍ ခိုင်ခံ့သော စားပွဲအောက်တွင် ဝပ်ချ၊ အကာအကွယ်ယူ၊ ခိုင်ခိုင်ကိုင်ထားပါ (Drop, Cover, Hold On)။',
                    ),
                    SizedBox(height: 6),
                    _SafetyTipRow(
                      text:
                          '၂။ မှန်ပြတင်းပေါက်၊ ဗီရိုကြီးများနှင့် ပြုတ်ကျနိုင်သော ပစ္စည်းများမှ ဝေးရာတွင် နေပါ။ ဓာတ်လှေကား မသုံးပါနှင့်။',
                    ),
                    SizedBox(height: 6),
                    _SafetyTipRow(
                      text:
                          '၃။ ငလျင်ငြိမ်သွားပြီးမှသာ ကွင်းပြင်ကျယ်ရာသို့ သတိထားထွက်ခွာပါ။ နောက်ဆက်တွဲငလျင် (Aftershocks) ကို သတိပြုပါ။',
                    ),
                    SizedBox(height: 6),
                    _SafetyTipRow(
                      text:
                          '၄။ မီးခလုတ်နှင့် ဂက်စ်အိုးများကို စစ်ဆေးပိတ်ထားပြီး အရေးပေါ်ရေ၊ ဓာတ်မီးနှင့် ဖုန်းအားသွင်းစက် အဆင်သင့်ထားပါ။',
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            if (events.isEmpty && !_loading)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      Icon(
                        Icons.public_off_rounded,
                        size: 32,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'လတ်တလော ငလျင်မှတ်တမ်း မရရှိသေးပါ',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'အင်တာနက်ချိတ်ဆက်မှု စစ်ဆေးပြီး အောက်သို့ဆွဲချ၍ ပြန်လည်စစ်ဆေးနိုင်ပါသည်။',
                        style: theme.textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _refresh,
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('ထပ်မံစစ်ဆေးမည်'),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...events.map((quake) {
                final magColor = _magnitudeColor(quake.magnitude);
                final nearest = quake.nearestMyanmarCity;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: magColor.withValues(
                                alpha: isDark ? 0.22 : 0.12,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: magColor.withValues(alpha: 0.55),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  quake.magnitude.toStringAsFixed(1),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: magColor,
                                    height: 1.1,
                                  ),
                                ),
                                Text(
                                  'M',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: magColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${nearest.cityNameMm}မြို့အနီး • ${MyanmarDate.toMyanmarDigits(nearest.distanceKm)} ကီလိုမီတာ',
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  quake.place,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall,
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 4,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.schedule_rounded,
                                          size: 13,
                                          color:
                                              theme.textTheme.bodySmall?.color,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          quake.relativeTimeMm(),
                                          style: theme.textTheme.labelSmall,
                                        ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.vertical_align_bottom_rounded,
                                          size: 13,
                                          color:
                                              theme.textTheme.bodySmall?.color,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          'အနက် ${quake.depthKm.toStringAsFixed(1)} km',
                                          style: theme.textTheme.labelSmall,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _SafetyTipRow extends StatelessWidget {
  const _SafetyTipRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurface,
              height: 1.5,
            ),
      ),
    );
  }
}
