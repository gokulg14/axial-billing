import 'package:axial_billing/app.dart';
import 'package:axial_billing/core/l10n/locale_provider.dart';
import 'package:axial_billing/core/router/app_router.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/widgets/app_shell.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<ProviderContainer> pumpShell(
    WidgetTester tester, {
    Role role = Role.admin,
  }) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        devRoleProvider.overrideWithValue(role),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const AxialApp()),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('admin sees all 9 sidebar items and can navigate and collapse', (
    WidgetTester tester,
  ) async {
    await pumpShell(tester, role: Role.admin);

    expect(find.text('Dashboard'), findsNWidgets(2)); // sidebar + page title
    expect(find.text('Sales'), findsOneWidget);
    expect(find.text('Purchases'), findsOneWidget);
    expect(find.text('Items'), findsOneWidget);
    expect(find.text('Parties'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Users'), findsOneWidget);
    expect(find.text('Backup'), findsOneWidget);

    await tester.tap(find.text('Items'));
    await tester.pumpAndSettle();
    expect(find.text('Items'), findsNWidgets(2));

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.menu_open), findsOneWidget);
    expect(find.text('Sales'), findsNothing);
  });

  testWidgets('user role hides Purchases, Settings, Users, and Backup', (
    WidgetTester tester,
  ) async {
    await pumpShell(tester, role: Role.user);

    expect(find.text('Sales'), findsOneWidget);
    expect(find.text('Items'), findsOneWidget);
    expect(find.text('Parties'), findsOneWidget);
    expect(find.text('Reports'), findsOneWidget);
    expect(find.text('Purchases'), findsNothing);
    expect(find.text('Settings'), findsNothing);
    expect(find.text('Users'), findsNothing);
    expect(find.text('Backup'), findsNothing);
  });

  testWidgets('owner role sees all 9 sidebar items', (
    WidgetTester tester,
  ) async {
    await pumpShell(tester, role: Role.owner);

    expect(find.text('Purchases'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Users'), findsOneWidget);
    expect(find.text('Backup'), findsOneWidget);
  });

  testWidgets(
    'language switch updates localeProvider and /login renders outside shell',
    (WidgetTester tester) async {
      final ProviderContainer container = await pumpShell(tester);

      await tester.tap(find.text('Malayalam'));
      await tester.pumpAndSettle();
      expect(container.read(localeProvider), const Locale('ml'));

      container.read(appRouterProvider).go('/login');
      await tester.pumpAndSettle();
      expect(find.text('Login'), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
    },
  );
}
