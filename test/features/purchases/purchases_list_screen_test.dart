import 'package:axial_billing/app.dart';
import 'package:axial_billing/core/l10n/app_localizations_ml.dart';
import 'package:axial_billing/core/l10n/locale_provider.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/router/app_router.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/core/session/session_provider.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/data/repositories/item_repository.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/purchase_service.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin1',
    fullName: 'Shop Admin',
    role: Role.admin,
    mustChangePassword: false,
  );
  const AppUser ownerUser = AppUser(
    id: 2,
    username: 'owner',
    fullName: 'Owner',
    role: Role.owner,
    mustChangePassword: false,
  );

  Future<
    ({
      ProviderContainer container,
      ItemRow itemA,
      PurchaseInvoiceRow pur1,
      PurchaseInvoiceRow pur2,
    })
  >
  pumpPurchasesList(
    WidgetTester tester, {
    required AppUser actor,
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final DateTime now = DateTime(2026, 12, 17, 11, 0);
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      Session.current = null;
      await db.close();
    });

    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(authServiceProvider)
        .createFirstAdmin('admin1', 'Shop Admin', 'pass1234');
    await container.read(authServiceProvider).ensureOwner('OwnerPass@123');
    Session.current = adminUser;
    await container
        .read(companyServiceProvider)
        .save(
          const CompanyRow(
            id: 1,
            name: 'Test Shop',
            address: 'MG Road, Kochi',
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
            purchasePrice: 8000,
            sellingPrice: 11800,
            mrp: 12000,
            taxRateId: 3, // 18%
            openingStockMilli: 0,
          ),
        );
    final PartyRow keralaSup = await container
        .read(partyServiceProvider)
        .create(
          const PartyInput(
            type: 'supplier',
            name: 'Kerala Sup',
            stateCode: '32',
          ),
        );
    final PartyRow tnSup = await container
        .read(partyServiceProvider)
        .create(
          const PartyInput(
            type: 'supplier',
            name: 'TN Wholesale',
            stateCode: '33',
            gstin: '33AAAAA0000A1Z5',
          ),
        );

    final PurchaseService purchases = container.read(purchaseServiceProvider);
    final PurchaseInvoiceRow pur1 = await purchases.create(
      PurchaseDraft(
        date: now,
        supplierId: keralaSup.id,
        supplierInvoiceNo: 'KER-101',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 5000, rate: 8000),
        ],
        updateItemPrices: false,
      ),
    );
    final PurchaseInvoiceRow pur2 = await purchases.create(
      PurchaseDraft(
        date: now,
        supplierId: tnSup.id,
        supplierInvoiceNo: 'TN-202',
        lines: <PurchaseLineInput>[
          PurchaseLineInput(itemId: itemA.id, qtyMilli: 2000, rate: 8000),
        ],
        updateItemPrices: false,
      ),
    );
    // Sell 6 units -> itemA stock drops from 7 to 1, so pur1 (qty 5) and pur2 (qty 2) cannot be reversed if needed.
    // Sell 4 units here -> stock = 3, so pur2 (qty 2) CAN be cancelled while pur1 (qty 5) hits errCancelStockSold.
    final PartyRow walkIn = await container.read(partyServiceProvider).walkIn();
    await container
        .read(salesServiceProvider)
        .create(
          SalesDraft(
            date: now,
            partyId: walkIn.id,
            lines: <SalesLineInput>[
              SalesLineInput(itemId: itemA.id, qtyMilli: 4000, rate: 11800),
            ],
            paymentMode: 'cash',
          ),
        );

    Session.current = null;
    container.read(localeProvider.notifier).setLocale(locale);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const AxialApp()),
    );
    await tester.pumpAndSettle();

    container.read(sessionProvider.notifier).setUser(actor);
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go('/purchases');
    await tester.pumpAndSettle();

    return (container: container, itemA: itemA, pur1: pur1, pur2: pur2);
  }

  testWidgets(
    'Admin filters list, hits errCancelStockSold toast on pur1, cancels pur2 with greyed row, views detail & edits',
    (WidgetTester tester) async {
      final env = await pumpPurchasesList(tester, actor: adminUser);
      expect(tester.takeException(), isNull);
      expect(find.text('2 purchases'), findsOneWidget);
      expect(find.text('PUR/2026-27/0001'), findsOneWidget);
      expect(find.text('PUR/2026-27/0002'), findsOneWidget);
      expect(find.text('Edit'), findsNWidgets(2));
      expect(find.text('Cancel'), findsNWidgets(2));

      // Cancel pur1 (second row, newest is pur2 first) -> qty 5 > stock 3 -> shows error toast and keeps dialog open.
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'Wrong bill',
      );
      await tester.tap(find.text('Cancel Purchase').last);
      await tester.pumpAndSettle();
      expect(
        find.text('Cannot cancel: stock of T-A has already been sold.'),
        findsWidgets,
      );
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Cancel'),
        ),
      );
      await tester.pumpAndSettle();

      // Cancel pur2 (qty 2 <= stock 3) -> succeeds, reduces stock from 3 to 1, greys row.
      await tester.tap(find.text('Cancel').first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'Returned lot',
      );
      await tester.tap(find.text('Cancel Purchase').last);
      await tester.pumpAndSettle();
      expect(find.text('Purchase cancelled.'), findsOneWidget);
      expect(
        (await env.container
                .read(itemRepositoryProvider)
                .findById(env.itemA.id))!
            .stockQtyMilli,
        1000,
      );
      final Text cancelledEntryText = tester.widget<Text>(
        find.text('PUR/2026-27/0002'),
      );
      final Color outlineColor = Theme.of(
        tester.element(find.text('PUR/2026-27/0002')),
      ).colorScheme.outline;
      expect(cancelledEntryText.style?.color, outlineColor);

      // Search by supplier invoice no finds only TN-202.
      await tester.enterText(
        find.widgetWithText(
          TextField,
          'Search entry no, supplier, or supplier invoice no...',
        ),
        'TN-202',
      );
      await tester.pumpAndSettle();
      expect(find.text('PUR/2026-27/0002'), findsOneWidget);
      expect(find.text('PUR/2026-27/0001'), findsNothing);

      // Clear search, open View on pur1, then tap Edit and save back to /purchases.
      await tester.enterText(
        find.widgetWithText(
          TextField,
          'Search entry no, supplier, or supplier invoice no...',
        ),
        '',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('View').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Purchase Details: PUR/2026-27/0001'), findsOneWidget);
      expect(find.text('Supplier Invoice No: KER-101'), findsOneWidget);
      expect(find.text('CGST'), findsWidgets);
      await tester.tap(
        find.descendant(of: find.byType(Dialog), matching: find.text('Edit')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Edit Purchase PUR/2026-27/0001'), findsOneWidget);

      await tester.tap(find.text('Save (F5)'));
      await tester.pumpAndSettle();
      expect(find.text('Saved PUR/2026-27/0001.'), findsOneWidget);
      expect(find.text('2 purchases'), findsOneWidget);
    },
  );

  testWidgets(
    'Owner sees Edit and Cancel; list and detail dialog have zero overflow in Malayalam at 1366x768',
    (WidgetTester tester) async {
      await pumpPurchasesList(
        tester,
        actor: ownerUser,
        locale: const Locale('ml'),
      );
      final AppLocalizationsMl ml = AppLocalizationsMl();
      expect(tester.takeException(), isNull);
      expect(find.text(ml.edit), findsNWidgets(2));
      expect(find.text(ml.cancel), findsNWidgets(2));

      await tester.tap(find.text(ml.salesViewAction).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('${ml.purchasesDetailTitle}: PUR/2026-27/0002'),
        findsOneWidget,
      );
      expect(find.text('IGST'), findsWidgets);
    },
  );
}
