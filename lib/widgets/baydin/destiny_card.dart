import 'package:material_ui/material_ui.dart';

import '../../core/baydin/destiny.dart';
import '../../core/myanmar_calendar/myanmar_date.dart';
import '../../theme/app_theme.dart';
import 'export.dart';

class DestinyCard extends StatefulWidget {
  const DestinyCard(this.data, {super.key});
  final Destiny data;

  @override
  State<DestinyCard> createState() => _DestinyCardState();
}

class _DestinyCardState extends State<DestinyCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final theme = Theme.of(context);
    final rows = [
      (
        'မဟာဘုတ်',
        data.mahabote.userHouse.nameMm,
        data.mahabote.profile.taglineMm,
      ),
      ('တရုတ်ရာသီ', '${data.element} • ${data.animal.$1}', data.animal.$2),
      ('အနောက်ရာသီ', data.western.$1, data.western.$2),
      (
        'ဘဝလမ်းဂဏန်း',
        MyanmarDate.toMyanmarDigits(data.lifePath),
        data.strength,
      ),
    ];
    return Card(
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: ShweYatColors.goldMuted),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(
                  Icons.auto_awesome_outlined,
                  color: ShweYatColors.goldMuted,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'ကံကြမ္မာ အကျဉ်းချုပ်',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                Text(data.sign.nameMm, style: theme.textTheme.labelMedium),
              ],
            ),
            const SizedBox(height: 10),
            AnimatedSize(
              alignment: Alignment.topCenter,
              duration: const Duration(milliseconds: 200),
              child: Column(
                children: [
                  for (final start in [0, 2])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final index in [start, start + 1])
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(rows[index].$1, style: theme.textTheme.labelSmall),
                                    Text(rows[index].$2, style: theme.textTheme.titleSmall),
                                    if (_expanded)
                                      Text(rows[index].$3, style: theme.textTheme.bodySmall),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const Divider(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  icon: Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                  label: Text(_expanded ? 'အကျဉ်းချုပ်' : 'အသေးစိတ်'),
                ),
                ReadingShare('ကံကြမ္မာ • ${data.sign.nameMm}', [
                  for (final row in rows) '${row.$1}  ·  ${row.$2}\n${row.$3}',
                ]),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
