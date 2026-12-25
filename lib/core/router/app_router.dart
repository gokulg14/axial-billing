import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/change_password_screen.dart';
import '../../features/auth/first_run_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/items/items_screen.dart';
import '../../features/owner/owner_tools_screen.dart';
import '../../features/parties/parties_screen.dart';
import '../../features/purchases/purchase_entry_screen.dart';
import '../../features/sales/sales_entry_screen.dart';
import '../../features/sales/sales_list_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/setup/setup_wizard_screen.dart';
import '../../features/users/users_screen.dart';
import '../../services/company_service.dart';
import '../../widgets/app_shell.dart';
import '../l10n/app_localizations.dart';
import '../session/app_user.dart';
import '../session/permission.dart';
import '../session/session_provider.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Application [GoRouter] with session, forced password, and role route guards.
final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((Ref ref) {
  final _RouterRefreshNotifier refreshNotifier = _RouterRefreshNotifier();
  ref.listen<AppUser?>(sessionProvider, (_, _) => refreshNotifier.refresh());
  ref.listen<AsyncValue<bool>>(
    authBootstrapProvider,
    (_, _) => refreshNotifier.refresh(),
  );
  ref.listen<AsyncValue<bool>>(
    purchaseByUserProvider,
    (_, _) => refreshNotifier.refresh(),
  );
  ref.listen<AsyncValue<bool>>(
    setupCompleteProvider,
    (_, _) => refreshNotifier.refresh(),
  );
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/login',
    refreshListenable: refreshNotifier,
    redirect: (BuildContext context, GoRouterState state) {
      final AsyncValue<bool> bootstrap = ref.read(authBootstrapProvider);
      if (bootstrap.isLoading) {
        return null;
      }

      final bool hasAdmin = bootstrap.value ?? false;
      final String path = state.uri.path;

      if (!hasAdmin) {
        return path == '/first-run' ? null : '/first-run';
      }

      final AppUser? user = ref.read(sessionProvider);
      if (user == null) {
        return path == '/login' ? null : '/login';
      }

      if (user.mustChangePassword) {
        return path == '/change-password' ? null : '/change-password';
      }

      if (path == '/login' ||
          path == '/first-run' ||
          path == '/change-password') {
        final AsyncValue<bool> setupAsync = ref.read(setupCompleteProvider);
        if (setupAsync.isLoading) {
          return null;
        }
        final bool setupDone = setupAsync.value ?? false;
        if (!setupDone && user.role.can(Permission.editSettings)) {
          return '/setup';
        }
        return '/dashboard';
      }

      final AsyncValue<bool> purchaseByUserAsync = ref.read(
        purchaseByUserProvider,
      );
      if (purchaseByUserAsync.isLoading && path.startsWith('/purchases')) {
        return null;
      }
      final bool purchaseByUser = purchaseByUserAsync.value ?? false;
      if (path == '/purchases' &&
          !user.role.can(Permission.viewPurchaseRegister) &&
          user.role.can(
            Permission.createPurchase,
            purchaseByUser: purchaseByUser,
          )) {
        return '/purchases/new';
      }
      if (!_isRouteAllowed(user, path, purchaseByUser)) {
        return '/not-allowed';
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/first-run',
        builder: (BuildContext context, GoRouterState state) =>
            const FirstRunScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (BuildContext context, GoRouterState state) =>
            const LoginScreen(),
      ),
      GoRoute(
        path: '/change-password',
        builder: (BuildContext context, GoRouterState state) =>
            const ChangePasswordScreen(),
      ),
      ShellRoute(
        builder: (BuildContext context, GoRouterState state, Widget child) =>
            AppShell(child: child),
        routes: <RouteBase>[
          GoRoute(
            path: '/dashboard',
            builder: (BuildContext context, GoRouterState state) =>
                _PlaceholderPage(
                  title: (AppLocalizations l10n) => l10n.dashboard,
                ),
          ),
          GoRoute(
            path: '/sales',
            builder: (BuildContext context, GoRouterState state) =>
                const SalesListScreen(),
          ),
          GoRoute(
            path: '/sales/new',
            builder: (BuildContext context, GoRouterState state) =>
                const SalesEntryScreen(),
          ),
          GoRoute(
            path: '/sales/:id/edit',
            builder: (BuildContext context, GoRouterState state) =>
                SalesEntryScreen(
                  editInvoiceId: int.tryParse(state.pathParameters['id'] ?? ''),
                ),
          ),
          GoRoute(
            path: '/purchases',
            builder: (BuildContext context, GoRouterState state) =>
                _PlaceholderPage(
                  title: (AppLocalizations l10n) => l10n.purchases,
                ),
          ),
          GoRoute(
            path: '/purchases/new',
            builder: (BuildContext context, GoRouterState state) =>
                const PurchaseEntryScreen(),
          ),
          GoRoute(
            path: '/purchases/:id/edit',
            builder: (BuildContext context, GoRouterState state) =>
                PurchaseEntryScreen(
                  editPurchaseId: int.tryParse(
                    state.pathParameters['id'] ?? '',
                  ),
                ),
          ),
          GoRoute(
            path: '/items',
            builder: (BuildContext context, GoRouterState state) =>
                const ItemsScreen(),
          ),
          GoRoute(
            path: '/parties',
            builder: (BuildContext context, GoRouterState state) =>
                const PartiesScreen(),
          ),
          GoRoute(
            path: '/reports',
            builder: (BuildContext context, GoRouterState state) =>
                _PlaceholderPage(
                  title: (AppLocalizations l10n) => l10n.reports,
                ),
          ),
          GoRoute(
            path: '/settings',
            builder: (BuildContext context, GoRouterState state) =>
                const SettingsScreen(),
          ),
          GoRoute(
            path: '/users',
            builder: (BuildContext context, GoRouterState state) =>
                const UsersScreen(),
          ),
          GoRoute(
            path: '/backup',
            builder: (BuildContext context, GoRouterState state) =>
                _PlaceholderPage(title: (AppLocalizations l10n) => l10n.backup),
          ),
          GoRoute(
            path: '/owner',
            builder: (BuildContext context, GoRouterState state) =>
                const OwnerToolsScreen(),
          ),
          GoRoute(
            path: '/setup',
            builder: (BuildContext context, GoRouterState state) =>
                const SetupWizardScreen(),
          ),
          GoRoute(
            path: '/not-allowed',
            builder: (BuildContext context, GoRouterState state) =>
                const _NotAllowedPage(),
          ),
        ],
      ),
    ],
  );
});

bool _isRouteAllowed(AppUser user, String path, bool purchaseByUser) {
  if (path.startsWith('/sales/') && path.endsWith('/edit')) {
    return user.role.can(Permission.editCancelSale);
  }
  if (path == '/purchases') {
    return user.role.can(Permission.viewPurchaseRegister);
  }
  if (path == '/purchases/new') {
    return user.role.can(
      Permission.createPurchase,
      purchaseByUser: purchaseByUser,
    );
  }
  if (path.startsWith('/purchases/') && path.endsWith('/edit')) {
    return user.role.can(Permission.editCancelPurchase);
  }
  if (path == '/settings' || path == '/setup') {
    return user.role.can(Permission.editSettings);
  }
  if (path == '/users') {
    return user.role.can(Permission.manageUsers);
  }
  if (path == '/backup') {
    return user.role.can(Permission.backupRestore);
  }
  if (path == '/owner') {
    return user.role.can(Permission.ownerTools);
  }
  return true;
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({required this.title});

  final String Function(AppLocalizations l10n) title;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Text(title(l10n), style: Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}

class _NotAllowedPage extends StatelessWidget {
  const _NotAllowedPage();

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(l10n.notAllowedTitle, style: textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(l10n.notAllowedMessage, style: textTheme.bodyMedium),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go('/dashboard'),
              child: Text(l10n.backToDashboard),
            ),
          ],
        ),
      ),
    );
  }
}
