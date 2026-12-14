import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/ad_service.dart';
import '../services/baydin_store.dart';
import '../theme/app_theme.dart';
import '../widgets/baydin/export.dart';

class FortuneScreen extends StatefulWidget {
  const FortuneScreen(this.profile, this.store, this.ads, {super.key});
  final String profile;
  final BaydinStore store;
  final AdService ads;
  @override
  State<FortuneScreen> createState() => _FortuneScreenState();
}

class _FortuneScreenState extends State<FortuneScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  late final _sticks = loadReadings(DefaultAssetBundle.of(context), 'fortune_sticks');
  bool _busy = false;
  bool _drawing = false;
  int? get _today => widget.store.drawn(widget.profile, DateTime.now());
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _motion.dispose();
    super.dispose();
  }

  Future<void> _draw() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final extra = _today != null;
      if (extra && !await unlock(context, widget.ads)) return;
      if (!mounted) return;
      await widget.store.draw(widget.profile, DateTime.now(), rewarded: extra);
      if (!mounted) return;
      setState(() => _drawing = true);
      HapticFeedback.mediumImpact();
      await _motion.forward(from: 0).orCancel;
      widget.ads.completedAction();
    } on TickerCanceled {
      return;
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ဒီနေ့ရဲ့ ကံတုတ်ကို သိမ်းမရသေးပါ။')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _drawing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ကံတုတ်ဆွဲ')),
    body: SafeArea(
      child: FutureBuilder<List<Entry>>(
        future: _sticks,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('ကံတုတ်များ ဖတ်မရသေးပါ။'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final index = _today;
          final row = index == null || _drawing ? null : snapshot.data![index];
          final theme = Theme.of(context);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: CustomPaint(
                  size: const Size(180, 208),
                  painter: _Bamboo(_motion),
                ),
              ),
              FilledButton.icon(
                onPressed: _busy ? null : _draw,
                icon: Icon(
                  index == null || _drawing
                      ? Icons.auto_awesome
                      : Icons.play_circle_outline,
                ),
                label: Text(
                  _drawing
                      ? 'ကံတုတ် ဆွဲနေပါတယ်…'
                      : index == null
                      ? 'ယနေ့ အခမဲ့ ကံတုတ်ဆွဲမယ်'
                      : 'ကြော်ငြာကြည့်ပြီး နောက်တစ်ချောင်း ဆွဲမယ်',
                ),
              ),
              if (row != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ကံတုတ် ${row['number_mm']} • ${row['grade']}',
                          style: theme.textTheme.labelLarge,
                        ),
                        Text(row['title'], style: theme.textTheme.titleLarge),
                        Text(row['verse'], style: theme.textTheme.titleMedium),
                        const Divider(),
                        for (final (label, key) in [
                          ('အနှစ်ချုပ်', 'summary'),
                          ('အလုပ်', 'work'),
                          ('အချစ်', 'love'),
                          ('ငွေ', 'money'),
                          ('အကြံပြုချက်', 'advice'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Text('$label • ${row[key]}'),
                          ),
                        ReadingShare(
                          'ကံတုတ် ${row['number_mm']} • ${row['title']}',
                          [
                            row['grade'],
                            row['verse'],
                            row['summary'],
                            row['work'],
                            row['love'],
                            row['money'],
                            row['advice'],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const Disclaimer(),
            ],
          );
        },
      ),
    ),
  );
}

class _Bamboo extends CustomPainter {
  _Bamboo(this.motion) : super(repaint: motion);
  final Animation<double> motion;
  @override
  void paint(Canvas canvas, Size size) {
    final t = motion.value;
    canvas.translate(90, 190);
    canvas.rotate(math.sin(t * math.pi * 10) * .17 * (1 - t));
    final paint = Paint();
    for (int i = -4; i <= 4; i++) {
      canvas.save();
      canvas.rotate(i * .077);
      final rise = i == 0
          ? Curves.easeOutCubic.transform(((t - .45) / .55).clamp(0.0, 1.0)) *
                46
          : 0.0;
      canvas.translate(i * 3.0, -140 + i.abs() * 3 - rise);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-5, 0, 10, 115),
          const Radius.circular(4),
        ),
        paint
          ..color = i.isEven
              ? ShweYatColors.goldMuted
              : const Color(0xffbe8231),
      );
      canvas.drawRect(
        const Rect.fromLTWH(-5, 7, 10, 5),
        paint..color = ShweYatColors.tealDark,
      );
      canvas.restore();
    }
    const body = Rect.fromLTWH(-43, -94, 86, 98);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(12)),
      Paint()
        ..shader = const LinearGradient(
          colors: [
            ShweYatColors.tealDark,
            ShweYatColors.tealDeep,
            ShweYatColors.tealDark,
          ],
        ).createShader(body),
    );
    paint
      ..color = ShweYatColors.goldMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final y in [-85.0, -6.0]) {
      canvas.drawLine(Offset(-43, y), Offset(43, y), paint);
    }
    canvas.translate(0, -46);
    for (int i = 0; i < 8; i++) {
      canvas.rotate(math.pi / 4);
      canvas.drawOval(const Rect.fromLTWH(-6, -24, 12, 24), paint);
    }
  }

  @override
  bool shouldRepaint(_Bamboo old) => old.motion != motion;
}
