import '../../../core/errors/app_exception.dart';
import '../../../data/database.dart';
import '../../../data/repositories/item_repository.dart';
import '../../../services/sales_service.dart';
import '../../../services/tax_models.dart';

/// Single editable line inside [SalesDraftState].
class DraftLine {
  const DraftLine({
    required this.item,
    required this.qtyMilli,
    required this.rate,
    this.discountValue = 0,
  });

  final ItemRow item;
  final int qtyMilli;
  final int rate;
  final int discountValue;

  DraftLine copyWith({int? qtyMilli, int? rate, int? discountValue}) {
    return DraftLine(
      item: item,
      qtyMilli: qtyMilli ?? this.qtyMilli,
      rate: rate ?? this.rate,
      discountValue: discountValue ?? this.discountValue,
    );
  }
}

/// Immutable state for [SalesDraftNotifier].
class SalesDraftState {
  const SalesDraftState({
    required this.date,
    this.party,
    this.lines = const <DraftLine>[],
    this.paymentMode = 'cash',
    this.notes = '',
    this.editingInvoiceId,
    this.editingInvoiceNo,
    this.originalQtyByItem = const <int, int>{},
    this.preview,
    this.previewError,
    this.saving = false,
    this.numberPreview,
  });

  final DateTime date;
  final PartyRow? party;
  final List<DraftLine> lines;
  final String paymentMode;
  final String notes;
  final int? editingInvoiceId;
  final String? editingInvoiceNo;
  final Map<int, int> originalQtyByItem;
  final SalesPreview? preview;
  final AppException? previewError;
  final bool saving;
  final String? numberPreview;

  bool get isEditing => editingInvoiceId != null;

  SalesDraftState copyWith({
    DateTime? date,
    PartyRow? party,
    bool clearParty = false,
    List<DraftLine>? lines,
    String? paymentMode,
    String? notes,
    int? editingInvoiceId,
    String? editingInvoiceNo,
    bool clearEditing = false,
    Map<int, int>? originalQtyByItem,
    SalesPreview? preview,
    bool clearPreview = false,
    AppException? previewError,
    bool clearPreviewError = false,
    bool? saving,
    String? numberPreview,
    bool clearNumberPreview = false,
  }) {
    return SalesDraftState(
      date: date ?? this.date,
      party: clearParty ? null : (party ?? this.party),
      lines: lines ?? this.lines,
      paymentMode: paymentMode ?? this.paymentMode,
      notes: notes ?? this.notes,
      editingInvoiceId: clearEditing
          ? null
          : (editingInvoiceId ?? this.editingInvoiceId),
      editingInvoiceNo: clearEditing
          ? null
          : (editingInvoiceNo ?? this.editingInvoiceNo),
      originalQtyByItem: originalQtyByItem ?? this.originalQtyByItem,
      preview: clearPreview ? null : (preview ?? this.preview),
      previewError: clearPreviewError
          ? null
          : (previewError ?? this.previewError),
      saving: saving ?? this.saving,
      numberPreview: clearNumberPreview
          ? null
          : (numberPreview ?? this.numberPreview),
    );
  }
}

/// Converts stored invoice lines into editable [DraftLine]s and original item qty map.
Future<({List<DraftLine> lines, Map<int, int> originalQtyByItem})>
buildEditDraftLines(
  InvoiceDetail detail,
  ItemRepository itemRepo,
  DiscountMode discountMode,
) async {
  final List<DraftLine> loaded = <DraftLine>[];
  final Map<int, int> origQty = <int, int>{};

  for (final SalesInvoiceItemRow line in detail.lines) {
    origQty[line.itemId] = (origQty[line.itemId] ?? 0) + line.qtyMilli;
    final ItemRow item =
        (await itemRepo.findById(line.itemId)) ??
        ItemRow(
          id: line.itemId,
          name: line.itemName,
          code: null,
          barcode: '',
          hsn: line.hsn,
          unit: line.unit,
          purchasePrice: line.costPrice,
          sellingPrice: line.rate,
          mrp: line.rate,
          taxRateId: 1,
          stockQtyMilli: 0,
          reorderLevelMilli: 0,
          isActive: 1,
          createdAt: detail.invoice.createdAt,
        );
    loaded.add(
      DraftLine(
        item: item,
        qtyMilli: line.qtyMilli,
        rate: line.rate,
        discountValue: storedDiscountForUi(line, discountMode),
      ),
    );
  }
  return (lines: loaded, originalQtyByItem: origQty);
}

/// Converts stored paise discount into active UI unit (`percentX100` or `paise`).
int storedDiscountForUi(SalesInvoiceItemRow line, DiscountMode discountMode) {
  return computeStoredDiscountForUi(
    qtyMilli: line.qtyMilli,
    rate: line.rate,
    discount: line.discount,
    discountMode: discountMode,
  );
}

/// Converts a stored [discount] in paise into UI unit (`percentX100` or `paise`) for [qtyMilli] @ [rate].
int computeStoredDiscountForUi({
  required int qtyMilli,
  required int rate,
  required int discount,
  required DiscountMode discountMode,
}) {
  if (discountMode == DiscountMode.amount) {
    return discount;
  }
  final BigInt gross =
      (BigInt.from(qtyMilli) * BigInt.from(rate)) ~/ BigInt.from(1000);
  if (gross <= BigInt.zero || discount <= 0) {
    return 0;
  }
  final BigInt num = BigInt.from(discount) * BigInt.from(10000);
  final BigInt q = num ~/ gross;
  final BigInt r = num % gross;
  final BigInt pct = r * BigInt.two >= gross ? q + BigInt.one : q;
  if (pct > BigInt.from(10000)) {
    return 10000;
  }
  return pct < BigInt.zero ? 0 : pct.toInt();
}
