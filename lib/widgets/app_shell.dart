import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/l10n/app_localizations.dart';
import '../core/l10n/locale_provider.dart';
import '../core/session/role.dart';

part 'app_shell_bars.dart';

const String _devRoleDefine = String.fromEnvironment(
  'DEV_ROLE',
  defaultValue: 'admin',
);

/// Temporary role provider for M1 (replaced by real Session in M2).
final Provider<Role> devRoleProvider = Provider<Role>(
  (Ref ref) => Role.fromName(_devRoleDefine),
);

class _NavItem {
  const _NavItem({
    required this.route,
    required this.icon,
    required this.label,
    this.hiddenForUser = false,
  });

  final String route;
  final IconData icon;
  final String Function(AppLocalizations l10n) label;
  final bool hiddenForUser;
}

final List<_NavItem> _navItems = <_NavItem>[
  _NavItem(
    route: '/dashboard',
    icon: Icons.dashboard_outlined,
    label: (AppLocalizations l10n) => l10n.dashboard,
  ),
  _NavItem(
    route: '/sales',
    icon: Icons.point_of_sale_outlined,
    label: (AppLocalizations l10n) => l10n.sales,
  ),
  _NavItem(
    route: '/purchases',
    icon: Icons.shopping_cart_outlined,
    label: (AppLocalizations l10n) => l10n.purchases,
    hiddenForUser: true,
  ),
  _NavItem(
    route: '/items',
    icon: Icons.inventory_2_outlined,
    label: (AppLocalizations l10n) => l10n.items,
  ),
  _NavItem(
    route: '/parties',
    icon: Icons.people_outline,
    label: (AppLocalizations l10n) => l10n.parties,
  ),
  _NavItem(
    route: '/reports',
    icon: Icons.bar_chart_outlined,
    label: (AppLocalizations l10n) => l10n.reports,
  ),
  _NavItem(
    route: '/settings',
    icon: Icons.settings_outlined,
    label: (AppLocalizations l10n) => l10n.settings,
    hiddenForUser: true,
  ),
  _NavItem(
    route: '/users',
    icon: Icons.manage_accounts_outlined,
    label: (AppLocalizations l10n) => l10n.users,
    hiddenForUser: true,
  ),
  _NavItem(
    route: '/backup',
    icon: Icons.backup_outlined,
    label: (AppLocalizations l10n) => l10n.backup,
    hiddenForUser: true,
  ),
];

/// Persistent desktop layout with collapsible navigation sidebar and top bar.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _collapsed = false;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final Locale locale = ref.watch(localeProvider);
    final Role role = ref.watch(devRoleProvider);
    final String currentPath = GoRouterState.of(context).uri.path;

    final List<_NavItem> visibleItems = _navItems
        .where((_NavItem item) => role != Role.user || !item.hiddenForUser)
        .toList();

    return Scaffold(
      body: Row(
        children: <Widget>[
          _Sidebar(
            collapsed: _collapsed,
            items: visibleItems,
            currentPath: currentPath,
            l10n: l10n,
            onToggleCollapse: () {
              setState(() => _collapsed = !_collapsed);
            },
            onSelectRoute: (String route) => context.go(route),
          ),
          VerticalDivider(width: 1, thickness: 1, color: colors.outlineVariant),
          Expanded(
            child: Column(
              children: <Widget>[
                _TopBar(
                  appName: l10n.appName,
                  locale: locale,
                  l10n: l10n,
                  onLocaleChanged: (Locale next) {
                    ref.read(localeProvider.notifier).setLocale(next);
                  },
                ),
                Divider(height: 1, thickness: 1, color: colors.outlineVariant),
                Expanded(child: widget.child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
