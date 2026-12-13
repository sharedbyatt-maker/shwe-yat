/// Lightweight pure-Dart Zawgyi detector & Zawgyi-to-Unicode converter
/// (Rabbit-style rules) for seamless Myanmar search normalization.
class ZawgyiConverter {
  const ZawgyiConverter._();

  /// Zawgyi-exclusive codepoints or visual ordering patterns (e.g., ေ before consonant,
  /// Zawgyi medial/stacked forms U+1060-U+1097, U+1033/U+1034, U+1039 as asat).
  static final RegExp _zawgyiExclusive = RegExp(
    r'[\u1033\u1034\u1060-\u1097]|'
    r'\u1031[\u1000-\u1021\u103B\u107E-\u1084]|'
    r'[\u103B\u107E-\u1084][\u1000-\u1021]|'
    r'\u1039(?![\u1000-\u1021])',
  );

  /// Returns true if [input] contains Zawgyi-specific codepoints or visual ordering.
  static bool isLikelyZawgyi(String input) {
    if (input.isEmpty) return false;
    // Unicode uses U+103A for asat; if U+103A is present and no Zawgyi-exclusive
    // codepoints exist, treat as Unicode.
    if (input.contains('\u103A') &&
        !RegExp(r'[\u1033\u1034\u1060-\u1097]').hasMatch(input)) {
      return false;
    }
    return _zawgyiExclusive.hasMatch(input);
  }

  /// Normalizes a search query to Myanmar Unicode if it looks like Zawgyi.
  static String normalizeToUnicode(String input) {
    if (!isLikelyZawgyi(input)) return input;
    return zg2uni(input);
  }

  /// Converts a Zawgyi string to Myanmar Unicode.
  static String zg2uni(String input) {
    var s = input;

    // 1. Common Zawgyi-only ligatures & alternate codepoints
    s = s.replaceAll('\u105A', '\u102B\u103A'); // ါ်
    s = s.replaceAll('\u108E', '\u102D\u1036'); // ိံ
    s = s.replaceAll('\u1088', '\u103E\u102F'); // ှု
    s = s.replaceAll('\u1089', '\u103E\u1030'); // ှူ
    s = s.replaceAll('\u108A', '\u103D\u103E'); // ွှ
    s = s.replaceAll('\u108B', '\u1064\u102D');
    s = s.replaceAll('\u108C', '\u1064\u102E');
    s = s.replaceAll('\u108D', '\u1064\u1036');
    s = s.replaceAll('\u108F', '\u1014'); // န
    s = s.replaceAll('\u1090', '\u101B'); // ရ
    s = s.replaceAll('\u1091', '\u100F\u1039\u100D'); // ဏ္ဍ
    s = s.replaceAll('\u1092', '\u100B\u1039\u100C'); // ဋ္ဌ
    s = s.replaceAll('\u1097', '\u100B\u1039\u100B'); // ဋ္ဋ
    s = s.replaceAll('\u106A', '\u1009'); // ဉ
    s = s.replaceAll('\u106B', '\u100A'); // ည
    s = s.replaceAll('\u106E', '\u100D\u1039\u100D');
    s = s.replaceAll('\u106F', '\u100E\u1039\u100D');
    s = s.replaceAll('\u1094', '\u1037'); // ့
    s = s.replaceAll('\u1095', '\u1037'); // ့
    s = s.replaceAll('\u1033', '\u102F'); // ု
    s = s.replaceAll('\u1034', '\u1030'); // ူ
    s = s.replaceAll('\u107D', '\u103B'); // ျ

    // 2. Map Zawgyi medials to Unicode medials before reordering
    // Zawgyi: ya-pin = U+103A, ya-yit = U+103B/107E-1084, wa-swe = U+103C, ha-hto = U+103D
    // Temporarily protect ya-yit as placeholder \uE001, wa-swe as \uE002, ha-hto as \uE003, ya-pin as \uE004
    s = s.replaceAll(RegExp(r'[\u103B\u107E-\u1084]'), '\uE001');
    s = s.replaceAll('\u103C', '\uE002');
    s = s.replaceAll('\u103D', '\uE003');
    s = s.replaceAll('\u103A', '\uE004');
    // Zawgyi asat (U+1039) -> Unicode asat (U+103A)
    s = s.replaceAll('\u1039', '\u103A');

    // 3. Reorder visual ya-yit (\uE001) + consonant -> consonant + \u103C
    s = s.replaceAllMapped(
      RegExp(r'\uE001([\u1000-\u1021])'),
      (m) => '${m.group(1)}\u103C',
    );
    // Remaining placeholders to Unicode medials
    s = s.replaceAll('\uE001', '\u103C'); // ြ
    s = s.replaceAll('\uE004', '\u103B'); // ျ
    s = s.replaceAll('\uE002', '\u103D'); // ွ
    s = s.replaceAll('\uE003', '\u103E'); // ှ

    // 4. Reorder visual e-vowel (\u1031) placed before consonant (+ medials)
    s = s.replaceAllMapped(
      RegExp(r'\u1031([\u1000-\u1021][\u103B\u103C\u103D\u103E]*)'),
      (m) => '${m.group(1)}\u1031',
    );

    // 5. Fix medial ordering (Unicode standard: ျ/ြ -> ွ -> ှ)
    s = s.replaceAll('\u103E\u103D', '\u103D\u103E');
    s = s.replaceAll('\u103D\u103B', '\u103B\u103D');
    s = s.replaceAll('\u103D\u103C', '\u103C\u103D');
    s = s.replaceAll('\u103E\u103B', '\u103B\u103E');
    s = s.replaceAll('\u103E\u103C', '\u103C\u103E');

    // 6. Common kinzi (U+1064) -> င်္ before consonant
    s = s.replaceAllMapped(
      RegExp(r'([\u1000-\u1021])\u1064'),
      (m) => '\u1004\u103A\u1039${m.group(1)}',
    );

    return s;
  }
}
