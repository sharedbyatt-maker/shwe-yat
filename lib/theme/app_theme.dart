import 'package:material_ui/material_ui.dart';

/// Design tokens matching `docs/ui_prototype.html` and `docs/PLAN_v2.md`.
class ShweYatColors {
  const ShweYatColors._();

  // Brand palette
  static const Color cream = Color(0xFFFAF8F5);
  static const Color tealDeep = Color(0xFF0F5C5C);
  static const Color tealDark = Color(0xFF0A3F3F);
  static const Color goldMuted = Color(0xFFC89B3C);
  static const Color goldDark = Color(0xFFD7B874);
  static const Color goldSoft = Color(0xFFF5EBD3);
  static const Color inkDark = Color(0xFF121818);
  static const Color cardDark = Color(0xFF1A2424);

  // Neutral surface / border / ink helpers
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color borderLight = Color(0xFFE7E5E4);
  static const Color borderDark = Color(0xFF292524);

  static const Color textPrimaryLight = Color(0xFF1C1917);
  static const Color textSecondaryLight = Color(0xFF57534E);
  static const Color textMutedLight = Color(0xFF78716C);

  static const Color textPrimaryDark = Color(0xFFF5F5F4);
  static const Color textSecondaryDark = Color(0xFFD6D3D1);
  static const Color textMutedDark = Color(0xFFA8A29E);

  // Semantic accents (Yatyaza, Pyathada / Holidays, Residence Holiday)
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldBgLight = Color(0xFFD1FAE5);
  static const Color emeraldTextLight = Color(0xFF065F46);
  static const Color emeraldBgDark = Color(0xFF064E3B);
  static const Color emeraldTextDark = Color(0xFF6EE7B7);

  static const Color rose = Color(0xFFF43F5E);
  static const Color roseBgLight = Color(0xFFFFE4E6);
  static const Color roseTextLight = Color(0xFF9F1239);
  static const Color roseBgDark = Color(0xFF4C0519);
  static const Color roseTextDark = Color(0xFFFDA4AF);

  static const Color indigo = Color(0xFF6366F1);
  static const Color indigoBgLight = Color(0xFFEEF2FF);
  static const Color indigoTextLight = Color(0xFF3730A3);
  static const Color indigoBgDark = Color(0xFF1E1B4B);
  static const Color indigoTextDark = Color(0xFFA5B4FC);
}

class ShweYatTheme {
  const ShweYatTheme._();

  static TextTheme _buildTextTheme(
    TextTheme base,
    Color primary,
    Color secondary,
  ) {
    const fallback = <String>['Inter', 'sans-serif'];

    TextStyle? applyStyle(
      TextStyle? style, {
      required Color color,
      double height = 1.55,
    }) {
      if (style == null) return null;
      return style.copyWith(
        fontFamily: 'Noto Sans Myanmar',
        color: color,
        height: height,
        fontFamilyFallback: fallback,
      );
    }

    return base.copyWith(
      headlineSmall: applyStyle(
        base.headlineSmall,
        color: primary,
        height: 1.45,
      ),
      titleLarge: applyStyle(base.titleLarge, color: primary, height: 1.45),
      titleMedium: applyStyle(base.titleMedium, color: primary, height: 1.45),
      titleSmall: applyStyle(base.titleSmall, color: primary, height: 1.45),
      bodyLarge: applyStyle(base.bodyLarge, color: primary),
      bodyMedium: applyStyle(base.bodyMedium, color: secondary),
      bodySmall: applyStyle(base.bodySmall, color: secondary),
      labelLarge: applyStyle(base.labelLarge, color: primary, height: 1.45),
      labelMedium: applyStyle(base.labelMedium, color: secondary, height: 1.45),
      labelSmall: applyStyle(base.labelSmall, color: secondary, height: 1.45),
    );
  }

  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: ShweYatColors.tealDeep,
      onPrimary: Colors.white,
      primaryContainer: ShweYatColors.goldSoft,
      onPrimaryContainer: ShweYatColors.textPrimaryLight,
      secondary: ShweYatColors.goldMuted,
      onSecondary: Color(0xFF1C1917),
      surface: ShweYatColors.cardLight,
      onSurface: ShweYatColors.textPrimaryLight,
      outline: ShweYatColors.borderLight,
      error: ShweYatColors.rose,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: ShweYatColors.cream,
    );

    return base.copyWith(
      textTheme: _buildTextTheme(
        base.textTheme,
        ShweYatColors.textPrimaryLight,
        ShweYatColors.textSecondaryLight,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: ShweYatColors.cream,
        foregroundColor: ShweYatColors.textPrimaryLight,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: ShweYatColors.cardLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: ShweYatColors.textPrimaryLight.withValues(alpha: 0.10),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ShweYatColors.tealDeep,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ShweYatColors.cardLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ShweYatColors.borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ShweYatColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: ShweYatColors.tealDeep,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: ShweYatColors.tealDeep,
      onPrimary: Colors.white,
      primaryContainer: Color(0xFF1F3838),
      onPrimaryContainer: ShweYatColors.goldMuted,
      secondary: ShweYatColors.goldMuted,
      onSecondary: Color(0xFF121818),
      surface: ShweYatColors.cardDark,
      onSurface: ShweYatColors.textPrimaryDark,
      outline: ShweYatColors.borderDark,
      error: ShweYatColors.rose,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: ShweYatColors.inkDark,
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: ShweYatColors.goldMuted),
      ),
    );

    return base.copyWith(
      textTheme: _buildTextTheme(
        base.textTheme,
        ShweYatColors.textPrimaryDark,
        ShweYatColors.textSecondaryDark,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: ShweYatColors.inkDark,
        foregroundColor: ShweYatColors.textPrimaryDark,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: ShweYatColors.cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: ShweYatColors.textPrimaryDark.withValues(alpha: 0.10),
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ShweYatColors.tealDeep,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ShweYatColors.cardDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ShweYatColors.borderDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: ShweYatColors.borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: ShweYatColors.goldMuted,
            width: 1.5,
          ),
        ),
      ),
    );
  }
}
