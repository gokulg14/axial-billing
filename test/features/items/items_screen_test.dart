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
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<ProviderContainer> pumpItemsRoute(
    WidgetTester tester, {
    required AppUser actor,
  }) async {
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
      UncontrolledProviderScope(container: container, child: const AxialApp()),
    );
    await tester.pumpAndSettle();

    container.read(sessionProvider.notifier).setUser(actor);
    await tester.pumpAndSettle();
    container.read(appRouterProvider).go('/items');
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
    'Admin adds item, adjusts stock, views history, and filters low stock',
    (WidgetTester tester) async {
      await pumpItemsRoute(
        tester,
        actor: const AppUser(
          id: 1,
          username: 'admin1',
          fullName: 'Shop Admin',
          role: Role.admin,
          mustChangePassword: false,
        ),
      );

      expect(find.text('Add Item'), findsOneWidget);

      await tester.tap(find.text('Add Item'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Name'),
        'Tea Powder',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'HSN code'),
        '0902',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Selling price'),
        '150',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Opening stock'),
        '10',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Reorder level'),
        '8',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Tea Powder'), findsOneWidget);
      expect(find.text('AX00000001'), findsOneWidget);

      await tester.ensureVisible(find.text('Adjust Stock'));
      await tester.tap(find.text('Adjust Stock'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'New stock'), '5');
      await tester.enterText(find.widgetWithText(TextField, 'Note'), 'Damaged');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Low'), findsOneWidget);

      await tester.ensureVisible(find.text('Stock History'));
      await tester.tap(find.text('Stock History'));
      await tester.pumpAndSettle();
      expect(find.text('Damaged'), findsOneWidget);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Low stock'));
      await tester.pumpAndSettle();
      expect(find.text('Tea Powder'), findsOneWidget);
    },
  );

  testWidgets('User role views items list without edit buttons', (
    WidgetTester tester,
  ) async {
    await pumpItemsRoute(
      tester,
      actor: const AppUser(
        id: 2,
        username: 'staff1',
        fullName: 'Staff User',
        role: Role.user,
        mustChangePassword: false,
      ),
    );

    expect(find.text('Add Item'), findsNothing);
    expect(find.text('Adjust Stock'), findsNothing);
    expect(find.text('Stock History'), findsNothing);
  });
}
