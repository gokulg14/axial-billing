import 'package:axial_billing/app.dart';
import 'package:axial_billing/core/router/app_router.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/core/session/session_provider.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/data/repositories/user_repository.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<ProviderContainer> pumpUsersScreen(
    WidgetTester tester, {
    bool asOwner = false,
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
        ownerInitialPasswordProvider.overrideWithValue('ownerPass1'),
      ],
    );
    addTearDown(container.dispose);

    final AuthService auth = container.read(authServiceProvider);
    final AppUser admin = await auth.createFirstAdmin(
      'admin1',
      'Shop Admin',
      'adminPass1',
    );
    await auth.ensureOwner('ownerPass1');

    AppUser actor = admin;
    if (asOwner) {
      final UserRow? ownerRow = await container
          .read(userRepositoryProvider)
          .findByUsername('owner');
      if (ownerRow == null) {
        fail('Expected owner row');
      }
      actor = userRowToAppUser(ownerRow).copyWith(mustChangePassword: false);
    }

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const AxialApp()),
    );
    await tester.pumpAndSettle();

    container.read(sessionProvider.notifier).setUser(actor);
    await tester.pumpAndSettle();

    container.read(appRouterProvider).go('/users');
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
    'Admin views users, adds a User, resets password, and disables/enables',
    (WidgetTester tester) async {
      final ProviderContainer container = await pumpUsersScreen(tester);

      expect(find.text('Shop Admin'), findsNWidgets(2));
      expect(find.text('owner'), findsNothing);

      await tester.tap(find.text('Add User'));
      await tester.pumpAndSettle();

      // Admin only sees User in the role dropdown.
      final Finder fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Cashier One');
      await tester.enterText(fields.at(1), 'cashier1');
      await tester.enterText(fields.at(2), 'cashierPass1');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('User created.'), findsOneWidget);
      expect(find.text('Cashier One'), findsOneWidget);
      expect(find.text('cashier1'), findsOneWidget);

      // Reset password on the newly added user (first row by name order: Cashier One).
      await tester.tap(find.text('Reset Password').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'resetPass99');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(
        find.text('Password reset. User must change it at next login.'),
        findsOneWidget,
      );
      final UserRow? resetRow = await container
          .read(userRepositoryProvider)
          .findByUsername('cashier1');
      expect(resetRow?.mustChangePassword, 1);

      // Disable Cashier One, then re-enable.
      await tester.tap(find.text('Disable').first);
      await tester.pumpAndSettle();
      expect(find.text('User disabled.'), findsOneWidget);
      expect(find.text('Inactive'), findsOneWidget);

      await tester.tap(find.text('Enable').first);
      await tester.pumpAndSettle();
      expect(find.text('User enabled.'), findsOneWidget);
    },
  );

  testWidgets('Admin trying to disable self sees localized error message', (
    WidgetTester tester,
  ) async {
    await pumpUsersScreen(tester);

    await tester.tap(find.text('Disable').first);
    await tester.pumpAndSettle();

    expect(find.text('You cannot disable your own account.'), findsOneWidget);
  });
}
