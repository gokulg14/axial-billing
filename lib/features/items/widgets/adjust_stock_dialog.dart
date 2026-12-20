import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/utils/qty.dart';
import '../../../data/database.dart';
import '../../../services/item_service.dart';
import '../../../widgets/qty_field.dart';

/// Opens a dialog to set the physical stock quantity for [item] with a required note.
Future<bool> showAdjustStockDialog(
  BuildContext context,
  WidgetRef ref,
  ItemRow item,
) async {
  final bool? adjusted = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) =>
        _AdjustStockDialog(ref: ref, item: item),
  );
  return adjusted ?? false;
}

class _AdjustStockDialog extends StatefulWidget {
  const _AdjustStockDialog({required this.ref, required this.item});

  final WidgetRef ref;
  final ItemRow item;

  @override
  State<_AdjustStockDialog> createState() => _AdjustStockDialogState();
}

class _AdjustStockDialogState extends State<_AdjustStockDialog> {
  final TextEditingController _noteController = TextEditingController();
  late int? _newQtyMilli = widget.item.stockQtyMilli;
  bool _saving = false;
  String? _errorText;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int? target = _newQtyMilli;
    if (target == null) {
      setState(() => _errorText = l10n.errRequired(l10n.newStock));
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      await widget.ref
          .read(itemServiceProvider)
          .adjustStock(widget.item.id, target, _noteController.text);
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _errorText = localizedMessage(l10n, e));
      }
    } catch (e, st) {
      AppLogger.error('stock', 'Failed adjusting stock', e, st);
      if (mounted) {
        setState(() => _errorText = l10n.errUnexpected);
      }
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

    return AlertDialog(
      title: Text('${l10n.adjustStock} — ${widget.item.name}'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              '${l10n.currentStock}: ${formatQty(widget.item.stockQtyMilli)} ${widget.item.unit}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            QtyField(
              label: l10n.newStock,
              autofocus: true,
              initialMilli: widget.item.stockQtyMilli,
              suffixText: widget.item.unit,
              onChanged: (int? milli) => _newQtyMilli = milli,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(labelText: l10n.noteLabel),
            ),
            if (_errorText != null) ...<Widget>[
              const SizedBox(height: 12),
              Text(_errorText!, style: TextStyle(color: colors.error)),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
