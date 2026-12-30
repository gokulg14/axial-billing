import 'dart:convert';
import 'dart:io';

import 'package:axial_billing/core/l10n/locale_provider.dart';
import 'package:axial_billing/core/pdf/print_strings.dart';
import 'package:axial_billing/core/theme/app_theme.dart';
import 'package:axial_billing/core/utils/translation_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('app_en.arb and app_ml.arb have identical keys, placeholders, and non-empty values', () {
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
      expect((enVal as String).trim(), isNotEmpty, reason: 'en key $key empty');
      expect((mlVal as String).trim(), isNotEmpty, reason: 'ml key $key empty');
      expect(
        sameArbPlaceholders(enVal, mlVal),
        isTrue,
        reason: 'placeholder mismatch for $key',
      );
    }
  });

  test(
    'PrintStrings ml matches all English keys and translates shop labels',
    () {
      final PrintStrings en = PrintStrings.forLanguage('en');
      final PrintStrings ml = PrintStrings.forLanguage('ml');
      expect(ml.keys.toList()..sort(), en.keys.toList()..sort());
      for (final String key in en.keys) {
        expect(
          ml[key].trim(),
          isNotEmpty,
          reason: 'PrintStrings ml.$key empty',
        );
      }
      expect(ml['invoice'], 'ഇൻവോയ്സ്');
      expect(ml['total'], 'ആകെ');
      expect(ml['hsn'], 'HSN');
      expect(ml['gstin'], 'GSTIN');
    },
  );

  test(
    'app_ml.arb includes required Malayalam glossary terms on plain-word keys',
    () {
      final Map<String, Object?> mlJson = jsonDecode(
        File('lib/core/l10n/app_ml.arb').readAsStringSync(),
      ) as Map<String, Object?>;

      const Map<String, String> glossary = <String, String>{
        'sales': 'വിൽപ്പന',
        'purchases': 'വാങ്ങൽ',
        'items': 'ഇനങ്ങൾ',
        'customersTab': 'ഉപഭോക്താക്കൾ',
        'suppliersTab': 'വിതരണക്കാർ',
        'stockLabel': 'സ്റ്റോക്ക്',
        'total': 'ആകെ',
        'save': 'സേവ് ചെയ്യുക',
        'cancel': 'റദ്ദാക്കുക',
        'settings': 'ക്രമീകരണങ്ങൾ',
        'users': 'ഉപയോക്താക്കൾ',
        'reports': 'റിപ്പോർട്ടുകൾ',
        'dashboard': 'ഡാഷ്ബോർഡ്',
        'backup': 'ബാക്കപ്പ്',
      };
      glossary.forEach((String key, String expected) {
        expect(mlJson[key], expected, reason: 'Glossary mismatch on $key');
      });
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
