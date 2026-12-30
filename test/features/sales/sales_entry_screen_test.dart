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
import 'package:axial_billing/data/repositories/sales_repository.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/print/printer_gateway.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:axial_billing/widgets/date_field.dart';
import 'package:axial_billing/widgets/search_field.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_printer_gateway.dart';

void main() {
  late DateTime currentClock;

  Future<
    ({
      ProviderContainer container,
      AppDatabase db,
      ItemRow itemA,
      PartyRow meera,
      FakePrinterGateway gateway,
    })
  >
  pumpSalesNew(
    WidgetTester tester, {
    required AppUser actor,
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    currentClock = DateTime(2026, 12, 17, 11, 0);
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    final FakePrinterGateway gateway = FakePrinterGateway();
    addTearDown(() async {
      Session.current = null;
      await db.close();
    });

    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => currentClock),
        printerGatewayProvider.overrideWithValue(gateway),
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
    Session.current = null;

    container.read(localeProvider.notifier).setLocale(locale);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const AxialApp()),
    );
    await tester.pumpAndSettle();

    container.read(sessionProvider.notifier).setUser(actor);
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go('/sales/new');
    await tester.pumpAndSettle();

    return (
      container: container,
      db: db,
      itemA: itemA,
      meera: meera,
      gateway: gateway,
    );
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
    'barcode scan shows 118.00 and 236.00, switches to IGST for other state, F5 saves, Esc confirms, Save & Print disabled',
    (WidgetTester tester) async {
      final env = await pumpSalesNew(tester, actor: adminUser);
      expect(tester.takeException(), isNull);
      expect(find.text('INV/2026-27/0001'), findsOneWidget);

      // Save & Print button is disabled.
      final Finder printBtnFinder = find.ancestor(
        of: find.text('Save & Print (F8)'),
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expect(
        tester.widget<ButtonStyleButton>(printBtnFinder).onPressed,
        isNull,
      );

      // Scan barcode AX00000001 + Enter -> 1 unit = ₹118.00.
      final Finder itemSearchInput = find.descendant(
        of: find.byType(SearchField<ItemRow>),
        matching: find.byType(TextField),
      );
      await tester.enterText(itemSearchInput, 'AX00000001');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('₹118.00'), findsOneWidget);
      expect(find.text('CGST'), findsOneWidget);
      expect(find.text('SGST'), findsOneWidget);
      expect(find.text('IGST'), findsNothing);

      // Scan same barcode again -> qty 2 = ₹236.00.
      await tester.enterText(itemSearchInput, 'AX00000001');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('₹236.00'), findsOneWidget);

      // Pick other-state customer (Meera Traders, state 33) -> shows IGST instead of CGST/SGST.
      final Finder partySearchInput = find.descendant(
        of: find.byType(SearchField<PartyRow>),
        matching: find.byType(TextField),
      );
      await tester.enterText(partySearchInput, 'Meera');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Meera Traders').last);
      await tester.pumpAndSettle();
      expect(find.text('IGST'), findsOneWidget);
      expect(find.text('CGST'), findsNothing);
      expect(find.text('SGST'), findsNothing);

      // Esc with lines asks for confirmation (cancel dialog keeps draft intact).
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Clear Invoice?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('₹236.00'), findsOneWidget);

      // F5 saves invoice, drops stock to 8, resets draft and previews 0002.
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      await tester.pumpAndSettle();
      expect(find.text('Saved INV/2026-27/0001.'), findsOneWidget);
      expect(find.text('INV/2026-27/0002'), findsOneWidget);
      expect(
        (await env.container
                .read(itemRepositoryProvider)
                .findById(env.itemA.id))!
            .stockQtyMilli,
        8000,
      );
      expect(
        await env.container.read(salesRepositoryProvider).findById(1),
        isNotNull,
      );
    },
  );

  testWidgets(
    'User role has date locked, is blocked from /sales/1/edit, and Malayalam entry has zero overflow',
    (WidgetTester tester) async {
      final env = await pumpSalesNew(
        tester,
        actor: staffUser,
        locale: const Locale('ml'),
      );
      expect(tester.takeException(), isNull);

      final DateField dateField = tester.widget<DateField>(
        find.byType(DateField),
      );
      expect(dateField.enabled, isFalse);

      env.container.read(appRouterProvider).go('/sales/1/edit');
      await tester.pumpAndSettle();
      expect(find.text(AppLocalizationsMl().notAllowedTitle), findsOneWidget);
    },
  );

  testWidgets(
    'draft persists across route changes, F2 refocuses item search, and quick Add Customer selects created party',
    (WidgetTester tester) async {
      final env = await pumpSalesNew(tester, actor: adminUser);

      // Add a line by scanning barcode.
      final Finder itemSearchInput = find.descendant(
        of: find.byType(SearchField<ItemRow>),
        matching: find.byType(TextField),
      );
      await tester.enterText(itemSearchInput, 'AX00000001');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('₹118.00'), findsOneWidget);

      // Navigate to /items and back to /sales/new -> draft lines persist.
      env.container.read(appRouterProvider).go('/items');
      await tester.pumpAndSettle();
      env.container.read(appRouterProvider).go('/sales/new');
      await tester.pumpAndSettle();
      expect(find.text('₹118.00'), findsOneWidget);

      // Move focus to Notes, press F2 -> item search regains focus.
      final Finder notesField = find.widgetWithText(
        TextField,
        'Notes (optional)',
      );
      await tester.tap(notesField);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.f2);
      await tester.pumpAndSettle();
      final TextField itemTf = tester.widget<TextField>(itemSearchInput);
      expect(itemTf.focusNode?.hasFocus, isTrue);

      // Quick Add Customer button creates party and auto-selects it.
      await tester.tap(find.byTooltip('Add customer'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextField),
            )
            .first,
        'Quick Walkin',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Quick Walkin'), findsOneWidget);

      // Entering qty > stock shows stock warning and disables Save (F5).
      final Finder qtyField = find.byType(TextField).at(2);
      await tester.tap(qtyField);
      await tester.enterText(qtyField, '11');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Not enough stock for T-A.'), findsOneWidget);
      final Finder saveBtnFinder = find.ancestor(
        of: find.text('Save (F5)'),
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expect(tester.widget<ButtonStyleButton>(saveBtnFinder).onPressed, isNull);
    },
  );

  testWidgets(
    'stock warning disables Save when quantity exceeds stock and edit-mode allowance lifts it',
    (WidgetTester tester) async {
      final env = await pumpSalesNew(tester, actor: adminUser);

      // Save an initial invoice for 6 units -> remaining stock drops from 10 to 4.
      final Finder itemSearchInput = find.descendant(
        of: find.byType(SearchField<ItemRow>),
        matching: find.byType(TextField),
      );
      await tester.enterText(itemSearchInput, 'AX00000001');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      final Finder qtyFieldNew = find.byType(TextField).at(2);
      await tester.enterText(qtyFieldNew, '6');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      await tester.pumpAndSettle();
      expect(find.text('Saved INV/2026-27/0001.'), findsOneWidget);

      // On a new invoice, typing qty 5 > remaining stock 4 shows warning and disables Save.
      await tester.enterText(itemSearchInput, 'AX00000001');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      final Finder qtyFieldOver = find.byType(TextField).at(2);
      await tester.enterText(qtyFieldOver, '5');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Not enough stock for T-A.'), findsOneWidget);
      Finder saveBtnFinder = find.ancestor(
        of: find.text('Save (F5)'),
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expect(tester.widget<ButtonStyleButton>(saveBtnFinder).onPressed, isNull);

      // Edit mode credits the original 6 units back (available = 4 + 6 = 10):
      // qty 8 shows no warning and keeps Save enabled; qty 11 exceeds 10 and disables Save.
      env.container.read(appRouterProvider).go('/sales/1/edit');
      await tester.pumpAndSettle();
      final Finder qtyFieldEdit = find.byType(TextField).at(2);
      await tester.enterText(qtyFieldEdit, '8');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Not enough stock for T-A.'), findsNothing);
      saveBtnFinder = find.ancestor(
        of: find.text('Save (F5)'),
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expect(
        tester.widget<ButtonStyleButton>(saveBtnFinder).onPressed,
        isNotNull,
      );

      await tester.enterText(qtyFieldEdit, '11');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await expectLater(find.text('Not enough stock for T-A.'), findsOneWidget);
      expect(tester.widget<ButtonStyleButton>(saveBtnFinder).onPressed, isNull);
    },
  );

  testWidgets(
    'Save and Print (F8) saves, prints configured format, and shows Retry dialog on printer failure keeping invoice saved',
    (WidgetTester tester) async {
      final env = await pumpSalesNew(tester, actor: adminUser);
      Session.current = adminUser;
      await env.container
          .read(settingsServiceProvider)
          .set('default_invoice_printer', 'HP LaserJet');
      await env.container
          .read(settingsServiceProvider)
          .set('default_receipt_printer', 'EPSON TM-T82');
      await env.container
          .read(settingsServiceProvider)
          .set('print_after_save_type', 'receipt');
      await tester.pumpAndSettle();

      // Add 1 line.
      final Finder itemSearchInput = find.descendant(
        of: find.byType(SearchField<ItemRow>),
        matching: find.byType(TextField),
      );
      await tester.enterText(itemSearchInput, 'AX00000001');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      // Save & Print (F8) is now enabled and prints Receipt per setting.
      await tester.sendKeyEvent(LogicalKeyboardKey.f8);
      await tester.pumpAndSettle();
      expect(env.gateway.calls, hasLength(1));
      expect(env.gateway.calls.single.printerName, 'EPSON TM-T82');
      expect(
        await env.container.read(salesRepositoryProvider).findById(1),
        isNotNull,
      );

      // Simulate printer error on next Save & Print -> shows Retry dialog while invoice 2 stays saved.
      env.gateway.directResult = false;
      env.gateway.calls.clear();
      await tester.enterText(itemSearchInput, 'AX00000001');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save & Print (F8)'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(
          'Invoice INV/2026-27/0002 was saved. Printing failed:',
        ),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
      expect(
        await env.container.read(salesRepositoryProvider).findById(2),
        isNotNull,
      );

      // Restore printer and click Retry -> succeeds cleanly.
      env.gateway.directResult = true;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Retry'), findsNothing);
      expect(find.text('Saved INV/2026-27/0002.'), findsOneWidget);
    },
  );

  testWidgets(
    'Barcode not found shows Add item with this barcode action for Admin/Owner (filling ItemFormDialog) and hides it for User',
    (WidgetTester tester) async {
      // User does NOT get Add item action.
      await pumpSalesNew(tester, actor: staffUser);
      final Finder itemSearchUser = find.descendant(
        of: find.byType(SearchField<ItemRow>),
        matching: find.byType(TextField),
      );
      await tester.enterText(itemSearchUser, 'NOPE999');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Barcode not found.'), findsOneWidget);
      expect(find.text('Add item with this barcode'), findsNothing);

      // Admin DOES get the action and opening it fills initialBarcode.
      await pumpSalesNew(tester, actor: adminUser);
      final Finder itemSearchAdmin = find.descendant(
        of: find.byType(SearchField<ItemRow>),
        matching: find.byType(TextField),
      );
      await tester.enterText(itemSearchAdmin, 'SCAN8877');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('Barcode not found.'), findsOneWidget);
      expect(find.text('Add item with this barcode'), findsOneWidget);

      await tester.tap(find.text('Add item with this barcode'));
      await tester.pumpAndSettle();
      expect(find.text('Add Item'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.widgetWithText(TextField, 'Barcode (leave blank for AX...)'),
            )
            .controller
            ?.text,
        'SCAN8877',
      );
    },
  );

  testWidgets(
    'Admin Malayalam SalesEntryScreen renders at 1366x768 without overflow',
    (WidgetTester tester) async {
      await pumpSalesNew(tester, actor: adminUser, locale: const Locale('ml'));
      expect(tester.takeException(), isNull);
      expect(find.text('INV/2026-27/0001'), findsOneWidget);
      expect(
        find.text(AppLocalizationsMl().salesSaveAndPrintBtn),
        findsOneWidget,
      );
    },
  );
}
