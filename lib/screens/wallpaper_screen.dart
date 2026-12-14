import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/user_profile.dart';
import '../services/ad_service.dart';
import '../theme/app_theme.dart';
import '../widgets/baydin/export.dart';

class WallpaperScreen extends StatefulWidget {
  const WallpaperScreen(this.sign, this.ads, {super.key});
  final MyanmarSign sign;
  final AdService ads;
  @override
  State<WallpaperScreen> createState() => _WallpaperScreenState();
}

class _WallpaperScreenState extends State<WallpaperScreen> {
  final _key = GlobalKey();
  int _style = 0;
  bool _busy = false;
  final _unlocked = <int>{};
  static const styles = [
    ('Deep Teal Gold', ShweYatColors.tealDeep),
    ('Midnight Lacquer', ShweYatColors.inkDark),
    ('Warm Ivory Gold', ShweYatColors.cream),
  ];
  static const days = [
    ('ဂဠုန်', Color(0xffd57857), 'ရဲရင့်ခြင်းနဲ့ နေ့သစ်ကို ကြိုနိုင်ပါစေ'),
    ('ကျား', Color(0xffe5c97e), 'စိတ်အေးချမ်းပြီး အပြုံးလှပါစေ'),
    ('ခြင်္သေ့', Color(0xffef9cac), 'သတ္တိနဲ့ မေတ္တာ တွဲဖက်နိုင်ပါစေ'),
    ('ဆင်စွယ်ရှိ', Color(0xff74b893), 'ပညာနဲ့ ပြည့်ဝပါစေ'),
    ('ဆင်စွယ်မဲ့', Color(0xffa4a4ce), 'အခက်အခဲကြား စိတ်တည်ငြိမ်ပါစေ'),
    ('ကြွက်', Color(0xffebaa62), 'ကောင်းသောအကြံ ပေါ်ထွန်းပါစေ'),
    ('ပူး', Color(0xff8fc6dc), 'ချစ်ခြင်းမေတ္တာ ပွားများပါစေ'),
    ('နဂါး', Color(0xffaf8cbb), 'ခွန်အားနဲ့ ဇွဲသတ္တိ ပြည့်ပါစေ'),
  ];
  Future<void> _export() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!_unlocked.contains(_style) && !await unlock(context, widget.ads)) return;
      if (!mounted) return;
      _unlocked.add(_style);
      await exportPng(context, _key);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (animal, accent, blessing) = days[widget.sign.index];
    final ink = _style == 2 ? ShweYatColors.tealDeep : ShweYatColors.cream;
    return Scaffold(
      appBar: AppBar(title: const Text('ကံပွင့် Wallpaper')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SizedBox(
              height: MediaQuery.sizeOf(context).height * .5,
              child: FittedBox(
                child: RepaintBoundary(
                  key: _key,
                  child: MediaQuery.withNoTextScaling(
                    child: CustomPaint(
                      painter: _Lotus(styles[_style].$2, accent),
                      child: SizedBox(
                        width: 360,
                        height: 640,
                        child: DefaultTextStyle(
                          style: Theme.of(context).textTheme.titleMedium!
                              .copyWith(color: ink),
                          child: Column(
                            children: [
                              const SizedBox(height: 421),
                              Text(
                                '${widget.sign.nameMm} • $animal',
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(blessing, textAlign: TextAlign.center),
                              const Spacer(),
                              const Text(
                                'Shwe Yat',
                                style: TextStyle(fontSize: 13),
                              ),
                              const SizedBox(height: 42),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              children: [
                for (int i = 0; i < styles.length; i++)
                  ChoiceChip(
                    label: Text(styles[i].$1),
                    selected: _style == i,
                    onSelected: _busy
                        ? null
                        : (_) => setState(() => _style = i),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                _unlocked.contains(_style)
                    ? 'HD 1080 × 1920 • ထပ်မံ မျှဝေနိုင်ပါပြီ'
                    : 'ကြော်ငြာတစ်ခု ကြည့်ပြီး ရွေးထားတဲ့ HD ပုံကို ရယူပါ။',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            FilledButton.icon(
              onPressed: _busy ? null : _export,
              icon: const Icon(Icons.ios_share),
              label: const Text('သိမ်းမယ် / မျှဝေမယ်'),
            ),
            const Disclaimer(),
          ],
        ),
      ),
    );
  }
}

class _Lotus extends CustomPainter {
  const _Lotus(this.base, this.accent);
  final Color base, accent;
  @override
  void paint(Canvas c, Size size) {
    final rect = Offset.zero & size;
    c.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -.16),
          radius: .92,
          colors: [Color.lerp(base, accent, .45)!, base],
        ).createShader(rect),
    );
    final pen = Paint()
      ..color = ShweYatColors.goldMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = .85;
    c.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(15), const Radius.circular(24)),
      pen,
    );
    c.translate(180, 270);
    for (final radius in [34.0, 106.0, 112.0, 135.0]) {
      c.drawCircle(Offset.zero, radius, pen);
    }
    final petal = Path()
      ..moveTo(0, -16)
      ..cubicTo(-44, -47, -9, -80, 0, -104)
      ..cubicTo(9, -80, 44, -47, 0, -16)
      ..close();
    for (int i = 0; i < 48; i++) {
      c.rotate(math.pi / 24);
      c.drawLine(const Offset(0, -115), Offset(0, i.isEven ? -122 : -128), pen);
      if (i % 4 == 0) {
        c.drawPath(petal, Paint()..color = accent.withValues(alpha: .23));
        c.drawPath(petal, pen);
        c.drawCircle(const Offset(0, -135), 4, Paint()..color = accent);
      }
    }
    c.drawCircle(Offset.zero, 13, Paint()..color = ShweYatColors.goldMuted);
  }

  @override
  bool shouldRepaint(_Lotus old) => old.base != base || old.accent != accent;
}
