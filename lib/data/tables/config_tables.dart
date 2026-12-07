import 'package:drift/drift.dart';

/// Business profile and invoice branding settings.
@DataClassName('CompanyRow')
class Company extends Table {
  @override
  String get tableName => 'company';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get address => text()();
  TextColumn get phone => text()();
  TextColumn get email => text()();
  TextColumn get gstin => text()();
  TextColumn get stateCode => text()();
  TextColumn get stateName => text()();
  TextColumn get logoPath => text().nullable()();
  TextColumn get invoiceFooter => text()();
  TextColumn get appName => text().withDefault(const Constant('AXIAL'))();
  TextColumn get appLogoPath => text().nullable()();
}

/// Key-value configuration settings.
@DataClassName('SettingRow')
class Settings extends Table {
  @override
  String get tableName => 'settings';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get key => text().unique()();
  TextColumn get value => text()();
}

/// Configured GST tax slabs stored as basis points (percent * 100).
@DataClassName('TaxRateRow')
class TaxRates extends Table {
  @override
  String get tableName => 'tax_rates';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get percentX100 => integer()();
  IntColumn get isActive => integer().withDefault(const Constant(1))();
}

/// Financial-year document numbering sequences.
@DataClassName('NumberSeriesRow')
class NumberSeries extends Table {
  @override
  String get tableName => 'number_series';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get docType => text()();
  TextColumn get prefix => text()();
  TextColumn get fyLabel => text()();
  IntColumn get nextNo => integer()();

  @override
  List<Set<Column<Object>>> get uniqueKeys => <Set<Column<Object>>>[
    <Column<Object>>{docType, fyLabel},
  ];
}
