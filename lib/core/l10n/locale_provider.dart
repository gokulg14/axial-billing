import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Manages the active application locale (English by default; persisted in M3).
class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() => const Locale('en');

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
