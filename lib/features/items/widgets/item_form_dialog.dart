import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/units.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/errors/app_messages.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/logging/app_logger.dart';
import '../../../data/database.dart';
import '../../../services/item_service.dart';
import '../../../services/tax_rate_service.dart';
import '../../../widgets/money_field.dart';
import '../../../widgets/qty_field.dart';
import 'item_form_fields.dart';

/// Opens the dialog to create or edit an item; returns `true` if any item was saved.
Future<bool> showItemFormDialog(
  BuildContext context,
  WidgetRef ref, {
  ItemRow? existing,
  String? initialBarcode,
}) async {
  final bool? changed = await showDialog<bool>(
    context: context,
    builder: (BuildContext dialogContext) => _ItemFormDialog(
      ref: ref,
      existing: existing,
      initialBarcode: initialBarcode,
    ),
  );
  return changed ?? false;
}

class _ItemFormDialog extends StatefulWidget {
  const _ItemFormDialog({
    required this.ref,
    this.existing,
    this.initialBarcode,
  });

  final WidgetRef ref;
  final ItemRow? existing;
  final String? initialBarcode;

  @override
  State<_ItemFormDialog> createState() => _ItemFormDialogState();
}

class _ItemFormDialogState extends State<_ItemFormDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _barcodeController = TextEditingController();
  final TextEditingController _hsnController = TextEditingController();
  final FocusNode _nameFocus = FocusNode();

  final GlobalKey<MoneyFieldState> _purchaseKey = GlobalKey<MoneyFieldState>();
  final GlobalKey<MoneyFieldState> _sellingKey = GlobalKey<MoneyFieldState>();
  final GlobalKey<MoneyFieldState> _mrpKey = GlobalKey<MoneyFieldState>();
  final GlobalKey<QtyFieldState> _openingKey = GlobalKey<QtyFieldState>();
  final GlobalKey<QtyFieldState> _reorderKey = GlobalKey<QtyFieldState>();

  String _unit = kUnits.first;
  int? _taxRateId;
  List<TaxRateRow> _taxRates = <TaxRateRow>[];
  int _purchasePrice = 0;
  int _sellingPrice = 0;
  int _mrp = 0;
  int _openingMilli = 0;
  int _reorderMilli = 0;

  bool _saving = false;
  bool _savedAny = false;
  String? _errorText;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final ItemRow? item = widget.existing;
    if (item != null) {
      _nameController.text = item.name;
      _codeController.text = item.code ?? '';
      _barcodeController.text = item.barcode;
      _hsnController.text = item.hsn;
      if (kUnits.contains(item.unit)) {
        _unit = item.unit;
      }
      _taxRateId = item.taxRateId;
      _purchasePrice = item.purchasePrice;
      _sellingPrice = item.sellingPrice;
      _mrp = item.mrp;
      _reorderMilli = item.reorderLevelMilli;
    } else if (widget.initialBarcode != null) {
      _barcodeController.text = widget.initialBarcode!;
    }
    Future<void>.microtask(_loadTaxRates);
  }

  Future<void> _loadTaxRates() async {
    final TaxRateService taxService = widget.ref.read(taxRateServiceProvider);
    final List<TaxRateRow> active = await taxService.list(activeOnly: true);
    final List<TaxRateRow> all = await taxService.list(activeOnly: false);
    final int? currentId = _taxRateId;
    if (currentId != null && !active.any((TaxRateRow r) => r.id == currentId)) {
      for (final TaxRateRow row in all) {
        if (row.id == currentId) {
          active.add(row);
          break;
        }
      }
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _taxRates = active;
      _taxRateId ??= active.isNotEmpty ? active.first.id : null;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _barcodeController.dispose();
    _hsnController.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _generateBarcode() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    try {
      final String generated = await widget.ref
          .read(itemServiceProvider)
          .generateBarcode();
      if (mounted) {
        _barcodeController.text = generated;
      }
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _errorText = localizedMessage(l10n, e));
      }
    }
  }

  Future<void> _save({required bool addAnother}) async {
    if (_saving || _taxRateId == null) {
      return;
    }
    final AppLocalizations l10n = AppLocalizations.of(context);
    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      final ItemInput input = ItemInput(
        name: _nameController.text,
        code: _codeController.text,
        barcode: _barcodeController.text,
        hsn: _hsnController.text,
        unit: _unit,
        purchasePrice: _purchasePrice,
        sellingPrice: _sellingPrice,
        mrp: _mrp,
        taxRateId: _taxRateId!,
        openingStockMilli: _openingMilli,
        reorderLevelMilli: _reorderMilli,
      );
      final ItemService service = widget.ref.read(itemServiceProvider);
      if (_isEdit) {
        await service.update(widget.existing!.id, input);
      } else {
        await service.create(input);
      }
      if (!mounted) {
        return;
      }
      _savedAny = true;
      if (addAnother && !_isEdit) {
        _resetForNext();
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(l10n.infoSaved)));
      } else {
        Navigator.of(context).pop(true);
      }
    } on AppException catch (e) {
      if (mounted) {
        setState(() => _errorText = localizedMessage(l10n, e));
      }
    } catch (e, st) {
      AppLogger.error('items', 'Failed saving item', e, st);
      if (mounted) {
        setState(() => _errorText = l10n.errUnexpected);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _resetForNext() {
    _nameController.clear();
    _codeController.clear();
    _barcodeController.clear();
    _hsnController.clear();
    _purchasePrice = 0;
    _sellingPrice = 0;
    _mrp = 0;
    _openingMilli = 0;
    _reorderMilli = 0;
    _purchaseKey.currentState?.setPaise(null);
    _sellingKey.currentState?.setPaise(null);
    _mrpKey.currentState?.setPaise(null);
    _openingKey.currentState?.setMilli(null);
    _reorderKey.currentState?.setMilli(null);
    _nameFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(_isEdit ? l10n.editItem : l10n.addItem),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: ItemFormFields(
            isEdit: _isEdit,
            saving: _saving,
            initialBarcode: widget.initialBarcode,
            nameController: _nameController,
            codeController: _codeController,
            barcodeController: _barcodeController,
            hsnController: _hsnController,
            nameFocus: _nameFocus,
            purchaseKey: _purchaseKey,
            sellingKey: _sellingKey,
            mrpKey: _mrpKey,
            openingKey: _openingKey,
            reorderKey: _reorderKey,
            unit: _unit,
            taxRateId: _taxRateId,
            taxRates: _taxRates,
            initialPurchasePrice: _purchasePrice,
            initialSellingPrice: _sellingPrice,
            initialMrp: _mrp,
            initialReorderMilli: _reorderMilli,
            errorText: _errorText,
            onGenerateBarcode: _generateBarcode,
            onUnitChanged: (String u) => setState(() => _unit = u),
            onTaxRateChanged: (int id) => setState(() => _taxRateId = id),
            onPurchaseChanged: (int? v) => _purchasePrice = v ?? 0,
            onSellingChanged: (int? v) => _sellingPrice = v ?? 0,
            onMrpChanged: (int? v) => _mrp = v ?? 0,
            onOpeningChanged: (int? v) => _openingMilli = v ?? 0,
            onReorderChanged: (int? v) => _reorderMilli = v ?? 0,
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: _saving
              ? null
              : () => Navigator.of(context).pop(_savedAny),
          child: Text(l10n.cancel),
        ),
        if (!_isEdit)
          OutlinedButton(
            onPressed: _saving ? null : () => _save(addAnother: true),
            child: Text(l10n.saveAndAddAnother),
          ),
        FilledButton(
          onPressed: _saving ? null : () => _save(addAnother: false),
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
