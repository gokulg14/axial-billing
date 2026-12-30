import 'dart:async';

import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/data/repositories/item_repository.dart';
import 'package:axial_billing/features/sales/providers/sales_draft_notifier.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/number_series_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:axial_billing/services/stock_service.dart';
import 'package:axial_billing/services/tax_models.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _OutOfOrderSalesService extends SalesService {
  _OutOfOrderSalesService(
    super.db,
    super.stock,
    super.numbers,
    super.audit,
    super.tax,
    super.settings,
    super.company, {
    super.clock,
  });

  int callCount = 0;
  final Completer<SalesPreview> firstCompleter = Completer<SalesPreview>();
  final Completer<SalesPreview> secondCompleter = Completer<SalesPreview>();

  @override
  Future<SalesPreview> preview(SalesDraft draft) {
    callCount++;
    if (callCount == 1) {
      return firstCompleter.future;
    }
    if (callCount == 2) {
      return secondCompleter.future;
    }
    return super.preview(draft);
  }
}

void main() {
  late AppDatabase db;
  late DateTime currentClock;
  late ItemRow itemA;
  late ItemRow itemB;
  late PartyRow ravi;
  late PartyRow meera;

  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin',
    fullName: 'Admin',
    role: Role.admin,
    mustChangePassword: false,
  );

  Future<ProviderContainer> setupEnv({SalesService? customSalesService}) async {
    currentClock = DateTime(2026, 12, 17, 11, 0);
    db = AppDatabase(NativeDatabase.memory());
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => currentClock),
        if (customSalesService != null)
          salesServiceProvider.overrideWithValue(customSalesService),
      ],
    );
    addTearDown(() async {
      Session.current = null;
      container.dispose();
      await db.close();
    });

    await db
        .into(db.users)
        .insert(
          UsersCompanion.insert(
            id: const Value<int>(1),
            username: 'admin',
            passwordHash: 'pbkdf2\$1\$AA==\$AA==',
            fullName: 'Admin',
            role: 'admin',
            createdAt: '2026-12-17T10:00:00',
          ),
        );
    Session.current = adminUser;

    await container
        .read(companyServiceProvider)
        .save(
          const CompanyRow(
            id: 1,
            name: 'Test Shop',
            address: 'Kochi',
            phone: '',
            email: '',
            gstin: '32AAAAA0000A1Z5',
            stateCode: '32',
            stateName: 'Kerala',
            logoPath: null,
            invoiceFooter: '',
            appName: 'AXIAL',
            appLogoPath: null,
          ),
        );

    final ItemService items = container.read(itemServiceProvider);
    itemA = await items.create(
      const ItemInput(
        name: 'T-A',
        code: 'TA',
        hsn: '1234',
        unit: 'Nos',
        purchasePrice: 5000,
        sellingPrice: 10000,
        mrp: 10000,
        taxRateId: 3,
        openingStockMilli: 10000,
      ),
    );
    itemB = await items.create(
      const ItemInput(
        name: 'T-B',
        code: 'TB',
        hsn: '5678',
        unit: 'Nos',
        purchasePrice: 20000,
        sellingPrice: 25050,
        mrp: 25050,
        taxRateId: 2,
        openingStockMilli: 20000,
      ),
    );
    final PartyService parties = container.read(partyServiceProvider);
    ravi = await parties.create(
      const PartyInput(type: 'customer', name: 'Ravi', stateCode: '32'),
    );
    meera = await parties.create(
      const PartyInput(
        type: 'customer',
        name: 'Meera Traders',
        stateCode: '33',
        gstin: '33AAAAA0000A1Z5',
      ),
    );

    await container.read(salesDraftProvider.notifier).newInvoice();
    return container;
  }

  test('adding same item merges qty, totals match SalesService.preview, removing recalculates, save resets and advances number', () async {
    final ProviderContainer container = await setupEnv();
    final SalesDraftNotifier notifier = container.read(
      salesDraftProvider.notifier,
    );

    expect(
      container.read(salesDraftProvider).numberPreview,
      'INV/2026-27/0001',
    );

    notifier.addItem(itemA);
    notifier.addItem(itemA);
    await pumpEventQueue();

    SalesDraftState state = container.read(salesDraftProvider);
    expect(state.lines, hasLength(1));
    expect(state.lines.first.qtyMilli, 2000);

    final SalesPreview expected = await container
        .read(salesServiceProvider)
        .preview(
          SalesDraft(
            date: currentClock,
            partyId: state.party!.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 2000, rate: 10000),
            ],
          ),
        );
    expect(state.preview?.totals.grandTotal, expected.totals.grandTotal);
    expect(state.preview?.totals.cgst, 1800);
    expect(state.preview?.totals.sgst, 1800);

    notifier.addItem(itemB);
    notifier.setParty(meera);
    await pumpEventQueue();
    state = container.read(salesDraftProvider);
    expect(state.lines, hasLength(2));
    expect(state.preview?.totals.igst, isPositive);

    notifier.removeLine(1);
    await pumpEventQueue();
    state = container.read(salesDraftProvider);
    expect(state.lines, hasLength(1));
    expect(state.preview?.totals.igst, 3600);

    final SalesInvoiceRow saved = await notifier.save();
    expect(saved.invoiceNo, 'INV/2026-27/0001');
    final SalesDraftState resetState = container.read(salesDraftProvider);
    expect(resetState.lines, isEmpty);
    expect(resetState.numberPreview, 'INV/2026-27/0002');
  });

  test('ignores out-of-order stale preview responses', () async {
    currentClock = DateTime(2026, 12, 17, 11, 0);
    final AppDatabase localDb = AppDatabase(NativeDatabase.memory());
    late _OutOfOrderSalesService fakeSales;
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(localDb),
        clockProvider.overrideWithValue(() => currentClock),
        salesServiceProvider.overrideWith((Ref ref) {
          fakeSales = _OutOfOrderSalesService(
            ref.watch(appDatabaseProvider),
            ref.watch(stockServiceProvider),
            ref.watch(numberSeriesServiceProvider),
            ref.watch(auditServiceProvider),
            ref.watch(taxServiceProvider),
            ref.watch(settingsServiceProvider),
            ref.watch(companyServiceProvider),
            clock: ref.watch(clockProvider),
          );
          return fakeSales;
        }),
      ],
    );
    addTearDown(() async {
      Session.current = null;
      container.dispose();
      await localDb.close();
    });

    await localDb
        .into(localDb.users)
        .insert(
          UsersCompanion.insert(
            id: const Value<int>(1),
            username: 'admin',
            passwordHash: 'pbkdf2\$1\$AA==\$AA==',
            fullName: 'Admin',
            role: 'admin',
            createdAt: '2026-12-17T10:00:00',
          ),
        );
    Session.current = adminUser;
    await container
        .read(companyServiceProvider)
        .save(
          const CompanyRow(
            id: 1,
            name: 'Test Shop',
            address: 'Kochi',
            phone: '',
            email: '',
            gstin: '32AAAAA0000A1Z5',
            stateCode: '32',
            stateName: 'Kerala',
            logoPath: null,
            invoiceFooter: '',
            appName: 'AXIAL',
            appLogoPath: null,
          ),
        );
    final ItemRow item = await container
        .read(itemServiceProvider)
        .create(
          const ItemInput(
            name: 'T-A',
            code: 'TA',
            hsn: '1234',
            unit: 'Nos',
            purchasePrice: 5000,
            sellingPrice: 10000,
            mrp: 10000,
            taxRateId: 3,
            openingStockMilli: 10000,
          ),
        );

    final SalesDraftNotifier notifier = container.read(
      salesDraftProvider.notifier,
    );
    container.read(salesServiceProvider);
    await notifier.newInvoice();

    notifier.addItem(item); // call #1
    notifier.setQty(0, 2000); // call #2

    // Complete newer #2 first with 23600, then stale #1 with 11800.
    fakeSales.secondCompleter.complete(
      const SalesPreview(
        lines: <LineResult>[],
        totals: InvoiceTotals(
          subtotal: 20000,
          discountTotal: 0,
          taxableTotal: 20000,
          cgst: 1800,
          sgst: 1800,
          igst: 0,
          roundOff: 0,
          grandTotal: 23600,
        ),
      ),
    );
    await pumpEventQueue();
    expect(
      container.read(salesDraftProvider).preview?.totals.grandTotal,
      23600,
    );

    fakeSales.firstCompleter.complete(
      const SalesPreview(
        lines: <LineResult>[],
        totals: InvoiceTotals(
          subtotal: 10000,
          discountTotal: 0,
          taxableTotal: 10000,
          cgst: 900,
          sgst: 900,
          igst: 0,
          roundOff: 0,
          grandTotal: 11800,
        ),
      ),
    );
    await pumpEventQueue();
    expect(
      container.read(salesDraftProvider).preview?.totals.grandTotal,
      23600,
    );
  });

  test('201st line throws errTooManyLines, stock warning & edit-mode allowance, edit keeps number, and errClockWrong confirmation', () async {
    final ProviderContainer container = await setupEnv();
    final SalesDraftNotifier notifier = container.read(
      salesDraftProvider.notifier,
    );

    // 200 distinct items succeed; 201st fails.
    for (int i = 0; i < 200; i++) {
      notifier.addItem(itemA.copyWith(id: i + 1000, name: 'Item $i'));
    }
    expect(container.read(salesDraftProvider).lines, hasLength(200));
    expect(
      () => notifier.addItem(itemB.copyWith(id: 9999, name: 'Item 201')),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errTooManyLines',
        ),
      ),
    );

    await notifier.newInvoice();
    notifier.setParty(ravi);
    notifier.addItem(itemA); // stock 10
    notifier.setQty(0, 11000); // > 10 -> warning
    expect(notifier.hasStockWarning(allowNegativeStock: false), isTrue);

    notifier.setQty(0, 6000);
    expect(notifier.hasStockWarning(allowNegativeStock: false), isFalse);
    final SalesInvoiceRow created = await notifier.save();
    expect(created.invoiceNo, 'INV/2026-27/0001');

    // Now itemA stock is 4. Loading invoice (which took 6) gives available = 4 + 6 = 10.
    final InvoiceDetail detail = await container
        .read(salesServiceProvider)
        .get(created.id);
    await notifier.loadForEdit(detail);
    expect(
      container.read(salesDraftProvider).numberPreview,
      'INV/2026-27/0001',
    );
    notifier.setQty(0, 10000);
    expect(notifier.hasStockWarning(allowNegativeStock: false), isFalse);
    notifier.setQty(0, 11000);
    expect(notifier.hasStockWarning(allowNegativeStock: false), isTrue);
    notifier.setQty(0, 8000);
    final SalesInvoiceRow edited = await notifier.save();
    expect(edited.invoiceNo, 'INV/2026-27/0001');
    expect(
      (await container.read(itemRepositoryProvider).findById(itemA.id))!
          .stockQtyMilli,
      2000,
    );

    // Move clock backwards -> save throws errClockWrong without confirm, succeeds with confirmClockWarning: true.
    currentClock = DateTime(2026, 12, 10);
    await notifier.newInvoice();
    notifier.addItem(itemB);
    await pumpEventQueue();
    await expectLater(
      notifier.save(),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errClockWrong',
        ),
      ),
    );
    final SalesInvoiceRow confirmed = await notifier.save(
      confirmClockWarning: true,
    );
    expect(confirmed.invoiceNo, 'INV/2026-27/0002');
  });

  test(
    'repeat scans of the same item add 1 unit (1000 milli) per scan',
    () async {
      final ProviderContainer container = await setupEnv();
      final SalesDraftNotifier notifier = container.read(
        salesDraftProvider.notifier,
      );
      await notifier.newInvoice();
      notifier.addItem(itemA);
      notifier.addItem(itemA);
      notifier.addItem(itemA);
      await pumpEventQueue();

      final SalesDraftState state = container.read(salesDraftProvider);
      expect(state.lines, hasLength(1));
      expect(state.lines.single.qtyMilli, 3000);
    },
  );
}
