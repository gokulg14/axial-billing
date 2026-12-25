import '../../../core/errors/app_exception.dart';
import '../../../data/database.dart';
import '../../../data/repositories/item_repository.dart';
import '../../../services/purchase_service.dart';
import '../../../services/tax_models.dart';
import '../../sales/providers/sales_draft_state.dart';

/// Immutable state for [PurchaseDraftNotifier].
class PurchaseDraftState {
  const PurchaseDraftState({
    required this.date,
    this.supplier,
    this.supplierInvoiceNo = '',
    this.lines = const <DraftLine>[],
    this.updateItemPrices = true,
    this.notes = '',
    this.editingPurchaseId,
    this.editingEntryNo,
    this.preview,
    this.previewError,
    this.saving = false,
    this.entryNoPreview,
  });

  final DateTime date;
  final PartyRow? supplier;
  final String supplierInvoiceNo;
  final List<DraftLine> lines;
  final bool updateItemPrices;
  final String notes;
  final int? editingPurchaseId;
  final String? editingEntryNo;
  final PurchasePreview? preview;
  final AppException? previewError;
  final bool saving;
  final String? entryNoPreview;

  bool get isEditing => editingPurchaseId != null;

  PurchaseDraftState copyWith({
    DateTime? date,
    PartyRow? supplier,
    bool clearSupplier = false,
    String? supplierInvoiceNo,
    List<DraftLine>? lines,
    bool? updateItemPrices,
    String? notes,
    int? editingPurchaseId,
    String? editingEntryNo,
    bool clearEditing = false,
    PurchasePreview? preview,
    bool clearPreview = false,
    AppException? previewError,
    bool clearPreviewError = false,
    bool? saving,
    String? entryNoPreview,
    bool clearEntryNoPreview = false,
  }) {
    return PurchaseDraftState(
      date: date ?? this.date,
      supplier: clearSupplier ? null : (supplier ?? this.supplier),
      supplierInvoiceNo: supplierInvoiceNo ?? this.supplierInvoiceNo,
      lines: lines ?? this.lines,
      updateItemPrices: updateItemPrices ?? this.updateItemPrices,
      notes: notes ?? this.notes,
      editingPurchaseId: clearEditing
          ? null
          : (editingPurchaseId ?? this.editingPurchaseId),
      editingEntryNo: clearEditing
          ? null
          : (editingEntryNo ?? this.editingEntryNo),
      preview: clearPreview ? null : (preview ?? this.preview),
      previewError: clearPreviewError
          ? null
          : (previewError ?? this.previewError),
      saving: saving ?? this.saving,
      entryNoPreview: clearEntryNoPreview
          ? null
          : (entryNoPreview ?? this.entryNoPreview),
    );
  }
}

/// Converts stored purchase lines into editable [DraftLine]s using current [discountMode].
Future<List<DraftLine>> buildPurchaseEditLines(
  PurchaseDetail detail,
  ItemRepository itemRepo,
  DiscountMode discountMode,
) async {
  final List<DraftLine> loaded = <DraftLine>[];
  for (final PurchaseInvoiceItemRow line in detail.lines) {
    final ItemRow item =
        (await itemRepo.findById(line.itemId)) ??
        ItemRow(
          id: line.itemId,
          name: line.itemName,
          code: null,
          barcode: '',
          hsn: line.hsn,
          unit: line.unit,
          purchasePrice: line.rate,
          sellingPrice: line.rate,
          mrp: line.rate,
          taxRateId: 1,
          stockQtyMilli: 0,
          reorderLevelMilli: 0,
          isActive: 1,
          createdAt: detail.purchase.createdAt,
        );
    loaded.add(
      DraftLine(
        item: item,
        qtyMilli: line.qtyMilli,
        rate: line.rate,
        discountValue: computeStoredDiscountForUi(
          qtyMilli: line.qtyMilli,
          rate: line.rate,
          discount: line.discount,
          discountMode: discountMode,
        ),
      ),
    );
  }
  return loaded;
}
