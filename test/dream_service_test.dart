import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/core/text/zawgyi_converter.dart';
import 'package:shwe_yat/services/dream_service.dart';

void main() {
  late String rawJson;
  late DreamService service;

  setUpAll(() async {
    rawJson = File('assets/data/dreams.json').readAsStringSync();
    service = DreamService();
    await service.load(rawJsonOverride: rawJson);
  });

  group('dreams.json content & policy guardrails', () {
    test('contains 160-200 unique original entries', () {
      expect(service.allEntries.length, inInclusiveRange(160, 200));
      final ids = service.allEntries.map((e) => e.id).toSet();
      expect(ids.length, service.allEntries.length);
      expect(service.categories.length, greaterThanOrEqualTo(7));
    });

    test('contains zero 2D/3D/lottery/gambling hints', () {
      const forbidden = <String>[
        '2D',
        '3D',
        'ထီထိုး',
        'ထီပေါက်',
        'ထီဂဏန်း',
        'လောင်းကစား',
      ];
      for (final word in forbidden) {
        expect(rawJson.contains(word), isFalse,
            reason: 'Forbidden policy term "$word" found in dreams.json');
      }
    });
  });

  group('ZawgyiConverter & DreamService search', () {
    test('normalizes Zawgyi queries to Unicode and matches entries', () {
      // Zawgyi "ေရ" (water) -> Unicode "ရေ"
      expect(ZawgyiConverter.normalizeToUnicode('\u1031\u101B'), 'ရေ');
      // Zawgyi "ေငြ" (money) -> Unicode "ငွေ"
      expect(
        ZawgyiConverter.normalizeToUnicode('\u1031\u1004\u103C'),
        'ငွေ',
      );
      // Unicode input stays untouched
      expect(ZawgyiConverter.normalizeToUnicode('မြွေ'), 'မြွေ');

      final waterHits = service.search('\u1031\u101B');
      expect(waterHits, isNotEmpty);
      expect(waterHits.first.title, contains('ရေ'));

      final moneyHits = service.search('\u1031\u1004\u103C');
      expect(moneyHits, isNotEmpty);
      expect(moneyHits.first.title, contains('ငွေ'));
    });

    test('logs zero-result queries locally in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await service.logZeroResultQuery('အာကာသယာဉ်');
      await service.logZeroResultQuery('အာကာသယာဉ်');
      final logged = await service.missingLogger.getLoggedQueries();
      expect(logged['အာကာသယာဉ်'], 2);
    });
  });
}
