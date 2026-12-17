import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../data/database.dart';
import '../../../services/tax_rate_service.dart';

/// Opens a dialog to add or edit a GST tax rate; returns `true` when saved.
Future<bool> showTaxRateDialog(
  BuildContext context,
  WidgetRef ref, {
  TaxRateRow? existing,
}) async {
  final bool? saved = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) =>
        _TaxRateDialog(ref: ref, existing: existing),
  );
  return saved ?? false;
}

class _TaxRateDialog extends StatefulWidget {
  const _TaxRateDialog({required this.ref, this.existing});

  final WidgetRef ref;
  final TaxRateRow? existing;

  @override
  State<_TaxRateDialog> createState() => _TaxRateDialogState();
}

class _TaxRateDialogState extends State<_TaxRateDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _percentController;

  bool _saving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final TaxRateRow? existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _percentController = TextEditingController(
      text: existing == null
          ? ''
          : formatTaxPercent(existing.percentX100).replaceAll('%', ''),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _percentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      final int percentX100 = parseTaxPercent(_percentController.text);
      final TaxRateService service = widget.ref.read(taxRateServiceProvider);
      final TaxRateRow? existing = widget.existing;
      if (existing == null) {
        await service.add(_nameController.text, percentX100);
      } else {
        await service.update(existing.id, _nameController.text, percentX100);
      }
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } on AppException catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _errorText = localizedMessage(l10n, e));
    } catch (e, st) {
      AppLogger.error('tax', 'Failed saving tax rate', e, st);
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
    final bool isEdit = widget.existing != null;

    return AlertDialog(
      title: Text(isEdit ? l10n.editTaxRate : l10n.addTaxRate),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              controller: _percentController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: l10n.taxPercent),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nameController,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(labelText: l10n.taxRateName),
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
