import 'package:drift/drift.dart';

import 'auth_tables.dart';
import 'master_tables.dart';

/// Sales invoice headers.
@DataClassName('SalesInvoiceRow')
class SalesInvoices extends Table {
  @override
  String get tableName => 'sales_invoices';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get invoiceNo => text().unique()();
  TextColumn get invoiceDate => text()();
  IntColumn get partyId => integer().references(Parties, #id)();
  TextColumn get status => text()();
  IntColumn get subtotal => integer()();
  IntColumn get discountTotal => integer()();
  IntColumn get taxableTotal => integer()();
  IntColumn get cgstTotal => integer()();
  IntColumn get sgstTotal => integer()();
  IntColumn get igstTotal => integer()();
  IntColumn get roundOff => integer()();
  IntColumn get grandTotal => integer()();
  TextColumn get paymentMode => text()();
  TextColumn get notes => text()();
  IntColumn get createdBy => integer().references(Users, #id)();
  TextColumn get createdAt => text()();
  IntColumn get cancelledBy => integer().nullable()();
  TextColumn get cancelledAt => text().nullable()();
}

/// Sales invoice line items with snapshot pricing and tax totals.
@DataClassName('SalesInvoiceItemRow')
class SalesInvoiceItems extends Table {
  @override
  String get tableName => 'sales_invoice_items';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get invoiceId => integer().references(SalesInvoices, #id)();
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
  IntColumn get costPrice => integer()();
}
