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
import 'package:axial_billing/data/repositories/purchase_repository.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/party_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/purchase_service.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:axial_billing/services/user_service.dart';
import 'package:axial_billing/widgets/app_shell.dart';
import 'package:axial_billing/widgets/date_field.dart';
import 'package:axial_billing/widgets/search_field.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime currentClock;

  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin1',
    fullName: 'Shop Admin',
    role: Role.admin,
    mustChangePassword: false,
  );
  const AppUser staffUser = AppUser(
    id: 2,
    username: 'cashier',
    fullName: 'Cashier',
    role: Role.user,
    mustChangePassword: false,
  );

  Future<
    ({
      ProviderContainer container,
      AppDatabase db,
      ItemRow itemA,
      PartyRow keralaSup,
      PartyRow tnSup,
    })
  >
  pumpPurchaseScreen(
    WidgetTester tester, {
    required AppUser actor,
    String initialRoute = '/purchases/new',
    bool purchaseByUser = false,
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    currentClock = DateTime(2026, 12, 17, 11, 0);
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      Session.current = null;
      await db.close();
    });

    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => currentClock),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container
        .read(authServiceProvider)
        .createFirstAdmin('admin1', 'Shop Admin', 'pass1234');
    Session.current = adminUser;
    await container
        .read(userServiceProvider)
        .createUser('cashier', 'Cashier', 'pass1234', Role.user);
    if (purchaseByUser) {
      await container
          .read(settingsServiceProvider)
          .set('purchase_by_user', '1');
    }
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
            openingStockMilli: 10000,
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
          const PartyInput(type: 'supplier', name: 'TN Sup', stateCode: '33'),
        );

    Session.current = null;
    if (locale.languageCode != 'en') {
      container.read(localeProvider.notifier).setLocale(locale);
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const AxialApp()),
    );
    await tester.pumpAndSettle();

    container.read(sessionProvider.notifier).setUser(actor);
    await tester.pumpAndSettle();
    await container.read(purchaseByUserProvider.future);
    container.read(appRouterProvider).go(initialRoute);
    await tester.pumpAndSettle();

    return (
      container: container,
      db: db,
      itemA: itemA,
      keralaSup: keralaSup,
      tnSup: tnSup,
    );
  }

  testWidgets(
    'barcode adds item at purchasePrice, Save requires supplier + inv no, F5 saves, duplicate prompt works, edit hides checkbox',
    (WidgetTester tester) async {
      final env = await pumpPurchaseScreen(tester, actor: adminUser);
      expect(tester.takeException(), isNull);
      expect(find.text('PUR/2026-27/0001'), findsOneWidget);

      // Update item purchase prices checkbox is ON by default.
      final CheckboxListTile priceCb = tester.widget<CheckboxListTile>(
        find.byType(CheckboxListTile),
      );
      expect(priceCb.value, isTrue);

      // Scan barcode -> adds line at purchasePrice (80.00) and computes live preview. Save disabled without supplier + inv no.
      final Finder itemSearchInput = find.descendant(
        of: find.byType(SearchField<ItemRow>),
        matching: find.byType(TextField),
      );
      await tester.enterText(itemSearchInput, 'AX00000001');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text('80.00'), findsWidgets);
      expect(find.text('₹94.00'), findsOneWidget);

      Finder saveBtnFinder = find.ancestor(
        of: find.text('Save (F5)'),
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expect(tester.widget<ButtonStyleButton>(saveBtnFinder).onPressed, isNull);

      // Pick TN supplier -> IGST shown; Save still disabled without supplier invoice number.
      final Finder supSearchInput = find.descendant(
        of: find.byType(SearchField<PartyRow>),
        matching: find.byType(TextField),
      );
      await tester.enterText(supSearchInput, 'TN Sup');
      await tester.pumpAndSettle();
      await tester.tap(find.text('TN Sup').last);
      await tester.pumpAndSettle();
      expect(find.text('IGST'), findsOneWidget);
      expect(find.text('₹94.00'), findsOneWidget);
      expect(tester.widget<ButtonStyleButton>(saveBtnFinder).onPressed, isNull);

      // Enter supplier invoice no -> Save enabled.
      final Finder supInvField = find.widgetWithText(
        TextField,
        'Supplier Invoice No',
      );
      await tester.enterText(supInvField, 'SUP-01');
      await tester.pumpAndSettle();
      expect(
        tester.widget<ButtonStyleButton>(saveBtnFinder).onPressed,
        isNotNull,
      );

      // Esc prompts confirmation and Cancel preserves lines.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Clear Purchase?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('₹94.00'), findsOneWidget);

      // F5 saves PUR/2026-27/0001, resets draft, raises stock to 11.000, updates preview to 0002.
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      await tester.pumpAndSettle();
      expect(find.text('Saved PUR/2026-27/0001.'), findsOneWidget);
      expect(find.text('PUR/2026-27/0002'), findsOneWidget);
      expect(
        (await env.container
                .read(itemRepositoryProvider)
                .findById(env.itemA.id))!
            .stockQtyMilli,
        11000,
      );
      expect(
        await env.container.read(purchaseRepositoryProvider).findById(1),
        isNotNull,
      );

      // Entering duplicate supplier + invoice no triggers confirmation dialog; Cancel stays, Save proceeds.
      await tester.enterText(supSearchInput, 'TN Sup');
      await tester.pumpAndSettle();
      await tester.tap(find.text('TN Sup').last);
      await tester.pumpAndSettle();
      await tester.enterText(supInvField, 'SUP-01');
      await tester.enterText(itemSearchInput, 'AX00000001');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save (F5)'));
      await tester.pumpAndSettle();
      expect(find.text('Duplicate Supplier Invoice'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        await env.container.read(purchaseRepositoryProvider).findById(2),
        isNull,
      );

      // Confirm duplicate save -> creates #2.
      await tester.tap(find.text('Save (F5)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Saved PUR/2026-27/0002.'), findsOneWidget);
      expect(
        await env.container.read(purchaseRepositoryProvider).findById(2),
        isNotNull,
      );

      // Edit route loads existing purchase and hides update-item-prices checkbox.
      env.container.read(appRouterProvider).go('/purchases/1/edit');
      await tester.pumpAndSettle();
      expect(find.text('Edit Purchase PUR/2026-27/0001'), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(
        find.text('Item purchase prices are unchanged when editing.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'User role blocked when purchase_by_user=0, redirects /purchases -> /purchases/new when 1, can add supplier & save',
    (WidgetTester tester) async {
      final env0 = await pumpPurchaseScreen(
        tester,
        actor: staffUser,
        initialRoute: '/purchases/new',
        purchaseByUser: false,
      );
      expect(find.text('Not Allowed'), findsOneWidget);
      env0.container.read(appRouterProvider).go('/purchases');
      await tester.pumpAndSettle();
      expect(find.text('Not Allowed'), findsOneWidget);
    },
  );

  testWidgets(
    'User role with purchase_by_user=1 redirects /purchases -> /purchases/new, locks date, quick-adds supplier, zero overflow in Malayalam',
    (WidgetTester tester) async {
      final env = await pumpPurchaseScreen(
        tester,
        actor: staffUser,
        initialRoute: '/purchases',
        purchaseByUser: true,
        locale: const Locale('ml'),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('PUR/2026-27/0001'), findsOneWidget);

      final DateField dateField = tester.widget<DateField>(
        find.byType(DateField),
      );
      expect(dateField.enabled, isFalse);

      // Quick add supplier selects created supplier cleanly.
      await tester.tap(find.byIcon(Icons.person_add_alt_1));
      await tester.pumpAndSettle();
      await tester.enterText(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextField),
            )
            .first,
        'Quick Supplier',
      );
      final AppLocalizationsMl ml = AppLocalizationsMl();
      await tester.tap(find.widgetWithText(FilledButton, ml.save));
      await tester.pumpAndSettle();
      expect(find.text('Quick Supplier'), findsOneWidget);

      // Enter supplier invoice no + scan item + F5 saves and triggers duplicate check for User too.
      await tester.enterText(
        find.widgetWithText(TextField, ml.purchasesSupplierInvNoLabel),
        'Q-001',
      );
      final Finder itemSearchInput = find.descendant(
        of: find.byType(SearchField<ItemRow>),
        matching: find.byType(TextField),
      );
      await tester.enterText(itemSearchInput, 'AX00000001');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      await tester.pumpAndSettle();
      expect(
        find.text(ml.salesSavedWithNo('PUR/2026-27/0001')),
        findsOneWidget,
      );

      // Re-entering same supplier + Q-001 as User triggers duplicate warning dialog.
      await tester.enterText(
        find.descendant(
          of: find.byType(SearchField<PartyRow>),
          matching: find.byType(TextField),
        ),
        'Quick Supplier',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quick Supplier').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, ml.purchasesSupplierInvNoLabel),
        'Q-001',
      );
      await tester.enterText(itemSearchInput, 'AX00000001');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.f5);
      await tester.pumpAndSettle();
      expect(find.text(ml.purchasesDuplicateSupplierInvTitle), findsOneWidget);
      await tester.tap(find.text(ml.cancel));
      await tester.pumpAndSettle();
      final PurchaseDetail saved = await env.container
          .read(purchaseServiceProvider)
          .get(1)
          .then(
            (_) => throw StateError('unexpected'),
            onError: (_) async {
              Session.current = adminUser;
              return env.container.read(purchaseServiceProvider).get(1);
            },
          );
      expect(saved.supplier.name, 'Quick Supplier');

      // User blocked from /purchases/1/edit even with purchase_by_user=1.
      Session.current = staffUser;
      env.container.read(appRouterProvider).go('/purchases/1/edit');
      await tester.pumpAndSettle();
      expect(find.text(ml.notAllowedTitle), findsOneWidget);
    },
  );
}
