import 'package:axial_billing/app.dart';
import 'package:axial_billing/core/l10n/app_localizations.dart';
import 'package:axial_billing/core/l10n/app_localizations_en.dart';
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
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/print/printer_gateway.dart';
import 'package:axial_billing/services/settings_service.dart';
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

  Future<({ProviderContainer container, FakePrinterGateway gateway})>
  pumpSettingsPrinters(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    String? preSavedMissingPrinter,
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
            gstin: '',
            stateCode: '32',
            stateName: 'Kerala',
            logoPath: null,
            invoiceFooter: '',
            appName: 'AXIAL',
            appLogoPath: null,
          ),
        );
    if (preSavedMissingPrinter != null) {
      await container
          .read(settingsServiceProvider)
          .set('default_invoice_printer', preSavedMissingPrinter);
    }
    Session.current = null;

    container.read(localeProvider.notifier).setLocale(locale);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const AxialApp()),
    );
    await tester.pumpAndSettle();

    container.read(sessionProvider.notifier).setUser(adminUser);
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go('/settings');
    await tester.pumpAndSettle();

    final AppLocalizations l10n = locale.languageCode == 'ml'
        ? AppLocalizationsMl()
        : AppLocalizationsEn();
    await tester.tap(find.text(l10n.settingsTabPrinters));
    await tester.pumpAndSettle();
    return (container: container, gateway: gateway);
  }

  testWidgets(
    'PrintersTab lists fake printers, preserves missing saved printer, test prints, resets label defaults, and LanguageTab saves invoice_language',
    (WidgetTester tester) async {
      final env = await pumpSettingsPrinters(
        tester,
        preSavedMissingPrinter: 'Old Canon',
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Old Canon (not found)'), findsOneWidget);

      // Test print receipt using fake gateway.
      await tester.tap(find.text('Test print').at(1));
      await tester.pumpAndSettle();
      expect(env.gateway.calls, hasLength(1));

      // Change receipt width to 58 mm and Save & Print to Receipt.
      await tester.tap(find.text('58 mm'));
      await tester.tap(find.text('Receipt'));
      await tester.enterText(
        find.widgetWithText(TextField, 'Label height (mm)'),
        '36',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        await env.container
            .read(settingsServiceProvider)
            .getString('receipt_width_mm'),
        '58',
      );
      expect(
        await env.container
            .read(settingsServiceProvider)
            .getString('print_after_save_type'),
        'receipt',
      );
      expect(
        await env.container
            .read(settingsServiceProvider)
            .getString('label_height_mm'),
        '36',
      );

      // Reset to defaults puts 37 back.
      await tester.tap(find.text('Reset to defaults'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(
              find.widgetWithText(TextField, 'Label height (mm)'),
            )
            .controller
            ?.text,
        '37',
      );

      // Refresh discovers a new installed printer.
      env.gateway.printers = <String>[
        'HP LaserJet',
        'EPSON TM-T82',
        'Zebra ZD220',
      ];
      await tester.tap(find.text('Refresh printers'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zebra ZD220').last);
      await tester.pumpAndSettle();

      // Switch to Language tab and change Invoice & receipt language to ml.
      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Malayalam').last);
      await tester.pumpAndSettle();
      expect(
        await env.container
            .read(settingsServiceProvider)
            .getString('invoice_language'),
        'ml',
      );
    },
  );

  testWidgets('PrintersTab has zero overflow at 1366x768 in Malayalam', (
    WidgetTester tester,
  ) async {
    await pumpSettingsPrinters(tester, locale: const Locale('ml'));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'PrintersTab labels offline printers with (offline) and saves them',
    (WidgetTester tester) async {
      final env = await pumpSettingsPrinters(tester);
      env.gateway.printers = <String>['HP LaserJet', 'Canon Offline'];
      env.gateway.offlinePrinters = <String>{'Canon Offline'};

      await tester.tap(find.text('Refresh printers'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      expect(find.text('Canon Offline (offline)'), findsWidgets);
      await tester.tap(find.text('Canon Offline (offline)').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        await env.container
            .read(settingsServiceProvider)
            .getString('default_invoice_printer'),
        'Canon Offline',
      );
    },
  );
}
