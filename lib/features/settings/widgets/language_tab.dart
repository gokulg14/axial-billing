import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/locale_provider.dart';
import '../../../core/logging/app_logger.dart';
import '../../../services/settings_service.dart';
import '../../../widgets/app_toast.dart';

/// Language selector shared between Settings -> Language and the Setup Wizard.
class LanguageTab extends ConsumerStatefulWidget {
  const LanguageTab({this.showSaveButton = true, super.key});

  final bool showSaveButton;

  @override
  ConsumerState<LanguageTab> createState() => LanguageTabState();
}

/// Public state exposing [save] for the setup wizard Finish button.
class LanguageTabState extends ConsumerState<LanguageTab> {
  final TextEditingController _supportNameCtrl = TextEditingController();
  final TextEditingController _supportPhoneCtrl = TextEditingController();
  String? _selectedCode;
  String? _selectedInvoiceCode;
  bool _supportLoaded = false;
  bool _saving = false;
  String? _errorText;

  @override
  void dispose() {
    _supportNameCtrl.dispose();
    _supportPhoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _select(String code) async {
    setState(() {
      _selectedCode = code;
      _errorText = null;
    });
    if (widget.showSaveButton) {
      await save(showSavedToast: true);
    }
  }

  Future<void> _saveSupportContact() async {
    if (_saving) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      final SettingsService settings = ref.read(settingsServiceProvider);
      await settings.set('support_name', _supportNameCtrl.text);
      await settings.set('support_phone', _supportPhoneCtrl.text);
      if (mounted) {
        showAppToast(context, l10n.infoSaved);
      }
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _errorText = localizedMessage(l10n, e));
      }
    } catch (e, st) {
      AppLogger.error('settings', 'Failed saving support contact', e, st);
      if (mounted) {
        setState(() => _errorText = l10n.errUnexpected);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _selectInvoiceLanguage(String code) async {
    setState(() {
      _selectedInvoiceCode = code;
      _errorText = null;
    });
    if (!widget.showSaveButton) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(settingsServiceProvider).set('invoice_language', code);
      if (mounted) {
        showAppToast(context, l10n.infoSaved);
      }
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _errorText = localizedMessage(l10n, e));
      }
    } catch (e, st) {
      AppLogger.error('settings', 'Failed saving invoice_language', e, st);
      if (mounted) {
        setState(() => _errorText = l10n.errUnexpected);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Persists the selected app and invoice languages and updates [localeProvider].
  Future<bool> save({bool showSavedToast = true}) async {
    if (_saving) return false;
    final String code = _selectedCode ?? ref.read(localeProvider).languageCode;
    final String? invoiceCode = _selectedInvoiceCode;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      final SettingsService settings = ref.read(settingsServiceProvider);
      await settings.setLanguage(code);
      if (invoiceCode != null) {
        await settings.set('invoice_language', invoiceCode);
      }
      if (!mounted) return false;
      ref.read(localeProvider.notifier).setLocale(Locale(code));
      if (showSavedToast) {
        showAppToast(context, l10n.infoSaved);
      }
      return true;
    } on AppException catch (e) {
      if (!mounted) return false;
      setState(() => _errorText = localizedMessage(l10n, e));
      return false;
    } catch (e, st) {
      AppLogger.error('settings', 'Failed saving language setting', e, st);
      if (!mounted) return false;
      setState(() => _errorText = l10n.errUnexpected);
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final String currentCode =
        _selectedCode ?? ref.watch(localeProvider).languageCode;
    final Map<String, String> allSettings =
        ref.watch(allSettingsProvider).value ?? const <String, String>{};
    if (!_supportLoaded && allSettings.isNotEmpty) {
      _supportLoaded = true;
      _supportNameCtrl.text = allSettings['support_name'] ?? '';
      _supportPhoneCtrl.text = allSettings['support_phone'] ?? '';
    }
    final String currentInvoiceCode =
        _selectedInvoiceCode ??
        (allSettings['invoice_language'] == 'ml' ? 'ml' : 'en');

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
            const SizedBox(height: 12),
            RadioGroup<String>(
              groupValue: currentCode,
              onChanged: (String? value) {
                if (!_saving && value != null) _select(value);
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
            const Divider(height: 28),
            Text(
              l10n.printInvoiceLanguage,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.printInvoiceLanguageDesc,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            RadioGroup<String>(
              groupValue: currentInvoiceCode,
              onChanged: (String? value) {
                if (!_saving && value != null) _selectInvoiceLanguage(value);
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
            if (widget.showSaveButton) ...<Widget>[
              const Divider(height: 28),
              Text(
                l10n.aboutSupportTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _supportNameCtrl,
                decoration: InputDecoration(labelText: l10n.aboutSupportName),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _supportPhoneCtrl,
                decoration: InputDecoration(labelText: l10n.aboutSupportPhone),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _saving ? null : _saveSupportContact,
                child: Text(l10n.save),
              ),
            ],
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
