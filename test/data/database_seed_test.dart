import 'package:axial_billing/data/database.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'seeds walk-in customer, 3 tax rates, 26 settings, and no users or company',
    () async {
      final List<PartyRow> parties = await db.select(db.parties).get();
      expect(parties, hasLength(1));
      expect(parties.single.name, 'Walk-in Customer');
      expect(parties.single.type, 'customer');
      expect(parties.single.isWalkin, 1);

      final List<TaxRateRow> rates = await db.select(db.taxRates).get();
      expect(rates, hasLength(3));
      expect(
        rates.map((TaxRateRow r) => (r.name, r.percentX100)).toList(),
        <(String, int)>[('GST 0%', 0), ('GST 5%', 500), ('GST 18%', 1800)],
      );

      final List<SettingRow> settingsRows = await db.select(db.settings).get();
      final Map<String, String> settingsMap = <String, String>{
        for (final SettingRow row in settingsRows) row.key: row.value,
      };
      expect(settingsMap, <String, String>{
        'prices_include_tax': '0',
        'allow_negative_stock': '0',
        'discount_mode': 'percent',
        'round_off': '1',
        'purchase_by_user': '0',
        'language': 'en',
        'idle_lock_minutes': '0',
        'receipt_width_mm': '80',
        'sales_prefix': 'INV',
        'purchase_prefix': 'PUR',
        'default_invoice_printer': '',
        'default_receipt_printer': '',
        'default_label_printer': '',
        'backup_folder': '',
        'invoice_language': 'en',
        'print_after_save_type': 'a4',
        'label_columns': '3',
        'label_rows': '8',
        'label_width_mm': '70',
        'label_height_mm': '37',
        'label_margin_top_mm': '4.5',
        'label_margin_left_mm': '0',
        'label_gap_x_mm': '0',
        'label_gap_y_mm': '0',
        'support_name': '',
        'support_phone': '',
        'demo_safety_path': '',
      });

      expect(await db.select(db.users).get(), isEmpty);
      expect(await db.select(db.company).get(), isEmpty);
    },
  );

  test('running seedDefaults twice changes nothing', () async {
    // Trigger initial beforeOpen seeding.
    await db.select(db.settings).get();

    // Update one setting to verify existing values are not overwritten.
    await (db.update(db.settings)
          ..where(($SettingsTable s) => s.key.equals('sales_prefix')))
        .write(const SettingsCompanion(value: Value<String>('BILL')));

    await db.seedDefaults();

    expect(await db.select(db.parties).get(), hasLength(1));
    expect(await db.select(db.taxRates).get(), hasLength(3));
    final List<SettingRow> settingsRows = await db.select(db.settings).get();
    expect(settingsRows, hasLength(27));
    final SettingRow prefix = settingsRows.firstWhere(
      (SettingRow s) => s.key == 'sales_prefix',
    );
    expect(prefix.value, 'BILL');
  });
}
