import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';

import '../../core/errors/app_exception.dart';
import '../../core/errors/app_messages.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/logging/app_logger.dart';
import '../../data/database.dart';
import '../../services/print_service.dart';
import '../../services/settings_service.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/print_preview_dialog.dart';
import 'label_print_dialog_rows.dart';

/// Dialog for configuring copies, price source, and start position for A4 barcode labels.
class LabelPrintDialog extends ConsumerStatefulWidget {
  const LabelPrintDialog({required this.items, super.key});

  final List<ItemRow> items;

  /// Opens the barcode label printing dialog for [items].
  static Future<void> show(
    BuildContext context, {
    required List<ItemRow> items,
  }) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext _) => LabelPrintDialog(items: items),
    );
  }

  @override
  ConsumerState<LabelPrintDialog> createState() => _LabelPrintDialogState();
}

class _LabelPrintDialogState extends ConsumerState<LabelPrintDialog> {
  final Map<int, TextEditingController> _copiesCtrl =
      <int, TextEditingController>{};
  final TextEditingController _startPosCtrl = TextEditingController(text: '1');
  bool _useMrp = false;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    for (final ItemRow item in widget.items) {
      _copiesCtrl[item.id] = TextEditingController(text: '1');
    }
  }

  @override
  void dispose() {
    for (final TextEditingController c in _copiesCtrl.values) {
      c.dispose();
    }
    _startPosCtrl.dispose();
    super.dispose();
  }

  int _stockCopies(ItemRow item) {
    final int whole = (item.stockQtyMilli / 1000).round();
    if (whole <= 0) return 1;
    return whole.clamp(1, kMaxLabelCopiesPerItem);
  }

  void _setAllCopiesToStock() {
    setState(() {
      for (final ItemRow item in widget.items) {
        _copiesCtrl[item.id]!.text = '${_stockCopies(item)}';
      }
    });
  }

  Future<({List<LabelRequest> requests, LabelLayout layout})>
  _buildInputs() async {
    final int startPos = int.tryParse(_startPosCtrl.text.trim()) ?? 0;
    final LabelLayout layout = await LabelLayout.fromSettings(
      ref.read(settingsServiceProvider),
      startPosition: startPos,
    );
    validateLabelLayout(layout);

    final List<LabelRequest> requests = <LabelRequest>[];
    for (final ItemRow item in widget.items) {
      final int? copies = int.tryParse(_copiesCtrl[item.id]!.text.trim());
      if (copies == null || copies < 1 || copies > kMaxLabelCopiesPerItem) {
        throw const AppException(
          'Label layout values are outside the allowed range.',
          key: 'errInvalidLabelSetting',
        );
      }
      requests.add(
        LabelRequest(itemId: item.id, copies: copies, useMrp: _useMrp),
      );
    }
    return (requests: requests, layout: layout);
  }

  Future<void> _onPreview() async {
    if (_printing) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      final inputs = await _buildInputs();
      final SettingsService settings = ref.read(settingsServiceProvider);
      final String printer = await settings.getString('default_label_printer');
      final LabelBuildResult result = await ref
          .read(printServiceProvider)
          .buildLabelSheet(inputs.requests, inputs.layout);
      if (!mounted) return;
      if (result.skippedItemNames.isNotEmpty) {
        showAppToast(
          context,
          l10n.labelsNoBarcodeWarning(result.skippedItemNames.join(', ')),
        );
      }
      await PrintPreviewDialog.show(
        context,
        build: () async => result.bytes,
        title: l10n.labelsDialogTitle,
        suggestedFileName: 'barcode_labels.pdf',
        printerName: printer,
        format: PdfPageFormat.a4,
      );
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    } catch (e, st) {
      AppLogger.error('print', 'Label preview failed', e, st);
      if (mounted) {
        showAppToast(context, l10n.errUnexpected, isError: true);
      }
    }
  }

  Future<void> _onPrint() async {
    if (_printing) return;
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() => _printing = true);
    try {
      final inputs = await _buildInputs();
      final List<String> skipped = await ref
          .read(printServiceProvider)
          .printLabels(inputs.requests, inputs.layout);
      if (!mounted) return;
      if (skipped.isNotEmpty) {
        showAppToast(context, l10n.labelsNoBarcodeWarning(skipped.join(', ')));
      } else {
        showAppToast(context, l10n.printSent);
      }
      Navigator.of(context).pop();
    } on AppException catch (e) {
      if (mounted) {
        showAppToast(context, localizedMessage(l10n, e), isError: true);
      }
    } catch (e, st) {
      AppLogger.error('print', 'Label print failed', e, st);
      if (mounted) {
        showAppToast(context, l10n.errUnexpected, isError: true);
      }
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<String> noBarcodeNames = widget.items
        .where((ItemRow i) => i.barcode.trim().isEmpty)
        .map((ItemRow i) => i.name)
        .toList();

    return AlertDialog(
      title: Text(l10n.labelsDialogTitle),
      content: SizedBox(
        width: 560,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            LabelPrintTopBar(
              useMrp: _useMrp,
              onUseMrpChanged: (bool v) => setState(() => _useMrp = v),
              onSetAllCopiesToStock: _setAllCopiesToStock,
            ),
            if (noBarcodeNames.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              MissingBarcodeBanner(names: noBarcodeNames),
            ],
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: widget.items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (BuildContext _, int idx) {
                  final ItemRow item = widget.items[idx];
                  return LabelItemConfigRow(
                    item: item,
                    copiesController: _copiesCtrl[item.id]!,
                    onCopiesFromStock: () {
                      setState(() {
                        _copiesCtrl[item.id]!.text = '${_stockCopies(item)}';
                      });
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                SizedBox(
                  width: 170,
                  child: TextField(
                    controller: _startPosCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.labelsStartPosition,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _printing ? null : () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        OutlinedButton.icon(
          onPressed: _printing ? null : _onPreview,
          icon: const Icon(Icons.visibility_outlined, size: 18),
          label: Text(l10n.printPreviewBtn),
        ),
        FilledButton.icon(
          onPressed: _printing ? null : _onPrint,
          icon: const Icon(Icons.print_outlined, size: 18),
          label: Text(l10n.printPrintBtn),
        ),
      ],
    );
  }
}
