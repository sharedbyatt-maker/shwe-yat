import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/user_profile.dart';
import '../services/geocoding_service.dart';
import '../theme/app_theme.dart';

/// Worldwide City Picker bottom sheet:
/// - 1-tap quick-pick presets at the top (Yangon, Mandalay, Bangkok, Singapore,
///   Kuala Lumpur, Tokyo, Seoul, London)
/// - Live Open-Meteo Geocoding search for any city worldwide
class CityPickerSheet extends StatefulWidget {
  const CityPickerSheet({
    super.key,
    required this.selectedCity,
    this.geocodingService,
  });

  final CityPreset selectedCity;
  final GeocodingService? geocodingService;

  static Future<CityPreset?> show(
    BuildContext context, {
    required CityPreset selectedCity,
    GeocodingService? geocodingService,
  }) {
    return showModalBottomSheet<CityPreset>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CityPickerSheet(
        selectedCity: selectedCity,
        geocodingService: geocodingService,
      ),
    );
  }

  @override
  State<CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends State<CityPickerSheet> {
  late final GeocodingService _geocoding;
  final TextEditingController _controller = TextEditingController();
  Timer? _debounce;

  List<CityPreset> _results = const [];
  bool _loading = false;
  String? _errorText;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _geocoding = widget.geocodingService ?? GeocodingService();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String value) {
    setState(() {
      _query = value;
      _errorText = null;
    });
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.length < 2) {
      setState(() {
        _results = const [];
        _loading = false;
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 350), () {
      _runSearch(trimmed);
    });
  }

  Future<void> _runSearch(String query) async {
    setState(() {
      _loading = true;
      _errorText = null;
    });
    try {
      final hits = await _geocoding.searchCities(query);
      if (!mounted || _query.trim() != query) return;
      setState(() {
        _results = hits;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _errorText =
            'အင်တာနက်ချိတ်ဆက်မှု စစ်ဆေးပါ သို့မဟုတ် အပေါ်ပါ အမြန်ရွေးမြို့များမှ ရွေးချယ်ပါ။';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sheetBg = isDark ? ShweYatColors.inkDark : ShweYatColors.cream;
    final cardBg = isDark ? ShweYatColors.cardDark : ShweYatColors.cardLight;
    final borderColor =
        isDark ? ShweYatColors.borderDark : ShweYatColors.borderLight;

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.55,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: borderColor,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'မြို့ / နိုင်ငံ ရွေးချယ်ပါ',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'ကမ္ဘာတစ်ဝန်း မည်သည့်မြို့ကိုမဆို ရှာဖွေနိုင်သည် (Open-Meteo)',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  controller: _controller,
                  onChanged: _onQueryChanged,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (v) {
                    if (v.trim().length >= 2) _runSearch(v.trim());
                  },
                  decoration: InputDecoration(
                    hintText: 'မြို့အမည် ရှာပါ (ဥပမာ - Chiang Mai, Sydney, Dubai)',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            onPressed: () {
                              _controller.clear();
                              _onQueryChanged('');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: [
                    Text(
                      'အမြန်ရွေး မြို့များ',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CityPreset.presets.map((city) {
                        final selected = city.id == widget.selectedCity.id;
                        return ChoiceChip(
                          label: Text('${city.nameMm} (${city.countryCode})'),
                          selected: selected,
                          onSelected: (_) => Navigator.of(context).pop(city),
                          selectedColor: ShweYatColors.tealDeep,
                          showCheckmark: false,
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
                                : borderColor,
                          ),
                        );
                      }).toList(),
                    ),

                    if (_query.trim().length >= 2) ...[
                      const SizedBox(height: 18),
                      Text(
                        'ရှာဖွေမှု ရလဒ်များ',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_loading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: CircularProgressIndicator(
                              color: ShweYatColors.tealDeep,
                              strokeWidth: 2.5,
                            ),
                          ),
                        )
                      else if (_errorText != null)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            children: [
                              Text(
                                _errorText!,
                                style: theme.textTheme.bodySmall,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: () => _runSearch(_query.trim()),
                                icon: const Icon(Icons.refresh_rounded, size: 16),
                                label: const Text('ထပ်မံရှာဖွေမည်'),
                              ),
                            ],
                          ),
                        )
                      else if (_results.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: borderColor),
                          ),
                          child: Text(
                            '"$_query" နှင့် ကိုက်ညီသော မြို့ မတွေ့ပါ။ အင်္ဂလိပ်စာလုံးပေါင်းဖြင့် ရှာကြည့်ပါ။',
                            style: theme.textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        )
                      else
                        ..._results.map((city) {
                          final subtitleParts = <String>[
                            if (city.admin1 != null && city.admin1!.isNotEmpty)
                              city.admin1!,
                            city.countryNameMm,
                          ];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Material(
                              color: cardBg,
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                onTap: () => Navigator.of(context).pop(city),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: borderColor),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.location_on_outlined,
                                        size: 20,
                                        color: isDark
                                            ? ShweYatColors.goldMuted
                                            : ShweYatColors.tealDeep,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              city.nameMm,
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            Text(
                                              subtitleParts.join(' • '),
                                              style: theme.textTheme.bodySmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? const Color(0xFF263333)
                                              : ShweYatColors.cream,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          city.countryCode,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
