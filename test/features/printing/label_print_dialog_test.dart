import 'package:axial_billing/app.dart';
import 'package:axial_billing/core/l10n/app_localizations_ml.dart';
import 'package:axial_billing/core/l10n/locale_provider.dart';
import 'package:axial_billing/core/router/app_router.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/core/session/session_provider.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/print/printer_gateway.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:axial_billing/widgets/print_preview_dialog.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_printer_gateway.dart';

void main() {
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

  Future<({ProviderContainer container, FakePrinterGateway gateway})>
  pumpItemsWithSamples(
    WidgetTester tester, {
    required AppUser actor,
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    final FakePrinterGateway gateway = FakePrinterGateway();
    addTearDown(() async {
      Session.current = null;
      await db.close();
    });

    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        printerGatewayProvider.overrideWithValue(gateway),
        pdfPreviewBuilderProvider.overrideWithValue(
          (_) => const Center(child: Text('FAKE_LABEL_PREVIEW')),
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
    await container
        .read(settingsServiceProvider)
        .set('default_label_printer', 'HP LaserJet');
    await container
        .read(settingsServiceProvider)
        .set('label_margin_top_mm', '0');

    await container
        .read(itemServiceProvider)
        .create(
          const ItemInput(
            name: 'T-A Barcoded',
            barcode: 'AX00000001',
            hsn: '1234',
            unit: 'Nos',
            purchasePrice: 5000,
            sellingPrice: 10000,
            mrp: 12000,
            taxRateId: 3,
            openingStockMilli: 4000,
          ),
        );
    await db
        .into(db.items)
        .insert(
          ItemsCompanion.insert(
            name: 'Missing Barcode Item',
            barcode: '',
            hsn: '1234',
            unit: 'Nos',
            purchasePrice: 1000,
            sellingPrice: 2000,
            mrp: 2500,
            taxRateId: 3,
            createdAt: '2026-11-23T10:00:00',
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
    container.read(appRouterProvider).go('/items');
    await tester.pumpAndSettle();
    return (container: container, gateway: gateway);
  }

  testWidgets(
    'Items screen checkboxes enable Print labels for Admin, LabelPrintDialog warns unbarcoded item, Copies=stock and Print work; User has no Print labels button',
    (WidgetTester tester) async {
      // User sees no checkboxes and no Print labels button.
      await pumpItemsWithSamples(tester, actor: staffUser);
      expect(find.text('Print labels'), findsNothing);
      expect(find.byType(Checkbox), findsNothing);

      // Admin sees Print labels disabled until items are selected.
      final env = await pumpItemsWithSamples(tester, actor: adminUser);
      expect(tester.takeException(), isNull);
      final Finder printLabelsFinder = find.ancestor(
        of: find.text('Print labels'),
        matching: find.bySubtype<ButtonStyleButton>(),
      );
      expect(
        tester.widget<ButtonStyleButton>(printLabelsFinder).onPressed,
        isNull,
      );

      // Select-all checkbox checks both visible items and enables Print labels.
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      expect(
        tester.widget<ButtonStyleButton>(printLabelsFinder).onPressed,
        isNotNull,
      );

      await tester.tap(find.text('Print labels'));
      await tester.pumpAndSettle();
      expect(find.text('Print barcode labels'), findsOneWidget);
      expect(
        find.text('Skipped (no barcode): Missing Barcode Item'),
        findsOneWidget,
      );

      // Set all copies = stock -> T-A Barcoded copies becomes 4.
      await tester.tap(find.text('Set all copies = stock'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('MRP'));
      await tester.pumpAndSettle();

      // Preview opens fake preview surface cleanly.
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Preview'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('FAKE_LABEL_PREVIEW'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      // Print sends labels to default_label_printer and reports skipped item.
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Print'),
        ),
      );
      await tester.pumpAndSettle();
      expect(env.gateway.calls, hasLength(1));
      expect(env.gateway.calls.single.printerName, 'HP LaserJet');
    },
  );

  testWidgets('LabelPrintDialog has zero overflow in Malayalam at 1366x768', (
    WidgetTester tester,
  ) async {
    await pumpItemsWithSamples(
      tester,
      actor: adminUser,
      locale: const Locale('ml'),
    );
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppLocalizationsMl().labelsPrintBtn));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
