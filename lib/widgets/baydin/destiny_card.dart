import 'package:material_ui/material_ui.dart';

import '../../core/baydin/destiny.dart';
import '../../core/myanmar_calendar/myanmar_date.dart';
import '../../theme/app_theme.dart';
import 'export.dart';

class DestinyCard extends StatelessWidget {
  const DestinyCard(this.data, {super.key});
  final Destiny data;

  @override
  Widget build(BuildContext context) {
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
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(top: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(row.$1, style: theme.textTheme.labelMedium),
                    ),
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(row.$2, style: theme.textTheme.titleSmall),
                          Text(row.$3, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ReadingShare('ကံကြမ္မာ • ${data.sign.nameMm}', [
              for (final row in rows) '${row.$1}  ·  ${row.$2}\n${row.$3}',
            ]),
          ],
        ),
      ),
    );
  }
}
