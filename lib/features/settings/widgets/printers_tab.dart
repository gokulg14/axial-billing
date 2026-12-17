import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../services/settings_service.dart';

/// Printer name configuration tab (three text fields; native discovery added in M8).
class PrintersTab extends ConsumerStatefulWidget {
  const PrintersTab({super.key});

  @override
  ConsumerState<PrintersTab> createState() => _PrintersTabState();
}

class _PrintersTabState extends ConsumerState<PrintersTab> {
  final TextEditingController _invoiceController = TextEditingController();
  final TextEditingController _receiptController = TextEditingController();
  final TextEditingController _labelController = TextEditingController();

  bool _initialized = false;
  bool _saving = false;
  String? _errorText;

  @override
  void dispose() {
    _invoiceController.dispose();
    _receiptController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  void _sync(Map<String, String> values) {
    if (_initialized) {
      return;
    }
    _initialized = true;
    _invoiceController.text = values['default_invoice_printer'] ?? '';
    _receiptController.text = values['default_receipt_printer'] ?? '';
    _labelController.text = values['default_label_printer'] ?? '';
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      final SettingsService settings = ref.read(settingsServiceProvider);
      await settings.set('default_invoice_printer', _invoiceController.text);
      await settings.set('default_receipt_printer', _receiptController.text);
      await settings.set('default_label_printer', _labelController.text);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(l10n.infoSaved)));
    } on AppException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _errorText = localizedMessage(l10n, e));
    } catch (e, st) {
      AppLogger.error('settings', 'Failed saving printer settings', e, st);
      if (!mounted) {
        return;
      }
      setState(() => _errorText = l10n.errUnexpected);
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
    final AsyncValue<Map<String, String>> settingsAsync = ref.watch(
      allSettingsProvider,
    );

    return settingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (Object error, StackTrace stack) =>
          Center(child: Text(l10n.errUnexpected)),
      data: (Map<String, String> values) {
        _sync(values);
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.printersNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _invoiceController,
                  decoration: InputDecoration(labelText: l10n.invoicePrinter),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _receiptController,
                  decoration: InputDecoration(labelText: l10n.receiptPrinter),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _labelController,
                  decoration: InputDecoration(labelText: l10n.labelPrinter),
                ),
                if (_errorText != null) ...<Widget>[
                  const SizedBox(height: 16),
                  Text(_errorText!, style: TextStyle(color: colors.error)),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(l10n.save),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
