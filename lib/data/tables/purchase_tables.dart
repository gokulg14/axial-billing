import 'package:drift/drift.dart';

import 'auth_tables.dart';
import 'master_tables.dart';

/// Purchase invoice headers.
@DataClassName('PurchaseInvoiceRow')
class PurchaseInvoices extends Table {
  @override
  String get tableName => 'purchase_invoices';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get entryNo => text().unique()();
  IntColumn get supplierId => integer().references(Parties, #id)();
  TextColumn get supplierInvoiceNo => text()();
  TextColumn get invoiceDate => text()();
  TextColumn get status => text()();
  IntColumn get subtotal => integer()();
  IntColumn get discountTotal => integer()();
  IntColumn get taxableTotal => integer()();
  IntColumn get cgstTotal => integer()();
  IntColumn get sgstTotal => integer()();
  IntColumn get igstTotal => integer()();
  IntColumn get roundOff => integer()();
  IntColumn get grandTotal => integer()();
  TextColumn get notes => text()();
  IntColumn get createdBy => integer().references(Users, #id)();
  TextColumn get createdAt => text()();
  IntColumn get cancelledBy => integer().nullable()();
  TextColumn get cancelledAt => text().nullable()();
}

/// Purchase invoice line items.
@DataClassName('PurchaseInvoiceItemRow')
class PurchaseInvoiceItems extends Table {
  @override
  String get tableName => 'purchase_invoice_items';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get purchaseId => integer().references(PurchaseInvoices, #id)();
  IntColumn get itemId => integer().references(Items, #id)();
  TextColumn get itemName => text()();
  TextColumn get hsn => text()();
  TextColumn get unit => text()();
  IntColumn get qtyMilli => integer()();
  IntColumn get rate => integer()();
  IntColumn get discount => integer()();
  IntColumn get taxPercentX100 => integer()();
  IntColumn get taxable => integer()();
  IntColumn get cgst => integer()();
  IntColumn get sgst => integer()();
  IntColumn get igst => integer()();
  IntColumn get lineTotal => integer()();
}
