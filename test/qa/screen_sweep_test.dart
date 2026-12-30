import 'dart:io';

import 'package:axial_billing/app.dart';
import 'package:axial_billing/core/l10n/locale_provider.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/router/app_router.dart';
import 'package:axial_billing/core/router/app_routes.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/core/session/session_provider.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/features/backup/providers/backup_providers.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/demo_data_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/print/printer_gateway.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_printer_gateway.dart';

Future<void> _sweepRole(
  WidgetTester tester,
  AppUser actor, {
  required int actorUserIdOffset,
}) async {
  tester.view.physicalSize = const Size(1366, 768);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final Directory tempDir = Directory.systemTemp.createTempSync(
    'axial_sweep_${actor.role.name}_',
  );
  addTearDown(() {
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  final AppDatabase db = AppDatabase(NativeDatabase.memory());
  final ProviderContainer container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(db),
      axialDataDirProvider.overrideWithValue(() async => tempDir),
      clockProvider.overrideWithValue(() => DateTime(2026, 11, 23, 14, 0)),
      passwordHasherProvider.overrideWithValue(
        const PasswordHasher(iterations: 10, useIsolate: false),
      ),
      printerGatewayProvider.overrideWithValue(
        FakePrinterGateway(printers: <String>['HP LaserJet', 'EPSON TM']),
      ),
      usbDrivesProvider.overrideWith((Ref _) async => <String>[r'E:\']),
    ],
  );
  addTearDown(() async {
    Session.current = null;
    container.dispose();
    await db.close();
  });

  // Real async Drift + file I/O runs cleanly under runAsync before FakeAsync pumping.
  await tester.runAsync(() async {
    await container.read(authServiceProvider).ensureOwner('OwnerPass#1');
    await container
        .read(authServiceProvider)
        .createFirstAdmin('admin1', 'Shop Admin', 'AdminPass#1');
    const AppUser ownerSeedUser = AppUser(
      id: 1,
      username: 'owner',
      fullName: 'Owner',
      role: Role.owner,
      mustChangePassword: false,
    );
    Session.current = ownerSeedUser;
    await container
        .read(companyServiceProvider)
        .save(
          const CompanyRow(
            id: 1,
            name: 'Kerala Demo Shop',
            address: 'Kochi, Kerala',
            phone: '9876543210',
            email: 'demo@example.com',
            gstin: '32AAAAA0000A1Z5',
            stateCode: '32',
            stateName: 'Kerala',
            logoPath: null,
            invoiceFooter: 'Thank you',
            appName: 'AXIAL',
            appLogoPath: null,
          ),
        );
    await container.read(demoDataServiceProvider).loadDemoData();
    Session.current = null;
  });

  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const AxialApp()),
  );
  await tester.pumpAndSettle();

  container.read(sessionProvider.notifier).setUser(actor);
  await tester.pumpAndSettle();

  for (final Locale locale in <Locale>[
    const Locale('en'),
    const Locale('ml'),
  ]) {
    container.read(localeProvider.notifier).setLocale(locale);
    await tester.pumpAndSettle();

    for (final String route in kAllShellSweepRoutes) {
      if (!isAppRouteAllowed(actor, route, false)) continue;
      container.read(appRouterProvider).go(route);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason:
            'Exception or overflow on $route for ${actor.role.name} (${locale.languageCode})',
      );
    }
  }
}

void main() {
  test(
    'screen sweep list covers every ShellRoute defined in app_router.dart',
    () {
      final String routerSrc = File('lib/core/router/app_router.dart')
          .readAsStringSync();
      final Iterable<RegExpMatch> matches = RegExp(r"path:\s*'([^']+)'")
          .allMatches(routerSrc);
      for (final RegExpMatch m in matches) {
        final String routePath = m.group(1)!;
        if (routePath == '/first-run' ||
            routePath == '/login' ||
            routePath == '/change-password') {
          continue;
        }
        final String concrete = routePath.replaceAll(':id', '1');
        if (concrete == '/reports/1') {
          expect(
            kAllShellSweepRoutes,
            containsAll(<String>[
              '/reports/sales-register',
              '/reports/purchase-register',
              '/reports/gst-summary',
              '/reports/hsn-summary',
            ]),
          );
        } else {
          expect(
            kAllShellSweepRoutes,
            contains(concrete),
            reason: 'Missing route $concrete in kAllShellSweepRoutes',
          );
        }
      }
    },
  );

  testWidgets(
    'Screen sweep renders every permitted route for owner in en and ml at 1366x768',
    (WidgetTester tester) => _sweepRole(
      tester,
      const AppUser(
        id: 1,
        username: 'owner',
        fullName: 'Owner',
        role: Role.owner,
        mustChangePassword: false,
      ),
      actorUserIdOffset: 1,
    ),
  );

  testWidgets(
    'Screen sweep renders every permitted route for admin in en and ml at 1366x768',
    (WidgetTester tester) => _sweepRole(
      tester,
      const AppUser(
        id: 2,
        username: 'admin1',
        fullName: 'Shop Admin',
        role: Role.admin,
        mustChangePassword: false,
      ),
      actorUserIdOffset: 2,
    ),
  );

  testWidgets(
    'Screen sweep renders every permitted route for user in en and ml at 1366x768',
    (WidgetTester tester) => _sweepRole(
      tester,
      const AppUser(
        id: 99,
        username: 'staff1',
        fullName: 'Staff User',
        role: Role.user,
        mustChangePassword: false,
      ),
      actorUserIdOffset: 3,
    ),
  );
}
