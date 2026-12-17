import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database.dart';
import '../../data/repositories/settings_repository.dart';

/// Initial locale loaded before the first frame (defaults to English).
final Provider<Locale> initialLocaleProvider = Provider<Locale>(
  (Ref ref) => const Locale('en'),
);

/// Reads the persisted UI locale from [db], falling back to English (`en`).
Future<Locale> loadSavedLocale(AppDatabase db) async {
  final String? code = await SettingsRepository(db).getValue('language');
  return code == 'ml' ? const Locale('ml') : const Locale('en');
}

/// Manages the active application locale (`en` or `ml`).
class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() => ref.watch(initialLocaleProvider);

  /// Switches the active locale to [locale] if it is supported (`en` or `ml`).
  void setLocale(Locale locale) {
    if (locale.languageCode != 'en' && locale.languageCode != 'ml') {
      return;
    }
    state = locale;
  }
}

/// Provides the current application locale.
final NotifierProvider<LocaleNotifier, Locale> localeProvider =
    NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);
