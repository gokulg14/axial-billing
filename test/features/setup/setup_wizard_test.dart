import 'package:axial_billing/app.dart';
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
import 'package:axial_billing/services/settings_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<ProviderContainer> pumpWithAdmin(WidgetTester tester) async {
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

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const AxialApp()),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('no company sends Admin to /setup and User to /dashboard', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpWithAdmin(tester);

    container
        .read(sessionProvider.notifier)
        .setUser(
          const AppUser(
            id: 2,
            username: 'staff1',
            fullName: 'Staff User',
            role: Role.user,
            mustChangePassword: false,
          ),
        );
    await tester.pumpAndSettle();
    expect(find.text('Dashboard'), findsNWidgets(2));
    expect(find.text('Initial Store Setup'), findsNothing);

    // User cannot manually open /setup.
    container.read(appRouterProvider).go('/setup');
    await tester.pumpAndSettle();
    expect(find.text('Not Allowed'), findsOneWidget);

    await container.read(sessionProvider.notifier).logout();
    await tester.pumpAndSettle();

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
    expect(find.text('Initial Store Setup'), findsOneWidget);
    expect(find.text('Step 1 of 3 — Company Details'), findsOneWidget);
  });

  testWidgets('3-step wizard saves on Next and finishes at /dashboard', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpWithAdmin(tester);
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

    // Step 1: Company
    await tester.enterText(
      find.widgetWithText(TextField, 'Company name'),
      'Test Shop',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Address'),
      'MG Road, Kochi',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'GSTIN (optional)'),
      '32AAAAA0000A1Z5',
    );
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Step 2 of 3 — Tax Rates & Rules'), findsOneWidget);
    final CompanyRow? savedCompany = await container
        .read(companyServiceProvider)
        .get();
    expect(savedCompany?.name, 'Test Shop');
    expect(savedCompany?.stateName, 'Kerala');

    // Step 2: Tax rates & rules
    await tester.tap(find.text('Allow negative stock'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Step 3 of 3 — Numbering & Language'), findsOneWidget);
    expect(
      await container
          .read(settingsServiceProvider)
          .getBool('allow_negative_stock'),
      isTrue,
    );

    // Step 3: Numbering & Language -> Finish
    await tester.enterText(
      find.widgetWithText(TextField, 'Sales prefix'),
      'AX',
    );
    await tester.tap(find.text('Malayalam').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();

    expect(
      await container.read(settingsServiceProvider).getString('sales_prefix'),
      'AX',
    );
    expect(container.read(localeProvider), const Locale('ml'));
    expect(
      await container.read(settingsServiceProvider).getString('language'),
      'ml',
    );
    // Lands on /dashboard
    expect(find.text('Initial Store Setup'), findsNothing);
  });

  testWidgets('Admin can leave wizard with Finish Later and resume /setup', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpWithAdmin(tester);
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

    await tester.tap(find.text('Finish Later'));
    await tester.pumpAndSettle();
    expect(find.text('Dashboard'), findsNWidgets(2));

    container.read(appRouterProvider).go('/setup');
    await tester.pumpAndSettle();
    expect(find.text('Initial Store Setup'), findsOneWidget);
  });
}
