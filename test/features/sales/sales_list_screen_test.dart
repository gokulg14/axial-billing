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
import 'package:axial_billing/services/print/printer_gateway.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:axial_billing/widgets/print_preview_dialog.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_printer_gateway.dart';

void main() {
  Future<
    ({ProviderContainer container, ItemRow itemA, FakePrinterGateway gateway})
  >
  pumpSalesList(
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
    final FakePrinterGateway gateway = FakePrinterGateway();
    addTearDown(() async {
      Session.current = null;
      await db.close();
    });

    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now),
        printerGatewayProvider.overrideWithValue(gateway),
        pdfPreviewBuilderProvider.overrideWithValue(
          (_) => const Center(child: Text('FAKE_INVOICE_PREVIEW')),
        ),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(authServiceProvider)
        .createFirstAdmin('admin1', 'Shop Admin', 'pass1234');

    Session.current = const AppUser(
      id: 1,
      username: 'admin1',
      fullName: 'Shop Admin',
      role: Role.admin,
      mustChangePassword: false,
    );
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
            purchasePrice: 5000,
            sellingPrice: 10000,
            mrp: 10000,
            taxRateId: 3,
            openingStockMilli: 10000,
          ),
        );
    final PartyRow ravi = await container
        .read(partyServiceProvider)
        .create(
          const PartyInput(type: 'customer', name: 'Ravi', stateCode: '32'),
        );
    final PartyRow meera = await container
        .read(partyServiceProvider)
        .create(
          const PartyInput(
            type: 'customer',
            name: 'Meera Traders',
            stateCode: '33',
            gstin: '33AAAAA0000A1Z5',
          ),
        );

    final SalesService salesService = container.read(salesServiceProvider);
    await salesService.create(
      SalesDraft(
        date: DateTime(2026, 12, 10),
        partyId: ravi.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 2000, rate: 10000),
        ],
      ),
    );
    await salesService.create(
      SalesDraft(
        date: DateTime(2026, 12, 17),
        partyId: meera.id,
        lines: <SalesLineInput>[
          SalesLineInput(itemId: itemA.id, qtyMilli: 1000, rate: 10000),
        ],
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
    container.read(appRouterProvider).go('/sales');
    await tester.pumpAndSettle();

    return (container: container, itemA: itemA, gateway: gateway);
  }

  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin1',
    fullName: 'Shop Admin',
    role: Role.admin,
    mustChangePassword: false,
  );
  const AppUser staffUser = AppUser(
    id: 2,
    username: 'staff1',
    fullName: 'Staff User',
    role: Role.user,
    mustChangePassword: false,
  );

  testWidgets(
    'User role sees View, Print, and Preview, with no Edit or Cancel buttons',
    (WidgetTester tester) async {
      final env = await pumpSalesList(tester, actor: staffUser);
      expect(tester.takeException(), isNull);
      expect(find.text('INV/2026-27/0001'), findsOneWidget);
      expect(find.text('INV/2026-27/0002'), findsOneWidget);
      expect(find.text('View'), findsNWidgets(2));
      expect(find.text('Print'), findsNWidgets(2));
      expect(find.text('Preview'), findsNWidgets(2));
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Cancel'), findsNothing);

      // User can print directly and open PrintPreviewDialog from View.
      await tester.tap(find.text('Print').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Receipt').last);
      await tester.pumpAndSettle();
      expect(env.gateway.calls, hasLength(1));

      await tester.tap(find.text('View').first);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('Preview'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('A4 invoice').last);
      await tester.pumpAndSettle();
      expect(find.text('FAKE_INVOICE_PREVIEW'), findsOneWidget);
    },
  );

  testWidgets(
    'Admin filters list, views detail dialog, edits an invoice, and cancels with mandatory reason',
    (WidgetTester tester) async {
      final env = await pumpSalesList(tester, actor: adminUser);
      expect(tester.takeException(), isNull);

      expect(find.text('2 invoices'), findsOneWidget);
      expect(find.text('Active total: ₹354.00'), findsOneWidget);
      expect(find.text('Edit'), findsNWidgets(2));
      expect(find.text('Cancel'), findsNWidgets(2));

      // Cancel dialog refuses empty reason.
      await tester.tap(find.text('Cancel').first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Cancel Invoice'), findsWidgets);
      await tester.tap(find.text('Cancel Invoice').last);
      await tester.pumpAndSettle();
      expect(
        find.text('A reason (1 to 200 characters) is required.'),
        findsOneWidget,
      );

      // Provide reason and confirm cancel on newest invoice (INV/2026-27/0002, qty 1).
      await tester.enterText(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextField),
        ),
        'Wrong customer',
      );
      await tester.tap(find.text('Cancel Invoice').last);
      await tester.pumpAndSettle();

      // Stock restored from 7 to 8; active total now ₹236.00; cancelled row shows only 1 Edit/Cancel left.
      expect(
        (await env.container
                .read(itemRepositoryProvider)
                .findById(env.itemA.id))!
            .stockQtyMilli,
        8000,
      );
      expect(find.text('Active total: ₹236.00'), findsOneWidget);
      expect(find.text('Cancelled'), findsWidgets);
      expect(find.text('Edit'), findsOneWidget);

      // Cancelled row invoice number is rendered with the disabled/greyed outline color.
      final Text cancelledInvText = tester.widget<Text>(
        find.text('INV/2026-27/0002'),
      );
      final Color outlineColor = Theme.of(
        tester.element(find.text('INV/2026-27/0002')),
      ).colorScheme.outline;
      expect(cancelledInvText.style?.color, outlineColor);

      // Status filter -> Cancelled shows only Meera Traders.
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelled').last);
      await tester.pumpAndSettle();
      expect(find.text('INV/2026-27/0002'), findsOneWidget);
      expect(find.text('INV/2026-27/0001'), findsNothing);

      // Reset status filter to All, then search for "Ravi".
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('All').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Search invoice number or customer...'),
        'Ravi',
      );
      await tester.pumpAndSettle();
      expect(find.text('INV/2026-27/0001'), findsOneWidget);
      expect(find.text('INV/2026-27/0002'), findsNothing);

      // Open detail dialog -> shows tax split and zero overflow, then tap Edit to open /sales/1/edit.
      await tester.tap(find.text('View').first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Invoice Details: INV/2026-27/0001'), findsOneWidget);
      expect(find.text('CGST'), findsWidgets);
      expect(find.text('SGST'), findsWidgets);

      await tester.tap(
        find.descendant(of: find.byType(Dialog), matching: find.text('Edit')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Edit Invoice INV/2026-27/0001'), findsOneWidget);

      // Save from edit screen -> returns to /sales.
      await tester.tap(find.text('Save (F5)'));
      await tester.pumpAndSettle();
      expect(find.text('Saved INV/2026-27/0001.'), findsOneWidget);
      expect(find.text('2 invoices'), findsOneWidget);
    },
  );

  testWidgets(
    'Sales list and detail dialog have zero overflow at 1366x768 in Malayalam',
    (WidgetTester tester) async {
      await pumpSalesList(tester, actor: adminUser, locale: const Locale('ml'));
      expect(tester.takeException(), isNull);

      await tester.tap(find.text(AppLocalizationsMl().salesViewAction).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
