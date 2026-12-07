import 'package:drift/drift.dart';

import 'config_tables.dart';

/// Inventory items with prices in paise and stock in milli-units.
@DataClassName('ItemRow')
class Items extends Table {
  @override
  String get tableName => 'items';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get code => text().nullable()();
  TextColumn get barcode => text().unique()();
  TextColumn get hsn => text()();
  TextColumn get unit => text()();
  IntColumn get purchasePrice => integer()();
  IntColumn get sellingPrice => integer()();
  IntColumn get mrp => integer()();
  IntColumn get taxRateId => integer().references(TaxRates, #id)();
  IntColumn get stockQtyMilli => integer().withDefault(const Constant(0))();
  IntColumn get reorderLevelMilli => integer().withDefault(const Constant(0))();
  IntColumn get isActive => integer().withDefault(const Constant(1))();
  TextColumn get createdAt => text()();
}

/// Customers and suppliers.
@DataClassName('PartyRow')
class Parties extends Table {
  @override
  String get tableName => 'parties';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()();
  TextColumn get name => text()();
  TextColumn get phone => text()();
  TextColumn get address => text()();
  TextColumn get stateCode => text()();
  TextColumn get gstin => text()();
  IntColumn get isWalkin => integer().withDefault(const Constant(0))();
  IntColumn get isActive => integer().withDefault(const Constant(1))();
}
