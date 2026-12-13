import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Isolated live Myanmar Time (MMT, UTC+6:30) clock strip that updates once per
/// minute so HomeScreen never triggers full-screen periodic rebuilds.
class MmtClockWidget extends StatefulWidget {
  const MmtClockWidget({super.key});

  @override
  State<MmtClockWidget> createState() => _MmtClockWidgetState();
}

class _MmtClockWidgetState extends State<MmtClockWidget> {
  late DateTime _nowUtc;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _nowUtc = DateTime.now().toUtc();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() => _nowUtc = DateTime.now().toUtc());
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formattedMmtTime() {
    final mmt = _nowUtc.add(const Duration(hours: 6, minutes: 30));
    final hour24 = mmt.hour;
    final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = mmt.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    return '${hour12.toString().padLeft(2, '0')}:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.schedule_rounded,
                size: 15,
                color: ShweYatColors.goldSoft.withValues(alpha: 0.9),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'မြန်မာစံတော်ချိန် (MMT)',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: ShweYatColors.goldSoft.withValues(alpha: 0.92),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            _formattedMmtTime(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
