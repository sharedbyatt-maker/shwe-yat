import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/models/user_profile.dart';
import 'package:shwe_yat/services/reading_history.dart';

void main() {
  late ReadingHistory history;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    history = ReadingHistory();
    await history.load();
  });

  test('four family slots plus self, Wednesday afternoon, delete and reload', () async {
    for (final name in ['အမေ', 'အဖေ', 'ညီမ', 'ချစ်သူ']) {
      expect(await history.add(ReadingProfile(name, DateTime(2000, 1, 5),
          afternoon: true)), isTrue);
    }
    expect(await history.add(ReadingProfile('extra', DateTime(2001))), isFalse);
    final restored = ReadingHistory();
    await restored.load();
    expect(restored.people.length, 4);
    expect(restored.people.first.sign, MyanmarSign.rahu);
    expect(restored.people.first.birthDate, DateTime(2000, 1, 5));
    await restored.remove(restored.people.first);
    await history.load();
    expect(history.people.map((p) => p.name), ['အဖေ', 'ညီမ', 'ချစ်သူ']);
  });

  test('streak counts a civil day once, crosses years and resets after a gap', () async {
    await history.visit(DateTime(2026, 12, 31, 10));
    await history.visit(DateTime(2026, 12, 31, 23, 59));
    expect(history.count, 1);
    final restored = ReadingHistory();
    await restored.load();
    await restored.visit(DateTime(2027, 1, 1));
    expect(restored.count, 2);
    await restored.visit(DateTime(2027, 1, 3));
    expect(restored.count, 1);
  });

  test('clear local data removes both in-memory and persisted state', () async {
    await history.add(ReadingProfile('အမေ', DateTime(1970)));
    await history.visit(DateTime(2026, 12, 31));
    await history.clear();
    expect(history.people, isEmpty);
    expect(history.count, 0);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
    final restored = ReadingHistory();
    await restored.load();
    expect(restored.people, isEmpty);
    expect(restored.count, 0);
    await restored.visit(DateTime(2027, 1, 1));
    expect(restored.count, 1);
  });
}
