import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/dates.dart';
import '../../../data/database.dart';
import '../../../data/repositories/item_repository.dart';
import '../../../services/number_series_service.dart';
import '../../../services/purchase_service.dart';
import '../../sales/providers/sales_draft_state.dart';
import 'purchase_draft_state.dart';
import 'purchase_providers.dart';

export '../../sales/providers/sales_draft_state.dart' show DraftLine;
export 'purchase_draft_state.dart';

/// Manages an active or edited purchase draft and keeps live [PurchaseService.preview]
/// totals in sync without accepting stale out-of-order responses.
class PurchaseDraftNotifier extends Notifier<PurchaseDraftState> {
  int _previewSeq = 0;
  int _initSeq = 0;

  @override
  PurchaseDraftState build() {
    final DateTime now = ref.read(clockProvider)();
    final DateTime today = DateTime(now.year, now.month, now.day);
    Future<void>.microtask(() {
      if (_initSeq == 0 && ref.mounted) {
        newPurchase();
      }
    });
    return PurchaseDraftState(date: today);
  }

  /// Starts a fresh purchase draft with today's date, `updateItemPrices` on, and no supplier.
  Future<void> newPurchase() async {
    final int seq = ++_initSeq;
    _previewSeq++;
    final DateTime now = ref.read(clockProvider)();
    final DateTime today = DateTime(now.year, now.month, now.day);
    state = PurchaseDraftState(date: today);
    try {
      final String nextNo = await ref
          .read(numberSeriesServiceProvider)
          .peek('purchase', today);
      if (seq != _initSeq || !ref.mounted) {
        return;
      }
      state = state.copyWith(entryNoPreview: nextNo);
    } on Exception {
      // Allow widget setup before settings initialization.
    }
  }

  /// Loads an existing [PurchaseDetail] into edit mode with `updateItemPrices` disabled.
  Future<void> loadForEdit(PurchaseDetail detail) async {
    _initSeq++;
    _previewSeq++;
    final SalesUiSettings ui = await ref.read(salesUiSettingsProvider.future);
    final List<DraftLine> loaded = await buildPurchaseEditLines(
      detail,
      ref.read(itemRepositoryProvider),
      ui.discountMode,
    );
    if (!ref.mounted) {
      return;
    }
    state = PurchaseDraftState(
      date: DateTime.parse(detail.purchase.invoiceDate),
      supplier: detail.supplier,
      supplierInvoiceNo: detail.purchase.supplierInvoiceNo,
      lines: loaded,
      updateItemPrices: false,
      notes: detail.purchase.notes,
      editingPurchaseId: detail.purchase.id,
      editingEntryNo: detail.purchase.entryNo,
      entryNoPreview: detail.purchase.entryNo,
    );
    await _recalculatePreview();
  }

  /// Sets supplier and refreshes live GST calculation (CGST/SGST vs IGST).
  void setSupplier(PartyRow supplier) {
    state = state.copyWith(supplier: supplier);
    unawaited(_recalculatePreview());
  }

  /// Sets document date and updates the read-only FY entry number preview when creating.
  void setDate(DateTime date) {
    final DateTime clean = DateTime(date.year, date.month, date.day);
    state = state.copyWith(date: clean);
    if (!state.isEditing) {
      unawaited(_refreshNumberPreview(clean));
    }
    unawaited(_recalculatePreview());
  }

  /// Updates the supplier's bill/invoice number.
  void setSupplierInvoiceNo(String value) {
    state = state.copyWith(supplierInvoiceNo: value);
  }

  /// Updates optional purchase notes.
  void setNotes(String value) {
    state = state.copyWith(notes: value);
  }

  /// Toggles whether saving a new purchase updates each item's stored purchase price.
  void setUpdateItemPrices(bool value) {
    state = state.copyWith(updateItemPrices: value);
  }

  /// Adds [item] (`+1` qty if present, or a new line of `1.000` defaulted to `purchasePrice`).
  /// Throws `errTooManyLines` when adding beyond 200 distinct items.
  void addItem(ItemRow item) {
    final int idx = state.lines.indexWhere(
      (DraftLine l) => l.item.id == item.id,
    );
    final List<DraftLine> next = List<DraftLine>.from(state.lines);
    if (idx >= 0) {
      next[idx] = next[idx].copyWith(qtyMilli: next[idx].qtyMilli + 1000);
    } else {
      if (next.length >= 200) {
        throw const AppException(
          'At most 200 items can be added to a document.',
          key: 'errTooManyLines',
        );
      }
      next.add(DraftLine(item: item, qtyMilli: 1000, rate: item.purchasePrice));
    }
    state = state.copyWith(lines: next);
    unawaited(_recalculatePreview());
  }

  /// Updates quantity (`milli`) at [index].
  void setQty(int index, int qtyMilli) {
    if (index < 0 || index >= state.lines.length) return;
    final List<DraftLine> next = List<DraftLine>.from(state.lines);
    next[index] = next[index].copyWith(qtyMilli: qtyMilli);
    state = state.copyWith(lines: next);
    unawaited(_recalculatePreview());
  }

  /// Updates unit cost rate (`paise`) at [index].
  void setRate(int index, int rate) {
    if (index < 0 || index >= state.lines.length) return;
    final List<DraftLine> next = List<DraftLine>.from(state.lines);
    next[index] = next[index].copyWith(rate: rate);
    state = state.copyWith(lines: next);
    unawaited(_recalculatePreview());
  }

  /// Updates line discount (`percentX100` or `paise`) at [index].
  void setDiscount(int index, int discountValue) {
    if (index < 0 || index >= state.lines.length) return;
    final List<DraftLine> next = List<DraftLine>.from(state.lines);
    next[index] = next[index].copyWith(discountValue: discountValue);
    state = state.copyWith(lines: next);
    unawaited(_recalculatePreview());
  }

  /// Removes line at [index] and recalculates totals.
  void removeLine(int index) {
    if (index < 0 || index >= state.lines.length) return;
    final List<DraftLine> next = List<DraftLine>.from(state.lines)
      ..removeAt(index);
    state = state.copyWith(lines: next);
    unawaited(_recalculatePreview());
  }

  /// Clears the draft back to a fresh purchase.
  Future<void> clear() => newPurchase();

  /// Saves the draft via [PurchaseService.create] or [PurchaseService.update].
  Future<PurchaseInvoiceRow> save({bool confirmClockWarning = false}) async {
    final PartyRow? supplier = state.supplier;
    if (supplier == null) {
      throw const AppException('Party not found.', key: 'errPartyNotFound');
    }
    final PurchaseDraft draft = _toDraft(supplier.id, state.supplierInvoiceNo);
    state = state.copyWith(saving: true);
    try {
      final PurchaseService service = ref.read(purchaseServiceProvider);
      final PurchaseInvoiceRow saved = state.isEditing
          ? await service.update(
              state.editingPurchaseId!,
              draft,
              confirmClockWarning: confirmClockWarning,
            )
          : await service.create(
              draft,
              confirmClockWarning: confirmClockWarning,
            );
      if (ref.mounted) {
        await newPurchase();
      }
      return saved;
    } finally {
      if (ref.mounted) {
        state = state.copyWith(saving: false);
      }
    }
  }

  PurchaseDraft _toDraft(int supplierId, String supplierInvoiceNo) =>
      PurchaseDraft(
        date: state.date,
        supplierId: supplierId,
        supplierInvoiceNo: supplierInvoiceNo,
        lines: state.lines
            .map(
              (DraftLine l) => PurchaseLineInput(
                itemId: l.item.id,
                qtyMilli: l.qtyMilli,
                rate: l.rate,
                discountValue: l.discountValue,
              ),
            )
            .toList(),
        updateItemPrices: state.updateItemPrices,
        notes: state.notes,
      );

  Future<void> _refreshNumberPreview(DateTime date) async {
    final int seq = ++_initSeq;
    try {
      final String nextNo = await ref
          .read(numberSeriesServiceProvider)
          .peek('purchase', date);
      if (seq == _initSeq &&
          ref.mounted &&
          !state.isEditing &&
          isoDate(state.date) == isoDate(date)) {
        state = state.copyWith(entryNoPreview: nextNo);
      }
    } on Exception {
      // Ignore peek error before settings initialization.
    }
  }

  Future<void> _recalculatePreview() async {
    final int seq = ++_previewSeq;
    final PartyRow? supplier = state.supplier;
    if (state.lines.isEmpty || supplier == null) {
      state = state.copyWith(clearPreview: true, clearPreviewError: true);
      return;
    }
    try {
      final String previewInvNo = state.supplierInvoiceNo.trim().isEmpty
          ? 'PREVIEW'
          : state.supplierInvoiceNo;
      final PurchasePreview result = await ref
          .read(purchaseServiceProvider)
          .preview(_toDraft(supplier.id, previewInvNo));
      if (seq != _previewSeq || !ref.mounted) return;
      state = state.copyWith(preview: result, clearPreviewError: true);
    } on AppException catch (e) {
      if (seq != _previewSeq || !ref.mounted) return;
      state = state.copyWith(previewError: e);
    }
  }
}

/// Persistent draft state for purchase creation and editing (survives tab navigation).
final NotifierProvider<PurchaseDraftNotifier, PurchaseDraftState>
purchaseDraftProvider =
    NotifierProvider<PurchaseDraftNotifier, PurchaseDraftState>(
      PurchaseDraftNotifier.new,
    );
