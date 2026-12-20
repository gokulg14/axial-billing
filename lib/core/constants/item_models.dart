import '../../data/database.dart';

/// Input payload for creating or updating an item.
class ItemInput {
  const ItemInput({
    required this.name,
    this.code,
    this.barcode,
    required this.hsn,
    required this.unit,
    required this.purchasePrice,
    required this.sellingPrice,
    required this.mrp,
    required this.taxRateId,
    this.openingStockMilli = 0,
    this.reorderLevelMilli = 0,
  });

  final String name;
  final String? code;
  final String? barcode;
  final String hsn;
  final String unit;
  final int purchasePrice;
  final int sellingPrice;
  final int mrp;
  final int taxRateId;
  final int openingStockMilli;
  final int reorderLevelMilli;
}

/// Stock movement entry paired with its running item balance (milli-units).
class StockMovementEntry {
  const StockMovementEntry({
    required this.movement,
    required this.balanceMilli,
  });

  final StockMovementRow movement;
  final int balanceMilli;
}
