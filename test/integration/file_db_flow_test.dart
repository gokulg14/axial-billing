import 'dart:io';

import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/data/repositories/item_repository.dart';
import 'package:axial_billing/data/repositories/party_repository.dart';
import 'package:axial_billing/data/repositories/purchase_repository.dart';
import 'package:axial_billing/data/repositories/sales_repository.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/purchase_service.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  test(
    'full M1-M6 billing flow persists cleanly across file DB reopen',
    () async {
      final Directory tempDir = await Directory.systemTemp.createTemp(
        'axial_e2e_file_db_',
      );
      addTearDown(() async {
        Session.current = null;
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final File dbFile = File(p.join(tempDir.path, 'axial_e2e.db'));
      final DateTime fixedClock = DateTime(2026, 11, 23, 10, 30);

      AppDatabase openFileDb() => AppDatabase(NativeDatabase(dbFile));
      ProviderContainer makeContainer(AppDatabase database) =>
          ProviderContainer(
            overrides: [
              appDatabaseProvider.overrideWithValue(database),
              clockProvider.overrideWithValue(() => fixedClock),
              passwordHasherProvider.overrideWithValue(
                const PasswordHasher(iterations: 100, useIsolate: false),
              ),
            ],
          );

      AppDatabase db = openFileDb();
      ProviderContainer container = makeContainer(db);
      try {
        // Trigger opening and verify SQLite pragmas on the real file database.
        final String journalMode =
            (await db.customSelect('PRAGMA journal_mode').getSingle())
                .data
                .values
                .first
                .toString();
        final int foreignKeys =
            (await db.customSelect('PRAGMA foreign_keys').getSingle())
                    .data
                    .values
                    .first
                as int;
        final int synchronous =
            (await db.customSelect('PRAGMA synchronous').getSingle())
                    .data
                    .values
                    .first
                as int;
        expect(journalMode.toLowerCase(), 'wal');
        expect(foreignKeys, 1);
        expect(synchronous, 2);

        final AppUser admin = await container
            .read(authServiceProvider)
            .createFirstAdmin('admin', 'Shop Admin', 'AdminPass@123');
        Session.current = admin;
        expect(admin.role, Role.admin);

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

        final ItemRow itemA = await container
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
                taxRateId: 3, // 18%
                openingStockMilli: 10000,
              ),
            );
        expect(itemA.stockQtyMilli, 10000);

        final PartyService partyService = container.read(partyServiceProvider);
        final PartyRow keralaSupplier = await partyService.create(
          const PartyInput(
            type: 'supplier',
            name: 'Kerala Supplies',
            stateCode: '32',
            gstin: '32BBBBB1111B1Z6',
          ),
        );
        final PartyRow keralaCustomer = await partyService.create(
          const PartyInput(type: 'customer', name: 'Ravi', stateCode: '32'),
        );
        final PartyRow tnCustomer = await partyService.create(
          const PartyInput(
            type: 'customer',
            name: 'Meera Traders',
            stateCode: '33',
            gstin: '33AAAAA0000A1Z5',
          ),
        );

        final PurchaseService purchases = container.read(
          purchaseServiceProvider,
        );
        final SalesService sales = container.read(salesServiceProvider);

        // Purchase 5 units -> stock becomes 15.000.
        final PurchaseInvoiceRow pur1 = await purchases.create(
          PurchaseDraft(
            date: fixedClock,
            supplierId: keralaSupplier.id,
            supplierInvoiceNo: 'SUP-E2E-1',
            lines: <PurchaseLineInput>[
              PurchaseLineInput(itemId: itemA.id, qtyMilli: 5000, rate: 5000),
            ],
          ),
        );
        expect(pur1.entryNo, 'PUR/2026-27/0001');
        expect(pur1.grandTotal, 29500);
        expect(
          (await ItemRepository(db).findById(itemA.id))!.stockQtyMilli,
          15000,
        );

        // Sale 1: 2 units (Kerala) -> stock 13.000.
        final SalesInvoiceRow sale1 = await sales.create(
          SalesDraft(
            date: fixedClock,
            partyId: keralaCustomer.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 2000, rate: 10000),
            ],
            paymentMode: 'cash',
          ),
        );
        expect(sale1.invoiceNo, 'INV/2026-27/0001');
        expect(sale1.cgstTotal, 1800);
        expect(sale1.sgstTotal, 1800);
        expect(sale1.igstTotal, 0);
        expect(sale1.grandTotal, 23600);
        expect(
          (await ItemRepository(db).findById(itemA.id))!.stockQtyMilli,
          13000,
        );

        // Sale 2: 1 unit (Tamil Nadu) -> stock 12.000.
        final SalesInvoiceRow sale2 = await sales.create(
          SalesDraft(
            date: fixedClock,
            partyId: tnCustomer.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
            ],
            paymentMode: 'upi',
          ),
        );
        expect(sale2.invoiceNo, 'INV/2026-27/0002');
        expect(sale2.cgstTotal, 0);
        expect(sale2.sgstTotal, 0);
        expect(sale2.igstTotal, 1800);
        expect(sale2.grandTotal, 11800);
        expect(
          (await ItemRepository(db).findById(itemA.id))!.stockQtyMilli,
          12000,
        );

        // Cancel Sale 2 -> stock returns to 13.000, status cancelled, number preserved.
        await sales.cancel(sale2.id, 'Customer changed mind');
        final SalesInvoiceRow cancelledSale2 = (await SalesRepository(db)
            .findById(sale2.id))!;
        expect(cancelledSale2.status, 'cancelled');
        expect(cancelledSale2.invoiceNo, 'INV/2026-27/0002');
        expect(
          (await ItemRepository(db).findById(itemA.id))!.stockQtyMilli,
          13000,
        );

        // Edit Sale 1 to 3 units -> stock drops to 12.000, total 35400.
        final SalesInvoiceRow editedSale1 = await sales.update(
          sale1.id,
          SalesDraft(
            date: fixedClock,
            partyId: keralaCustomer.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 3000, rate: 10000),
            ],
            paymentMode: 'cash',
          ),
        );
        expect(editedSale1.invoiceNo, 'INV/2026-27/0001');
        expect(editedSale1.grandTotal, 35400);
        expect(
          (await ItemRepository(db).findById(itemA.id))!.stockQtyMilli,
          12000,
        );

        final String integrity =
            (await db.customSelect('PRAGMA integrity_check').getSingle())
                .data
                .values
                .first
                .toString();
        expect(integrity, 'ok');
      } finally {
        container.dispose();
        await db.close();
      }

      // Reopen the exact same SQLite file and verify persistence & non-duplicated seeds.
      db = openFileDb();
      container = makeContainer(db);
      try {
        expect(
          (await ItemRepository(db).findByBarcode('AX00000001'))!.stockQtyMilli,
          12000,
        );
        final PurchaseInvoiceRow? pRow = await PurchaseRepository(db)
            .findById(1);
        expect(pRow, isNotNull);
        expect(pRow!.entryNo, 'PUR/2026-27/0001');
        expect(pRow.grandTotal, 29500);

        final SalesInvoiceRow s1 = (await SalesRepository(db).findById(1))!;
        final SalesInvoiceRow s2 = (await SalesRepository(db).findById(2))!;
        expect(s1.invoiceNo, 'INV/2026-27/0001');
        expect(s1.status, 'active');
        expect(s1.grandTotal, 35400);
        expect(s2.invoiceNo, 'INV/2026-27/0002');
        expect(s2.status, 'cancelled');

        final PartyRow? walkIn = await PartyRepository(db).findWalkIn();
        expect(walkIn, isNotNull);
        final List<PartyRow> walkIns = (await db.select(db.parties).get())
            .where((PartyRow r) => r.isWalkin == 1)
            .toList();
        expect(walkIns, hasLength(1));
        expect(await db.select(db.taxRates).get(), hasLength(3));
        expect(await db.select(db.settings).get(), hasLength(27));
      } finally {
        container.dispose();
        await db.close();
      }
    },
  );
}
