import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../widgets/app_shell.dart';
import '../l10n/app_localizations.dart';

/// Application [GoRouter] configured with shell and placeholder routes for M1.
final Provider<GoRouter> appRouterProvider = Provider<GoRouter>((Ref ref) {
  return GoRouter(
    initialLocation: '/dashboard',
    routes: <RouteBase>[
      GoRoute(
        path: '/login',
        builder: (BuildContext context, GoRouterState state) =>
            _PlaceholderPage(title: (AppLocalizations l10n) => l10n.login),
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
                _PlaceholderPage(title: (AppLocalizations l10n) => l10n.sales),
          ),
          GoRoute(
            path: '/sales/new',
            builder: (BuildContext context, GoRouterState state) =>
                _PlaceholderPage(
                  title: (AppLocalizations l10n) => l10n.newSale,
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
                _PlaceholderPage(
                  title: (AppLocalizations l10n) => l10n.newPurchase,
                ),
          ),
          GoRoute(
            path: '/items',
            builder: (BuildContext context, GoRouterState state) =>
                _PlaceholderPage(title: (AppLocalizations l10n) => l10n.items),
          ),
          GoRoute(
            path: '/parties',
            builder: (BuildContext context, GoRouterState state) =>
                _PlaceholderPage(
                  title: (AppLocalizations l10n) => l10n.parties,
                ),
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
                _PlaceholderPage(
                  title: (AppLocalizations l10n) => l10n.settings,
                ),
          ),
          GoRoute(
            path: '/users',
            builder: (BuildContext context, GoRouterState state) =>
                _PlaceholderPage(title: (AppLocalizations l10n) => l10n.users),
          ),
          GoRoute(
            path: '/backup',
            builder: (BuildContext context, GoRouterState state) =>
                _PlaceholderPage(title: (AppLocalizations l10n) => l10n.backup),
          ),
          GoRoute(
            path: '/owner',
            builder: (BuildContext context, GoRouterState state) =>
                _PlaceholderPage(
                  title: (AppLocalizations l10n) => l10n.ownerTools,
                ),
          ),
        ],
      ),
    ],
  );
});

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
