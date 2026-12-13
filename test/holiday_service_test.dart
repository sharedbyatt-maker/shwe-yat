import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Myanmar 2026-2027 official public holiday dates are accurate', () {
    final raw = File('assets/data/holidays_2026_2027.json').readAsStringSync();
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final countries = decoded['countries'] as Map<String, dynamic>;
    final mm = (countries['MM'] as Map<String, dynamic>)['holidays']
        as Map<String, dynamic>;

    expect(mm['2026-02-16'], contains('တရုတ်နှစ်သစ်ကူး'));
    expect(mm['2026-02-17'], contains('တရုတ်နှစ်သစ်ကူး'));
    expect(mm['2026-04-30'], 'ကဆုန်လပြည့်နေ့');
    expect(mm['2026-05-01'], 'ကမ္ဘာ့အလုပ်သမားနေ့');
    expect(mm['2026-11-23'], 'တန်ဆောင်တိုင် ရုံးပိတ်ရက်');
    expect(mm['2027-01-08'], 'ကရင်နှစ်သစ်ကူးနေ့');
    expect(mm['2027-11-25'], 'အမျိုးသားနေ့');
    expect(mm['2027-11-23'], isNull);
    expect(mm['2027-12-28'], 'ကရင်နှစ်သစ်ကူးနေ့');
  });
}
