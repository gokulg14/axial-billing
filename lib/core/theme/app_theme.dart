import 'package:flutter/material.dart';

/// Semantic status colours shared across AXIAL screens.
final class AppColors {
  const AppColors._();

  static const Color seed = Color(0xFF1F4E8C);
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFED6C02);
  static const Color error = Color(0xFFC62828);
}

/// Application theme definitions for AXIAL Billing.
final class AppTheme {
  const AppTheme._();

  static const String primaryFontFamily = 'NotoSans';
  static const List<String> fallbackFontFamilies = <String>[
    'NotoSansMalayalam',
  ];

  /// Tabular-figures style so monetary and quantity columns align vertically.
  static const TextStyle amountTextStyle = TextStyle(
    fontFamily: primaryFontFamily,
    fontFamilyFallback: fallbackFontFamilies,
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
  );

  /// Light theme used across the prototype.
  static ThemeData light({Locale? locale}) {
    final bool isMalayalam = locale?.languageCode == 'ml';
    final String activeFont = isMalayalam
        ? 'NotoSansMalayalam'
        : primaryFontFamily;
    final List<String> activeFallback = isMalayalam
        ? const <String>[primaryFontFamily]
        : fallbackFontFamilies;

    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.seed,
      error: AppColors.error,
    );

    final OutlineInputBorder defaultBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: BorderSide(color: colorScheme.outline),
    );
    final OutlineInputBorder focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: BorderSide(color: colorScheme.primary, width: 2),
    );

    final WidgetStateProperty<OutlinedBorder?> focusButtonShape =
        WidgetStateProperty.resolveWith<OutlinedBorder?>((
          Set<WidgetState> states,
        ) {
          if (states.contains(WidgetState.focused)) {
            return RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
              side: BorderSide(color: colorScheme.primary, width: 2),
            );
          }
          return RoundedRectangleBorder(borderRadius: BorderRadius.circular(6));
        });

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      visualDensity: VisualDensity.compact,
      fontFamily: activeFont,
      fontFamilyFallback: activeFallback,
      textTheme: const TextTheme(
        bodyLarge: TextStyle(fontSize: 14),
        bodyMedium: TextStyle(fontSize: 14),
        bodySmall: TextStyle(fontSize: 13),
        titleLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        headlineMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        border: defaultBorder,
        enabledBorder: defaultBorder,
        focusedBorder: focusedBorder,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 32)),
          shape: focusButtonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 32)),
          shape: focusButtonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 32)),
          shape: focusButtonShape,
        ),
      ),
      focusColor: colorScheme.primary.withValues(alpha: 0.16),
    );
  }
}
