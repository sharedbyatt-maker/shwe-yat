import 'package:shwe_yat/services/analytics_service.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shwe_yat/core/text/zawgyi_converter.dart';
import 'package:shwe_yat/services/dream_service.dart';

void main() {
  late String rawJson;
  late DreamService service;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    rawJson = File('assets/data/dreams.json').readAsStringSync();
    service = DreamService();
    await service.load(rawJsonOverride: rawJson);
  });

  group('dreams.json content & policy guardrails', () {
    test(
      'contains >= 450 valid unique original entries across 10 categories',
      () {
        expect(service.allEntries.length, greaterThanOrEqualTo(450));
        expect(service.categories.length, 10);

        final ids = <String>{};
        for (final entry in service.allEntries) {
          expect(entry.id, isNotEmpty);
          expect(
            ids.add(entry.id),
            isTrue,
            reason: 'Duplicate ID: ${entry.id}',
          );
          expect(entry.title.trim(), isNotEmpty);
          expect(entry.meaning.trim(), isNotEmpty);
          expect(entry.category.trim(), isNotEmpty);
          expect(
            service.categories.contains(entry.category),
            isTrue,
            reason: 'Unknown category: ${entry.category}',
          );
          expect(entry.synonyms, isNotEmpty);
        }
      },
    );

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
        expect(
          rawJson.contains(word),
          isFalse,
          reason: 'Forbidden policy term "$word" found in dreams.json',
        );
      }
    });
  });

  group('ZawgyiConverter, bookmarks, and recent searches', () {
    test('normalizes Zawgyi queries to Unicode and matches entries', () {
      expect(ZawgyiConverter.normalizeToUnicode('\u1031\u101B'), 'ရေ');
      expect(ZawgyiConverter.normalizeToUnicode('\u1031\u1004\u103C'), 'ငွေ');
      expect(ZawgyiConverter.normalizeToUnicode('မြွေ'), 'မြွေ');

      final waterHits = service.search('\u1031\u101B');
      expect(waterHits, isNotEmpty);
      expect(waterHits.first.title, contains('ရေ'));

      final moneyHits = service.search('\u1031\u1004\u103C');
      expect(moneyHits, isNotEmpty);
      expect(moneyHits.first.title, contains('ငွေ'));
    });

    test('persists bookmarks and caps recent searches to 6', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final localService = DreamService();
      await localService.load(rawJsonOverride: rawJson);

      expect(await localService.toggleBookmark('d001'), isTrue);
      expect(localService.isBookmarked('d001'), isTrue);
      expect(localService.search('', onlyBookmarked: true).length, 1);

      for (final term in [
        'မြွေ',
        'ရေ',
        'ငွေ',
        'ရွှေ',
        'ဘုရား',
        'မီး',
        'ပျံသန်း',
      ]) {
        await localService.recordRecentSearch(term);
      }
      expect(localService.recentSearches.length, 6);
      expect(localService.recentSearches.first, 'ပျံသန်း');

      // Clear Local Data clears both SharedPreferences and in-memory state
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      localService.resetInMemoryState();
      expect(localService.bookmarkedIds, isEmpty);
      expect(localService.recentSearches, isEmpty);
      expect(prefs.getStringList('dream_bookmarks_v1'), isNull);
    });

    test('counts zero results without retaining search text', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await service.logZeroResultQuery('အာကာသယာဉ်');
      await service.logZeroResultQuery('အာကာသယာဉ်');
      final logged = await LocalAnalyticsService().getEventCounts();
      expect(logged['dream_zero_result'], 2);
      expect(
        (await SharedPreferences.getInstance()).containsKey(
          'missing_dream_queries_v1',
        ),
        false,
      );
    });
  });
}
