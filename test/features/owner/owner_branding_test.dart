import 'dart:io';

import 'package:axial_billing/app.dart';
import 'package:axial_billing/core/router/app_router.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/core/session/session_provider.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/features/settings/widgets/logo_picker_field.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

// 1x1 transparent PNG so Image.file decodes cleanly in widget tests.
const List<int> _tinyPng = <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
];

void main() {
  testWidgets(
    'Owner updates app name and logo and sidebar + LoginScreen reflect branding',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1366, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final Directory tempDir = Directory.systemTemp.createTempSync(
        'axial_branding_test_',
      );
      final File sourceLogo = File(p.join(tempDir.path, 'brand.png'))
        ..writeAsBytesSync(_tinyPng);
      final Directory assetsDir = Directory(p.join(tempDir.path, 'assets'));

      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      addTearDown(() async {
        Session.current = null;
        PaintingBinding.instance.imageCache.clear();
        PaintingBinding.instance.imageCache.clearLiveImages();
        await db.close();
        if (tempDir.existsSync()) {
          try {
            tempDir.deleteSync(recursive: true);
          } on FileSystemException {
            // Windows image codec may release file handle shortly after teardown.
          }
        }
      });

      final ProviderContainer container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          passwordHasherProvider.overrideWithValue(
            const PasswordHasher(iterations: 10, useIsolate: false),
          ),
          assetsDirectoryProvider.overrideWith((Ref ref) async => assetsDir),
          logoFilePickerProvider.overrideWithValue(() async => sourceLogo),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(authServiceProvider)
          .createFirstAdmin('admin1', 'Shop Admin', 'pass1234');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const AxialApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Admin cannot open /owner.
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
      container.read(appRouterProvider).go('/owner');
      await tester.pumpAndSettle();
      expect(find.text('Not Allowed'), findsOneWidget);

      // Owner logs in and opens /owner.
      await container.read(sessionProvider.notifier).logout();
      await tester.pumpAndSettle();
      container
          .read(sessionProvider.notifier)
          .setUser(
            const AppUser(
              id: 2,
              username: 'owner',
              fullName: 'Owner',
              role: Role.owner,
              mustChangePassword: false,
            ),
          );
      await tester.pumpAndSettle();
      container.read(appRouterProvider).go('/owner');
      await tester.pumpAndSettle();

      expect(find.text('Branding (Owner Only)'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Application name'),
        'Kochi SuperMart',
      );
      await tester.runAsync(() async {
        await tester.tap(find.text('Choose Logo'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(find.text('Save'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();

      expect(find.text('Saved.'), findsOneWidget);
      expect(find.text('Kochi SuperMart'), findsNWidgets(2));
      expect(File(p.join(assetsDir.path, 'app_logo.png')).existsSync(), isTrue);

      // Logout: LoginScreen also shows updated app name and logo.
      await tester.runAsync(() async {
        await tester.tap(find.text('Logout'));
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pumpAndSettle();
      expect(find.text('Sign in to continue'), findsOneWidget);
      expect(find.text('Kochi SuperMart'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
    },
  );
}
