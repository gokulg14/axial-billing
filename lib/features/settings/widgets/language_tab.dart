import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/logging/app_logger.dart';
import '../../../services/settings_service.dart';

/// Language selector shared between Settings -> Language and the Setup Wizard.
class LanguageTab extends ConsumerStatefulWidget {
  const LanguageTab({this.showSaveButton = true, super.key});

  final bool showSaveButton;

  @override
  ConsumerState<LanguageTab> createState() => LanguageTabState();
}

/// Public state exposing [save] for the setup wizard Finish button.
class LanguageTabState extends ConsumerState<LanguageTab> {
  String? _selectedCode;
  bool _saving = false;
  String? _errorText;

  Future<void> _select(String code) async {
    setState(() {
      _selectedCode = code;
      _errorText = null;
    });
    if (widget.showSaveButton) {
      await save(showSavedToast: true);
    }
  }

  /// Persists the selected language and updates [localeProvider].
  Future<bool> save({bool showSavedToast = true}) async {
    if (_saving) {
      return false;
    }
    final String code = _selectedCode ?? ref.read(localeProvider).languageCode;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      await ref.read(settingsServiceProvider).setLanguage(code);
      if (!mounted) {
        return false;
      }
      ref.read(localeProvider.notifier).setLocale(Locale(code));
      if (showSavedToast) {
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(l10n.infoSaved)));
      }
      return true;
    } on AppException catch (e) {
      if (!mounted) {
        return false;
      }
      setState(() => _errorText = localizedMessage(l10n, e));
      return false;
    } catch (e, st) {
      AppLogger.error('settings', 'Failed saving language setting', e, st);
      if (!mounted) {
        return false;
      }
      setState(() => _errorText = l10n.errUnexpected);
      return false;
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String currentCode =
        _selectedCode ?? ref.watch(localeProvider).languageCode;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              l10n.languageDescription,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            RadioGroup<String>(
              groupValue: currentCode,
              onChanged: (String? value) {
                if (!_saving && value != null) {
                  _select(value);
                }
              },
              child: Column(
                children: <Widget>[
                  RadioListTile<String>(value: 'en', title: Text(l10n.english)),
                  RadioListTile<String>(
                    value: 'ml',
                    title: Text(l10n.malayalam),
                  ),
                ],
              ),
            ),
            if (_errorText != null) ...<Widget>[
              const SizedBox(height: 16),
              Text(_errorText!, style: TextStyle(color: colors.error)),
            ],
          ],
        ),
      ),
    );
  }
}
