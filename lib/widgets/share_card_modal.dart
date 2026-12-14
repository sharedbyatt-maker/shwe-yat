import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/myanmar_calendar/myanmar_calendar_engine.dart';
import '../models/daily_horoscope.dart';
import '../services/analytics_service.dart';
import 'brand_emblem.dart';
import '../theme/app_theme.dart';

/// 4:5 Horoscope Share Card preview modal matching `docs/ui_prototype.html`.
/// Captures crisp PNG via `RepaintBoundary(pixelRatio: 3.0)` and shares via
/// native share sheet (`share_plus`), plus 1-tap text copy.
class ShareCardModal extends StatefulWidget {
  const ShareCardModal({
    super.key,
    required this.horoscope,
    this.analytics,
  });

  final DailyHoroscope horoscope;
  final AnalyticsService? analytics;

  static Future<void> show(
    BuildContext context, {
    required DailyHoroscope horoscope,
    AnalyticsService? analytics,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (_) => ShareCardModal(
        horoscope: horoscope,
        analytics: analytics,
      ),
    );
  }

  @override
  State<ShareCardModal> createState() => _ShareCardModalState();
}

class _ShareCardModalState extends State<ShareCardModal> {
  final GlobalKey _repaintKey = GlobalKey();
  bool _isSharing = false;

  String get _myanmarDateShort {
    final mm = MyanmarCalendarEngine.fromGregorian(widget.horoscope.date);
    return '${mm.yearMm} • ${mm.monthNameMm}${mm.shortLunarLabelMm}';
  }

  String get _myanmarDateFull {
    final mm = MyanmarCalendarEngine.fromGregorian(widget.horoscope.date);
    return '${mm.yearMm} ခုနှစ် • ${mm.fullLunarLabelMm}';
  }

  Future<void> _copyText() async {
    final text = widget.horoscope.buildShareText(
      myanmarDateLabel: _myanmarDateFull,
    );
    await Clipboard.setData(ClipboardData(text: text));
    await widget.analytics?.logShareCardExported(
      signId: widget.horoscope.sign.id,
      method: 'text',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('ဟောစာတမ်း စာသား ကူးပြီးပါပြီ'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _captureAndSharePng() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);

    try {
      final boundary = _repaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Share card boundary not ready');
      }

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Failed to encode PNG bytes');
      }

      final pngBytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final d = widget.horoscope.date;
      final fileName =
          'shwe_yat_${widget.horoscope.sign.id}_${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}.png';
      final file = File('${tempDir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(pngBytes, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path, mimeType: 'image/png')],
          text: widget.horoscope.buildShareText(
            myanmarDateLabel: _myanmarDateFull,
          ),
        ),
      );
      await widget.analytics?.logShareCardExported(
        signId: widget.horoscope.sign.id,
        method: 'png',
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ပုံထုတ်ယူရာတွင် အခက်အခဲရှိပါသည် — ထပ်မံကြိုးစားပါ'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSharing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final h = widget.horoscope;

    return Dialog(
      backgroundColor: isDark ? ShweYatColors.cardDark : ShweYatColors.cardLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Modal Header
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Share Card နမူနာ (4:5)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // 4:5 Visual Share Card captured as PNG
              RepaintBoundary(
                key: _repaintKey,
                child: AspectRatio(
                  aspectRatio: 4 / 5,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      children: [
                        // Deep Teal gradient matching docs/ui_prototype.html
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: <Color>[
                                ShweYatColors.tealDeep,
                                Color(0xFF0C4B4B),
                                Color(0xFF082E2E),
                              ],
                            ),
                          ),
                        ),
                        // Subtle Muted Gold corner glows
                        Positioned(
                          right: -36,
                          top: -36,
                          child: Container(
                            width: 130,
                            height: 130,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: ShweYatColors.goldMuted
                                  .withValues(alpha: 0.18),
                            ),
                          ),
                        ),
                        Positioned(
                          left: -40,
                          bottom: -40,
                          child: Container(
                            width: 145,
                            height: 145,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: ShweYatColors.goldMuted
                                  .withValues(alpha: 0.14),
                            ),
                          ),
                        ),

                        // Card Content
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Top Row: Sign Badge + Myanmar Date
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      h.sign.fullNameMm,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _myanmarDateShort,
                                      textAlign: TextAlign.right,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: ShweYatColors.goldSoft,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const Spacer(),

                              // Middle Quote Section
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'ယနေ့ ဟောစာတမ်း',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: ShweYatColors.goldMuted,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                  Row(
                                    children: List<Widget>.generate(5, (i) {
                                      final filled = i < h.starRating;
                                      return Icon(
                                        Icons.star_rounded,
                                        size: 14,
                                        color: filled
                                            ? ShweYatColors.goldMuted
                                            : ShweYatColors.goldMuted
                                                .withValues(alpha: 0.28),
                                      );
                                    }),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                h.summary,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFFFAFAF9),
                                  height: 1.6,
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Lucky Color Chip
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 15,
                                      height: 15,
                                      decoration: BoxDecoration(
                                        color: h.luckyColor,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'ကံကောင်းအရောင်: ${h.luckyColorNameMm}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const Spacer(),

                              // Footer Brand Line
                              Container(
                                padding: const EdgeInsets.only(top: 12),
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.16),
                                    ),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    BrandEmblem(18),
                                    SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        'Shwe Yat App',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      'Play Store တွင် ဒေါင်းလုဒ်လုပ်ပါ',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        color: ShweYatColors.goldSoft,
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
                ),
              ),

              const SizedBox(height: 14),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _copyText,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text(
                        'စာသားကူးမည်',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _isSharing ? null : _captureAndSharePng,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: _isSharing
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.share_rounded, size: 16),
                      label: Text(
                        _isSharing ? 'ပြင်ဆင်နေ...' : 'ပုံသိမ်း / Share',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
