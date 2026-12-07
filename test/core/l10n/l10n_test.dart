import 'dart:convert';
import 'dart:io';

import 'package:axial_billing/core/l10n/locale_provider.dart';
import 'package:axial_billing/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'app_en.arb and app_ml.arb have identical keys and non-empty values',
    () {
      final Map<String, Object?> enJson = jsonDecode(
        File('lib/core/l10n/app_en.arb').readAsStringSync(),
      ) as Map<String, Object?>;
      final Map<String, Object?> mlJson = jsonDecode(
        File('lib/core/l10n/app_ml.arb').readAsStringSync(),
      ) as Map<String, Object?>;

      final List<String> enKeys =
          enJson.keys.where((String k) => !k.startsWith('@')).toList()..sort();
      final List<String> mlKeys =
          mlJson.keys.where((String k) => !k.startsWith('@')).toList()..sort();

      expect(mlKeys, enKeys);

      for (final String key in enKeys) {
        final Object? enVal = enJson[key];
        final Object? mlVal = mlJson[key];
        expect(enVal, isA<String>(), reason: 'en key $key must be a String');
        expect(mlVal, isA<String>(), reason: 'ml key $key must be a String');
        expect(
          (enVal as String).trim(),
          isNotEmpty,
          reason: 'en key $key empty',
        );
        expect(
          (mlVal as String).trim(),
          isNotEmpty,
          reason: 'ml key $key empty',
        );
      }
    },
  );

  test('localeProvider defaults to en and switches to ml', () {
    final ProviderContainer container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(localeProvider), const Locale('en'));

    container.read(localeProvider.notifier).setLocale(const Locale('ml'));
    expect(container.read(localeProvider), const Locale('ml'));

    container.read(localeProvider.notifier).setLocale(const Locale('fr'));
    expect(container.read(localeProvider), const Locale('ml'));
  });

  test(
    'AppTheme.light switches primary font family to NotoSansMalayalam for ml',
    () {
      final ThemeData mlTheme = AppTheme.light(locale: const Locale('ml'));
      expect(mlTheme.textTheme.bodyMedium?.fontFamily, 'NotoSansMalayalam');
      expect(
        mlTheme.textTheme.bodyMedium?.fontFamilyFallback,
        contains('NotoSans'),
      );
    },
  );
}
