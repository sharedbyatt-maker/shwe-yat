import '../core/baydin/companion.dart';
import 'baydin/export.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/baydin/baydin_engine.dart';
import '../services/analytics_service.dart';
import 'brand_emblem.dart';
import '../theme/app_theme.dart';

/// 4:5 Day-Sign Compatibility Share Card modal (`RepaintBoundary` PNG + `share_plus`).
class CompatibilityShareCardModal extends StatefulWidget {
  const CompatibilityShareCardModal({
    super.key,
    required this.report,
    this.analytics,
  });

  final SignCompatibilityReport report;
  final AnalyticsService? analytics;

  static Future<void> show(
    BuildContext context, {
    required SignCompatibilityReport report,
    AnalyticsService? analytics,
  }) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (_) =>
          CompatibilityShareCardModal(report: report, analytics: analytics),
    );
  }

  @override
  State<CompatibilityShareCardModal> createState() =>
      _CompatibilityShareCardModalState();
}

class _CompatibilityShareCardModalState
    extends State<CompatibilityShareCardModal> {
  final GlobalKey _repaintKey = GlobalKey();
  bool _isSharing = false;

  String get _shareText {
    final r = widget.report;
    return 'Shwe Yat • နေ့နံ တွဲဖက်ဟောကိန်း\n'
        '${r.signA.nameMm} ♥ ${r.signB.nameMm} (${r.pairMnemonicMm})\n\n'
        'အချစ်ရေး: ${r.loveBadgeMm} (${r.loveScore}/5)\n'
        'စီးပွားဖက်: ${r.businessBadgeMm} (${r.businessScore}/5)\n'
        '${r.sharedAdviceMm}\n\n'
        'ရွှေရက် • $guidance';
  }

  Future<void> _copyText() async {
    await Clipboard.setData(ClipboardData(text: _shareText));
    await widget.analytics?.logShareCardExported(
      signId: '${widget.report.signA.id}_${widget.report.signB.id}',
      method: 'compatibility_text',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('တွဲဖက်ဟောကိန်း စာသား ကူးပြီးပါပြီ'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _captureAndSharePng() async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      final boundary =
          _repaintKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Share card boundary not ready');
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) {
        throw StateError('Failed to encode PNG bytes');
      }
      final pngBytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'shwe_yat_compat_${widget.report.signA.id}_${widget.report.signB.id}.png';
      final file = File('${tempDir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(pngBytes, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[XFile(file.path, mimeType: 'image/png')],
          text: _shareText,
        ),
      );
      await widget.analytics?.logShareCardExported(
        signId: '${widget.report.signA.id}_${widget.report.signB.id}',
        method: 'compatibility_png',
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
    final r = widget.report;

    return Dialog(
      backgroundColor: isDark
          ? ShweYatColors.cardDark
          : ShweYatColors.cardLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'တွဲဖက် Share Card (4:5)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // 4:5 Share Card PNG boundary
              FittedBox(
                child: RepaintBoundary(
                  key: _repaintKey,
                  child: MediaQuery.withNoTextScaling(
                    child: Container(
                      width: 360,
                      height: 450,
                      padding: const EdgeInsets.all(14),
                      color: ShweYatColors.tealDeep,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: ShweYatColors.goldMuted),
                        ),
                        padding: const EdgeInsets.all(16),
                        child: DefaultTextStyle(
                          style: theme.textTheme.bodyMedium!.copyWith(
                            color: Colors.white,
                            height: 1.55,
                          ),
                          textAlign: TextAlign.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              const BrandEmblem(44),
                              Text(
                                '${r.signA.nameMm}  ♥  ${r.signB.nameMm}',
                                style: const TextStyle(fontSize: 20),
                              ),
                              Text(
                                '${r.percent}%',
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 46,
                                  fontWeight: FontWeight.bold,
                                  color: ShweYatColors.goldSoft,
                                ),
                              ),
                              Text(r.loveBadgeMm),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: SizedBox(
                                    width: 290,
                                    child: Text(r.sharedAdviceMm),
                                  ),
                                ),
                              ),
                              const Text(
                                'ရွှေရက်  •  Shwe Yat',
                                style: TextStyle(color: ShweYatColors.goldSoft),
                              ),
                              const Text(
                                guidance,
                                style: TextStyle(fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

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
