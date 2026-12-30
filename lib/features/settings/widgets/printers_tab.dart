import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../services/print_service.dart';
import '../../../services/settings_service.dart';
import '../../../widgets/app_toast.dart';
import 'printers_label_section.dart';

/// Printer selection, test printing, thermal receipt width, Save & Print format, and label grid settings tab.
class PrintersTab extends ConsumerStatefulWidget {
  const PrintersTab({super.key});

  @override
  ConsumerState<PrintersTab> createState() => _PrintersTabState();
}

class _PrintersTabState extends ConsumerState<PrintersTab> {
  final LabelGridControllers _labelControllers = LabelGridControllers();

  String _invoicePrinter = '';
  String _receiptPrinter = '';
  String _labelPrinter = '';
  String _receiptWidthMm = '80';
  String _afterSaveType = 'a4';
  List<PrinterInfo> _installedPrinters = <PrinterInfo>[];
  bool _loadingPrinters = false;
  bool _initialized = false;
  bool _saving = false;
  bool _testing = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_refreshPrinters);
  }

  @override
  void dispose() {
    _labelControllers.dispose();
    super.dispose();
  }

  void _sync(Map<String, String> values) {
    if (_initialized) return;
    _initialized = true;
    _invoicePrinter = values['default_invoice_printer'] ?? '';
    _receiptPrinter = values['default_receipt_printer'] ?? '';
    _labelPrinter = values['default_label_printer'] ?? '';
    _receiptWidthMm = values['receipt_width_mm'] == '58' ? '58' : '80';
    _afterSaveType = values['print_after_save_type'] == 'receipt'
        ? 'receipt'
        : 'a4';
    _labelControllers.loadFromMap(values);
  }

  Future<void> _refreshPrinters() async {
    setState(() => _loadingPrinters = true);
    try {
      final List<PrinterInfo> printers = await ref
          .read(printServiceProvider)
          .listPrinterInfo();
      if (mounted) {
        setState(() => _installedPrinters = printers);
      }
    } catch (e, st) {
      AppLogger.error('settings', 'Listing printers failed', e, st);
    } finally {
      if (mounted) setState(() => _loadingPrinters = false);
    }
  }

  Future<void> _testPrint(String printerName, String kind) async {
    if (_testing) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _testing = true;
      _errorText = null;
    });
    try {
      await ref.read(printServiceProvider).testPrint(printerName, kind);
      if (mounted) {
        showAppToast(context, l10n.printTestSuccess);
      }
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    } catch (e, st) {
      AppLogger.error('settings', 'Test print failed', e, st);
      if (mounted) {
        showAppToast(context, l10n.errUnexpected, isError: true);
      }
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      final SettingsService settings = ref.read(settingsServiceProvider);
      await settings.set('default_invoice_printer', _invoicePrinter);
      await settings.set('default_receipt_printer', _receiptPrinter);
      await settings.set('default_label_printer', _labelPrinter);
      await settings.set('receipt_width_mm', _receiptWidthMm);
      await settings.set('print_after_save_type', _afterSaveType);
      await settings.set('label_columns', _labelControllers.columns.text);
      await settings.set('label_rows', _labelControllers.rows.text);
      await settings.set('label_width_mm', _labelControllers.widthMm.text);
      await settings.set('label_height_mm', _labelControllers.heightMm.text);
      await settings.set(
        'label_margin_top_mm',
        _labelControllers.marginTopMm.text,
      );
      await settings.set(
        'label_margin_left_mm',
        _labelControllers.marginLeftMm.text,
      );
      await settings.set('label_gap_x_mm', _labelControllers.gapXMm.text);
      await settings.set('label_gap_y_mm', _labelControllers.gapYMm.text);
      if (mounted) {
        showAppToast(context, l10n.infoSaved);
      }
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _errorText = localizedMessage(l10n, e));
      }
    } catch (e, st) {
      AppLogger.error('settings', 'Failed saving printer settings', e, st);
      if (mounted) {
        setState(() => _errorText = l10n.errUnexpected);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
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
      error: (Object _, StackTrace _) =>
          Center(child: Text(l10n.errUnexpected)),
      data: (Map<String, String> values) {
        _sync(values);
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        l10n.printersNote,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: _loadingPrinters ? null : _refreshPrinters,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(l10n.printRefreshPrinters),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                PrinterPickerRow(
                  label: l10n.invoicePrinter,
                  value: _invoicePrinter,
                  installedPrinters: _installedPrinters,
                  testing: _testing,
                  onChanged: (String v) => setState(() => _invoicePrinter = v),
                  onTestPrint: () => _testPrint(_invoicePrinter, 'a4'),
                ),
                const SizedBox(height: 12),
                PrinterPickerRow(
                  label: l10n.receiptPrinter,
                  value: _receiptPrinter,
                  installedPrinters: _installedPrinters,
                  testing: _testing,
                  onChanged: (String v) => setState(() => _receiptPrinter = v),
                  onTestPrint: () => _testPrint(_receiptPrinter, 'receipt'),
                ),
                const SizedBox(height: 12),
                PrinterPickerRow(
                  label: l10n.labelPrinter,
                  value: _labelPrinter,
                  installedPrinters: _installedPrinters,
                  testing: _testing,
                  onChanged: (String v) => setState(() => _labelPrinter = v),
                  onTestPrint: () => _testPrint(_labelPrinter, 'label'),
                ),
                const SizedBox(height: 20),
                PrinterFormatControls(
                  receiptWidthMm: _receiptWidthMm,
                  afterSaveType: _afterSaveType,
                  onReceiptWidthChanged: (String v) =>
                      setState(() => _receiptWidthMm = v),
                  onAfterSaveTypeChanged: (String v) =>
                      setState(() => _afterSaveType = v),
                ),
                const SizedBox(height: 20),
                PrintersLabelGridSection(
                  controllers: _labelControllers,
                  onResetDefaults: () =>
                      setState(_labelControllers.resetToDefaults),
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
