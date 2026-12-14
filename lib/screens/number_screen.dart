import 'package:material_ui/material_ui.dart';

import '../core/baydin/numerology.dart';
import '../models/user_profile.dart';
import '../services/ad_service.dart';
import '../widgets/baydin/export.dart';

class NumberScreen extends StatefulWidget {
  const NumberScreen(this.sign, this.ads, {super.key});
  final MyanmarSign sign;
  final AdService ads;
  @override
  State<NumberScreen> createState() => _NumberScreenState();
}

class _NumberScreenState extends State<NumberScreen> {
  final _input = TextEditingController();
  bool _plate = false, _busy = false, _error = false;
  NumberReading? _result;
  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    if (_busy) return;
    final result = NumberReading.parse(_input.text, widget.sign);
    if (result == null) {
      setState(() => _error = true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    await widget.ads.naturalBreak();
    if (!mounted) return;
    widget.ads.completedAction();
    setState(() {
      _busy = false;
      _result = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('နံပါတ် စစ်ဆေးရန်')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('ဖုန်းနံပါတ်')),
                ButtonSegment(value: true, label: Text('ယာဉ်နံပါတ်')),
              ],
              showSelectedIcon: false,
              selected: {_plate},
              onSelectionChanged: _busy
                  ? null
                  : (values) {
                      setState(() {
                        _plate = values.single;
                        _input.clear();
                        _error = false;
                        _result = null;
                      });
                    },
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _input,
              enabled: !_busy,
              maxLength: 40,
              keyboardType: _plate ? TextInputType.text : TextInputType.phone,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                hintText: _plate ? 'YGN 9N/5678' : '09… / +66…',
                errorText: _error ? 'သုညအပြင် အခြားဂဏန်းပါ ထည့်ပါ။' : null,
              ),
              onChanged: (_) => setState(() {
                _result = null;
                _error = false;
              }),
            ),
            Text(
              'ထည့်ထားတဲ့ ဂဏန်းအားလုံးကို ပေါင်းတွက်ပါတယ်။ နံပါတ်ကို မသိမ်းပါ။',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy || result != null ? null : _check,
              child: const Text('စစ်ဆေးမယ်'),
            ),
            if (result != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.sign.nameMm} • ဂဏန်း ${result.root}',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        '${result.harmony}  ${result.score}%',
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: result.score / 100),
                      for (final line in result.details)
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(line),
                        ),
                      ReadingShare(_plate ? 'ယာဉ်နံပါတ်' : 'ဖုန်းနံပါတ်', [
                        'ဂဏန်း ${result.root} • ${result.harmony} ${result.score}%',
                        ...result.details,
                      ]),
                    ],
                  ),
                ),
              ),
            const Disclaimer(),
          ],
        ),
      ),
    );
  }
}
