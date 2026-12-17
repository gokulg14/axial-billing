import 'package:axial_billing/core/l10n/app_localizations.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/core/session/session_provider.dart';
import 'package:axial_billing/core/theme/app_theme.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/features/auth/change_password_screen.dart';
import 'package:axial_billing/features/auth/first_run_screen.dart';
import 'package:axial_billing/features/auth/login_screen.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<ProviderContainer> pumpAuthScreen(
    WidgetTester tester,
    Widget screen,
  ) async {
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

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: screen,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('FirstRunScreen validates mismatch and creates first Admin', (
    WidgetTester tester,
  ) async {
    final ProviderContainer container = await pumpAuthScreen(
      tester,
      const FirstRunScreen(),
    );

    final Finder fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Shop Owner');
    await tester.enterText(fields.at(1), 'admin1');
    await tester.enterText(fields.at(2), 'secret123');
    await tester.enterText(fields.at(3), 'different');
    await tester.tap(find.text('Create Admin Account'));
    await tester.pumpAndSettle();

    expect(find.text('The passwords do not match.'), findsOneWidget);

    await tester.enterText(fields.at(3), 'secret123');
    await tester.tap(find.text('Create Admin Account'));
    await tester.pumpAndSettle();

    expect(container.read(authBootstrapProvider).value, isTrue);
    expect(await container.read(authServiceProvider).hasAnyAdmin(), isTrue);
  });

  testWidgets(
    'LoginScreen toggles password visibility, shows error, and logs in',
    (WidgetTester tester) async {
      final ProviderContainer container = await pumpAuthScreen(
        tester,
        const LoginScreen(),
      );

      await container
          .read(authServiceProvider)
          .createFirstAdmin('admin1', 'Shop Admin', 'pass1234');

      final Finder fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'admin1');
      await tester.enterText(fields.at(1), 'wrongpass');
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(find.text('Invalid username or password.'), findsOneWidget);
      expect(container.read(sessionProvider), isNull);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

      await tester.enterText(fields.at(1), 'pass1234');
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(container.read(sessionProvider)?.username, 'admin1');
      expect(container.read(sessionProvider)?.role, Role.admin);
      expect(Session.current?.username, 'admin1');
    },
  );

  testWidgets(
    'ChangePasswordScreen updates password and clears mustChangePassword',
    (WidgetTester tester) async {
      final ProviderContainer container = await pumpAuthScreen(
        tester,
        const ChangePasswordScreen(),
      );

      final AuthService auth = container.read(authServiceProvider);
      await auth.ensureOwner('initPass99');
      final loggedIn = await container
          .read(sessionProvider.notifier)
          .login('owner', 'initPass99');
      expect(loggedIn.mustChangePassword, isTrue);

      final Finder fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'wrongOld');
      await tester.enterText(fields.at(1), 'newPass123');
      await tester.enterText(fields.at(2), 'newPass123');
      await tester.tap(find.text('Update Password'));
      await tester.pumpAndSettle();

      expect(find.text('Current password is incorrect.'), findsOneWidget);

      await tester.enterText(fields.at(0), 'initPass99');
      await tester.tap(find.text('Update Password'));
      await tester.pumpAndSettle();

      expect(container.read(sessionProvider)?.mustChangePassword, isFalse);
      expect(Session.current?.mustChangePassword, isFalse);
    },
  );
}
