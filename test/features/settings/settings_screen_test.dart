import 'package:axial_billing/app.dart';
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
  testWidgets(
    'SettingsScreen shows 6 tabs, saves prefixes and printers, and blocks User role',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(() async {
        Session.current = null;
        await db.close();
      });

      final ProviderContainer container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          printerGatewayProvider.overrideWithValue(
            FakePrinterGateway(
              printers: const <String>['Canon LBP2900', 'EPSON TM-T82'],
            ),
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
              gstin: '',
              stateCode: '32',
              stateName: 'Kerala',
              logoPath: null,
              invoiceFooter: '',
              appName: 'AXIAL',
              appLogoPath: null,
            ),
          );
      Session.current = null;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const AxialApp(),
        ),
      );
      await tester.pumpAndSettle();

      // User role is blocked from /settings.
      container
          .read(sessionProvider.notifier)
          .setUser(
            const AppUser(
              id: 2,
              username: 'staff',
              fullName: 'Staff User',
              role: Role.user,
              mustChangePassword: false,
            ),
          );
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/settings');
      await tester.pumpAndSettle();
      expect(find.text('Not Allowed'), findsOneWidget);

      await container.read(sessionProvider.notifier).logout();
      await tester.pumpAndSettle();

      // Admin opens /settings.
      container
          .read(sessionProvider.notifier)
          .setUser(
            const AppUser(
              id: 1,
              username: 'admin1',
              fullName: 'Shop Admin',
              role: Role.admin,
              mustChangePassword: false,
            ),
          );
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/settings');
      await tester.pumpAndSettle();

      expect(find.text('Company'), findsOneWidget);
      expect(find.text('Tax Rates'), findsOneWidget);
      expect(find.text('Rules'), findsOneWidget);
      expect(find.text('Numbering'), findsOneWidget);
      expect(find.text('Printers'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);

      // Switch to Numbering tab and update prefix.
      await tester.tap(find.text('Numbering'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Sales prefix'),
        'koc',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        await container.read(settingsServiceProvider).getString('sales_prefix'),
        'KOC',
      );

      // Switch to Printers tab, pick printer from dropdown, and save.
      await tester.tap(find.text('Printers'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Canon LBP2900').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        await container
            .read(settingsServiceProvider)
            .getString('default_invoice_printer'),
        'Canon LBP2900',
      );
    },
  );
}
