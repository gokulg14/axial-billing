import 'package:axial_billing/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'AppTheme.light configures Material 3, compact density, fonts, and sizes',
    () {
      final ThemeData theme = AppTheme.light();

      expect(theme.useMaterial3, isTrue);
      expect(theme.visualDensity, VisualDensity.compact);
      expect(theme.colorScheme.error, AppColors.error);
      expect(theme.textTheme.bodyMedium?.fontSize, greaterThanOrEqualTo(14));
      expect(theme.textTheme.bodySmall?.fontSize, 13);
      expect(theme.textTheme.titleLarge?.fontSize, 20);
      expect(theme.textTheme.headlineMedium?.fontSize, 28);
      expect(theme.textTheme.bodyMedium?.fontFamily, 'NotoSans');
      expect(
        theme.textTheme.bodyMedium?.fontFamilyFallback,
        contains('NotoSansMalayalam'),
      );
      expect(
        AppTheme.amountTextStyle.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
      expect(AppColors.success, const Color(0xFF2E7D32));
      expect(AppColors.warning, const Color(0xFFED6C02));
      expect(AppColors.error, const Color(0xFFC62828));
    },
  );
}
