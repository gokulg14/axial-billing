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
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:axial_billing/widgets/app_shell.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<ProviderContainer> pumpApp(
    WidgetTester tester, {
    bool createAdmin = true,
    bool seedCompany = true,
    AppUser? loggedInUser,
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

    if (createAdmin) {
      await container
          .read(authServiceProvider)
          .createFirstAdmin('admin1', 'Shop Admin', 'pass1234');
    }

    if (seedCompany) {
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
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const AxialApp()),
    );
    await tester.pumpAndSettle();

    if (loggedInUser != null) {
      container.read(sessionProvider.notifier).setUser(loggedInUser);
      await tester.pumpAndSettle();
    }

    return container;
  }

  testWidgets('fresh database routes to FirstRunScreen when no admin exists', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester, createAdmin: false);
    expect(find.text('First-Time Setup'), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
  });

  testWidgets('admin exists routes to LoginScreen outside AppShell', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
  });

  testWidgets('mustChangePassword routes to ChangePasswordScreen', (
    WidgetTester tester,
  ) async {
    await pumpApp(
      tester,
      loggedInUser: const AppUser(
        id: 2,
        username: 'owner',
        fullName: 'Owner',
        role: Role.owner,
        mustChangePassword: true,
      ),
    );
    expect(find.text('Change Password'), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
  });

  testWidgets(
    'admin sees 9 sidebar entries, can navigate, collapse, switch language, and logout',
    (WidgetTester tester) async {
      final ProviderContainer container = await pumpApp(
        tester,
        loggedInUser: const AppUser(
          id: 1,
          username: 'admin1',
          fullName: 'Shop Admin',
          role: Role.admin,
          mustChangePassword: false,
        ),
      );

      expect(find.text('Shop Admin'), findsOneWidget);
      expect(find.text('Dashboard'), findsNWidgets(2));
      expect(find.text('Sales'), findsOneWidget);
      expect(find.text('Purchases'), findsOneWidget);
      expect(find.text('Items'), findsOneWidget);
      expect(find.text('Parties'), findsOneWidget);
      expect(find.text('Reports'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Users'), findsOneWidget);
      expect(find.text('Backup'), findsOneWidget);
      expect(find.text('Audit Log'), findsOneWidget);
      expect(find.text('About'), findsOneWidget);
      expect(find.text('Owner Tools'), findsNothing);

      await tester.tap(find.text('Items'));
      await tester.pumpAndSettle();
      expect(find.text('Items'), findsNWidgets(2));

      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.menu_open), findsOneWidget);
      expect(find.text('Sales'), findsNothing);

      await tester.tap(find.text('Malayalam'));
      await tester.pumpAndSettle();
      expect(container.read(localeProvider), const Locale('ml'));
      expect(
        await container.read(settingsServiceProvider).getString('language'),
        'ml',
      );

      // Admin cannot open /owner.
      final AppLocalizationsMl ml = AppLocalizationsMl();
      container.read(appRouterProvider).go('/owner');
      await tester.pumpAndSettle();
      expect(find.text(ml.notAllowedTitle), findsOneWidget);

      await tester.tap(find.text(ml.logout));
      await tester.pumpAndSettle();
      expect(find.text(ml.loginSubtitle), findsOneWidget);
      expect(container.read(sessionProvider), isNull);
    },
  );

  testWidgets(
    'user role hides restricted sidebar entries and is blocked from /users',
    (WidgetTester tester) async {
      final ProviderContainer container = await pumpApp(
        tester,
        loggedInUser: const AppUser(
          id: 3,
          username: 'staff1',
          fullName: 'Staff User',
          role: Role.user,
          mustChangePassword: false,
        ),
      );

      expect(find.text('Sales'), findsOneWidget);
      expect(find.text('Items'), findsOneWidget);
      expect(find.text('Parties'), findsOneWidget);
      expect(find.text('Reports'), findsOneWidget);
      expect(find.text('Purchases'), findsNothing);
      expect(find.text('Settings'), findsNothing);
      expect(find.text('Users'), findsNothing);
      expect(find.text('Backup'), findsNothing);
      expect(find.text('Audit Log'), findsNothing);
      expect(find.text('Owner Tools'), findsNothing);
      expect(find.text('About'), findsOneWidget);

      container.read(appRouterProvider).go('/users');
      await tester.pumpAndSettle();
      expect(find.text('Not Allowed'), findsOneWidget);
      expect(
        find.text('You do not have permission to view this page.'),
        findsOneWidget,
      );

      // Enabling purchase_by_user shows Purchases in the sidebar and opens /purchases/new.
      Session.current = const AppUser(
        id: 1,
        username: 'admin1',
        fullName: 'Shop Admin',
        role: Role.admin,
        mustChangePassword: false,
      );
      await container
          .read(settingsServiceProvider)
          .set('purchase_by_user', '1');
      await tester.pumpAndSettle();
      expect(find.text('Purchases'), findsOneWidget);
      await tester.tap(find.text('Purchases'));
      await tester.pumpAndSettle();
      expect(find.text('Supplier Invoice No'), findsOneWidget);
    },
  );

  testWidgets('owner role sees all 10 sidebar entries including Owner Tools', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpApp(
      tester,
      loggedInUser: const AppUser(
        id: 2,
        username: 'owner',
        fullName: 'Owner',
        role: Role.owner,
        mustChangePassword: false,
      ),
    );

    expect(find.text('Purchases'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Users'), findsOneWidget);
    expect(find.text('Backup'), findsOneWidget);
    expect(find.text('Owner Tools'), findsOneWidget);

    container.read(appRouterProvider).go('/owner');
    await tester.pumpAndSettle();
    expect(find.text('Owner Tools'), findsNWidgets(2));
  });
}
