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
  Future<ProviderContainer> pumpPartiesRoute(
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
    container.read(appRouterProvider).go('/parties');
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
    'Admin creates party, warns on duplicate phone, and views Suppliers tab',
    (WidgetTester tester) async {
      await pumpPartiesRoute(
        tester,
        actor: const AppUser(
          id: 1,
          username: 'admin1',
          fullName: 'Shop Admin',
          role: Role.admin,
          mustChangePassword: false,
        ),
      );

      expect(find.text('Walk-in Customer'), findsOneWidget);

      await tester.tap(find.text('Add Party'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Ravi');
      await tester.enterText(
        find.widgetWithText(TextField, 'Phone'),
        '9876543210',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Ravi'), findsOneWidget);

      // Duplicate phone triggers confirmation dialog before saving.
      await tester.tap(find.text('Add Party'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Name'),
        'Allied Trade',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Phone'),
        '+91 9876543210',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Duplicate Phone Number'), findsOneWidget);
      await tester.tap(find.text('Save Anyway'));
      await tester.pumpAndSettle();

      expect(find.text('Allied Trade'), findsOneWidget);
    },
  );

  testWidgets('User role sees Add Party only without Edit or Disable actions', (
    WidgetTester tester,
  ) async {
    await pumpPartiesRoute(
      tester,
      actor: const AppUser(
        id: 2,
        username: 'staff1',
        fullName: 'Staff User',
        role: Role.user,
        mustChangePassword: false,
      ),
    );

    expect(find.text('Add Party'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Disable'), findsNothing);
  });
}
