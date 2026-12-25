import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/utils/dates.dart';
import '../../../data/database.dart';
import '../../../data/repositories/item_repository.dart';
import '../../../services/number_series_service.dart';
import '../../../services/party_service.dart';
import '../../../services/sales_service.dart';
import 'sales_draft_state.dart';
import 'sales_providers.dart';

export 'sales_draft_state.dart';

/// Manages an active or edited sales draft and keeps live [SalesService.preview]
/// totals in sync without accepting stale out-of-order responses.
class SalesDraftNotifier extends Notifier<SalesDraftState> {
  int _previewSeq = 0;
  int _initSeq = 0;

  @override
  SalesDraftState build() {
    final DateTime now = ref.read(clockProvider)();
    final DateTime today = DateTime(now.year, now.month, now.day);
    Future<void>.microtask(() {
      if (_initSeq == 0 && ref.mounted) {
        newInvoice();
      }
    });
    return SalesDraftState(date: today);
  }

  /// Starts a fresh invoice defaulted to today's date, Walk-in customer, and cash mode.
  Future<void> newInvoice() async {
    final int seq = ++_initSeq;
    _previewSeq++;
    final DateTime now = ref.read(clockProvider)();
    final DateTime today = DateTime(now.year, now.month, now.day);
    state = SalesDraftState(date: today);
    try {
      final PartyRow walkIn = await ref.read(partyServiceProvider).walkIn();
      final String nextNo = await ref
          .read(numberSeriesServiceProvider)
          .peek('sales', today);
      if (seq != _initSeq || !ref.mounted) {
        return;
      }
      state = state.copyWith(party: walkIn, numberPreview: nextNo);
    } on Exception {
      // Allow unauthenticated widget setup before login completes.
    }
  }

  /// Loads an existing [InvoiceDetail] into edit mode, crediting original item qty.
  Future<void> loadForEdit(InvoiceDetail detail) async {
    _initSeq++;
    _previewSeq++;
    final SalesUiSettings ui = await ref.read(salesUiSettingsProvider.future);
    final ({List<DraftLine> lines, Map<int, int> originalQtyByItem}) built =
        await buildEditDraftLines(
          detail,
          ref.read(itemRepositoryProvider),
          ui.discountMode,
        );
    if (!ref.mounted) {
      return;
    }
    state = SalesDraftState(
      date: DateTime.parse(detail.invoice.invoiceDate),
      party: detail.party,
      lines: built.lines,
      paymentMode: detail.invoice.paymentMode,
      notes: detail.invoice.notes,
      editingInvoiceId: detail.invoice.id,
      editingInvoiceNo: detail.invoice.invoiceNo,
      originalQtyByItem: built.originalQtyByItem,
      numberPreview: detail.invoice.invoiceNo,
    );
    await _recalculatePreview();
  }

  /// Sets customer and refreshes live GST calculation (CGST/SGST vs IGST).
  void setParty(PartyRow party) {
    state = state.copyWith(party: party);
    unawaited(_recalculatePreview());
  }

  /// Sets document date and updates the read-only FY number preview when creating.
  void setDate(DateTime date) {
    final DateTime clean = DateTime(date.year, date.month, date.day);
    state = state.copyWith(date: clean);
    if (!state.isEditing) {
      unawaited(_refreshNumberPreview(clean));
    }
    unawaited(_recalculatePreview());
  }

  /// Sets payment mode (`cash`, `upi`, `card`, or `credit`).
  void setPaymentMode(String mode) {
    state = state.copyWith(paymentMode: mode);
  }

  /// Updates invoice notes text.
  void setNotes(String notes) {
    state = state.copyWith(notes: notes);
  }

  /// Adds [item] (`+1` qty if already present, or new line of `1.000` at selling price).
  /// Throws `errTooManyLines` when adding beyond 200 lines.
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
      next.add(DraftLine(item: item, qtyMilli: 1000, rate: item.sellingPrice));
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

  /// Updates unit rate (`paise`) at [index].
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

  /// Clears the draft back to a fresh new invoice.
  Future<void> clear() => newInvoice();

  /// Returns `true` if any line exceeds available stock when negative stock is off.
  bool hasStockWarning({required bool allowNegativeStock}) {
    if (allowNegativeStock) return false;
    final Map<int, int> used = <int, int>{};
    for (final DraftLine line in state.lines) {
      used[line.item.id] = (used[line.item.id] ?? 0) + line.qtyMilli;
    }
    for (final DraftLine line in state.lines) {
      final int available =
          line.item.stockQtyMilli +
          (state.originalQtyByItem[line.item.id] ?? 0);
      if ((used[line.item.id] ?? 0) > available) return true;
    }
    return false;
  }

  /// Saves the draft via [SalesService.create] or [SalesService.update].
  Future<SalesInvoiceRow> save({bool confirmClockWarning = false}) async {
    final PartyRow? party = state.party;
    if (party == null) {
      throw const AppException('Party not found.', key: 'errPartyNotFound');
    }
    final SalesDraft draft = _toDraft(party.id);
    state = state.copyWith(saving: true);
    try {
      final SalesService salesService = ref.read(salesServiceProvider);
      final SalesInvoiceRow saved = state.isEditing
          ? await salesService.update(
              state.editingInvoiceId!,
              draft,
              confirmClockWarning: confirmClockWarning,
            )
          : await salesService.create(
              draft,
              confirmClockWarning: confirmClockWarning,
            );
      if (ref.mounted) {
        await newInvoice();
      }
      return saved;
    } finally {
      if (ref.mounted) {
        state = state.copyWith(saving: false);
      }
    }
  }

  SalesDraft _toDraft(int partyId) => SalesDraft(
    date: state.date,
    partyId: partyId,
    lines: state.lines
        .map(
          (DraftLine l) => SalesLineInput(
            itemId: l.item.id,
            qtyMilli: l.qtyMilli,
            rate: l.rate,
            discountValue: l.discountValue,
          ),
        )
        .toList(),
    paymentMode: state.paymentMode,
    notes: state.notes,
  );

  Future<void> _refreshNumberPreview(DateTime date) async {
    final int seq = ++_initSeq;
    try {
      final String nextNo = await ref
          .read(numberSeriesServiceProvider)
          .peek('sales', date);
      if (seq == _initSeq &&
          ref.mounted &&
          !state.isEditing &&
          isoDate(state.date) == isoDate(date)) {
        state = state.copyWith(numberPreview: nextNo);
      }
    } on Exception {
      // Ignore peek error before settings initialization.
    }
  }

  Future<void> _recalculatePreview() async {
    final int seq = ++_previewSeq;
    final PartyRow? party = state.party;
    if (state.lines.isEmpty || party == null) {
      state = state.copyWith(clearPreview: true, clearPreviewError: true);
      return;
    }
    try {
      final SalesPreview result = await ref
          .read(salesServiceProvider)
          .preview(_toDraft(party.id));
      if (seq != _previewSeq || !ref.mounted) return;
      state = state.copyWith(preview: result, clearPreviewError: true);
    } on AppException catch (e) {
      if (seq != _previewSeq || !ref.mounted) return;
      state = state.copyWith(previewError: e);
    }
  }
}

/// Persistent draft state for sales creation and editing (survives tab navigation).
final NotifierProvider<SalesDraftNotifier, SalesDraftState> salesDraftProvider =
    NotifierProvider<SalesDraftNotifier, SalesDraftState>(
      SalesDraftNotifier.new,
    );
