import '../../services/analytics_service.dart';

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/ad_service.dart';
import '../../theme/app_theme.dart';
import '../brand_emblem.dart';

const guidance = 'ဖျော်ဖြေရေးနှင့် အကြံပြုချက်အတွက်သာ ဖြစ်ပါသည်';

class Disclaimer extends StatelessWidget {
  const Disclaimer({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(
      guidance,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.labelSmall,
    ),
  );
}

Future<bool> unlock(BuildContext context, AdService ads) async {
  final outcome = await ads.reward();
  if (!context.mounted) return false;
  if (outcome == RewardedAdOutcome.unlocked) return true;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        outcome == RewardedAdOutcome.unavailable
            ? 'လောလောဆယ် ကြော်ငြာ မရနိုင်သေးပါ။ နောက်မှ ပြန်စမ်းကြည့်ပါနော်။'
            : 'ကြော်ငြာကို အဆုံးထိကြည့်မှ ဖွင့်နိုင်ပါမယ်။',
      ),
    ),
  );
  return false;
}

Future<void> exportPng(BuildContext context, GlobalKey boundaryKey) async {
  try {
    await WidgetsBinding.instance.endOfFrame;
    if (!context.mounted) return;
    final boundary =
        boundaryKey.currentContext!.findRenderObject()!
            as RenderRepaintBoundary;
    final bounds = boundary.localToGlobal(Offset.zero) & boundary.size;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (bytes == null) throw StateError('PNG');
    final folder = await getTemporaryDirectory();
    final file = File(
      '${folder.path}/shwe_yat_${DateTime.now().microsecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(bytes.buffer.asUint8List());
    await LocalAnalyticsService().logEvent('share_card_exported');
    if (context.mounted) {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          sharePositionOrigin: bounds,
        ),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ပုံကို မျှဝေမရသေးပါ။ ထပ်စမ်းကြည့်ပါ။')),
      );
    }
  }
}

class ReadingShare extends StatelessWidget {
  const ReadingShare(this.title, this.lines, {super.key});
  final String title;
  final List<String> lines;
  @override
  Widget build(BuildContext context) => TextButton.icon(
    icon: const Icon(Icons.ios_share, size: 18),
    label: const Text('မျှဝေမယ်'),
    onPressed: () {
      final key = GlobalKey();
      showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: RepaintBoundary(
                      key: key,
                      child: MediaQuery.withNoTextScaling(
                        child: Container(
                          width: 360,
                          height: 450,
                          padding: const EdgeInsets.all(12),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                ShweYatColors.tealDeep,
                                ShweYatColors.inkDark,
                              ],
                            ),
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: ShweYatColors.goldMuted,
                              ),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: DefaultTextStyle(
                                style: Theme.of(context).textTheme.bodyMedium!
                                    .copyWith(color: Colors.white, height: 1.7),
                                textAlign: TextAlign.center,
                                child: Column(
                                  children: [
                                    const BrandEmblem(44),
                                    const SizedBox(height: 8),
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: ShweYatColors.goldSoft,
                                        fontSize: 18,
                                      ),
                                    ),
                                    Expanded(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: SizedBox(
                                          width: 300,
                                          child: Column(
                                            children: [
                                              for (final line in lines)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        vertical: 5,
                                                      ),
                                                  child: Text(line),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const Text(
                                      'Shwe Yat  •  $guidance',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: ShweYatColors.goldSoft,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: () => exportPng(context, key),
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('ပုံမျှဝေမယ်'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
