import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/errors/app_exception.dart';
import '../core/l10n/app_localizations.dart';
import '../core/l10n/locale_provider.dart';
import '../core/logging/app_logger.dart';
import '../core/session/app_user.dart';
import '../core/session/permission.dart';
import '../core/session/role.dart';
import '../core/session/session_provider.dart';
import '../services/company_service.dart';
import '../services/settings_service.dart';

part 'app_shell_bars.dart';

/// Streams whether `purchase_by_user` is enabled (`'1'`) from local settings.
final StreamProvider<bool> purchaseByUserProvider = StreamProvider<bool>(
  (Ref ref) => ref
      .watch(settingsServiceProvider)
      .watchAll()
      .map((Map<String, String> values) => values['purchase_by_user'] == '1'),
);

class _NavItem {
  const _NavItem({
    required this.route,
    required this.icon,
    required this.label,
    required this.isVisible,
  });

  final String route;
  final IconData icon;
  final String Function(AppLocalizations l10n) label;
  final bool Function(Role role, bool purchaseByUser) isVisible;
}

final List<_NavItem> _navItems = <_NavItem>[
  _NavItem(
    route: '/dashboard',
    icon: Icons.dashboard_outlined,
    label: (AppLocalizations l10n) => l10n.dashboard,
    isVisible: (_, _) => true,
  ),
  _NavItem(
    route: '/sales',
    icon: Icons.point_of_sale_outlined,
    label: (AppLocalizations l10n) => l10n.sales,
    isVisible: (Role role, _) => role.can(Permission.viewSalesRegister),
  ),
  _NavItem(
    route: '/purchases',
    icon: Icons.shopping_cart_outlined,
    label: (AppLocalizations l10n) => l10n.purchases,
    isVisible: (Role role, bool purchaseByUser) =>
        role.can(Permission.viewPurchaseRegister) ||
        role.can(Permission.createPurchase, purchaseByUser: purchaseByUser),
  ),
  _NavItem(
    route: '/items',
    icon: Icons.inventory_2_outlined,
    label: (AppLocalizations l10n) => l10n.items,
    isVisible: (Role role, _) => role.can(Permission.viewItems),
  ),
  _NavItem(
    route: '/parties',
    icon: Icons.people_outline,
    label: (AppLocalizations l10n) => l10n.parties,
    isVisible: (Role role, _) => role.can(Permission.addParty),
  ),
  _NavItem(
    route: '/reports',
    icon: Icons.bar_chart_outlined,
    label: (AppLocalizations l10n) => l10n.reports,
    isVisible: (Role role, _) => role.can(Permission.viewSalesRegister),
  ),
  _NavItem(
    route: '/settings',
    icon: Icons.settings_outlined,
    label: (AppLocalizations l10n) => l10n.settings,
    isVisible: (Role role, _) => role.can(Permission.editSettings),
  ),
  _NavItem(
    route: '/users',
    icon: Icons.manage_accounts_outlined,
    label: (AppLocalizations l10n) => l10n.users,
    isVisible: (Role role, _) => role.can(Permission.manageUsers),
  ),
  _NavItem(
    route: '/backup',
    icon: Icons.backup_outlined,
    label: (AppLocalizations l10n) => l10n.backup,
    isVisible: (Role role, _) => role.can(Permission.backupRestore),
  ),
  _NavItem(
    route: '/audit',
    icon: Icons.history_outlined,
    label: (AppLocalizations l10n) => l10n.auditLogNav,
    isVisible: (Role role, _) => role.can(Permission.viewAuditLog),
  ),
  _NavItem(
    route: '/owner',
    icon: Icons.admin_panel_settings_outlined,
    label: (AppLocalizations l10n) => l10n.ownerTools,
    isVisible: (Role role, _) => role.can(Permission.ownerTools),
  ),
  _NavItem(
    route: '/about',
    icon: Icons.info_outline,
    label: (AppLocalizations l10n) => l10n.aboutNav,
    isVisible: (_, _) => true,
  ),
];

/// Persistent desktop layout with role-filtered sidebar and user top bar.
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
    final AppUser? user = ref.watch(sessionProvider);
    final AppBranding branding = ref.watch(appBrandingProvider);
    final Role role = user?.role ?? Role.user;
    final bool purchaseByUser =
        ref.watch(purchaseByUserProvider).value ?? false;
    final String currentPath = GoRouterState.of(context).uri.path;

    final List<_NavItem> visibleItems = _navItems
        .where((_NavItem item) => item.isVisible(role, purchaseByUser))
        .toList();

    return Scaffold(
      body: Row(
        children: <Widget>[
          _Sidebar(
            collapsed: _collapsed,
            branding: branding,
            items: visibleItems,
            currentPath: currentPath,
            l10n: l10n,
            onToggleCollapse: () {
              setState(() => _collapsed = !_collapsed);
            },
            onSelectRoute: (String route) {
              if (route == '/purchases' &&
                  !role.can(Permission.viewPurchaseRegister)) {
                context.go('/purchases/new');
              } else {
                context.go(route);
              }
            },
          ),
          VerticalDivider(width: 1, thickness: 1, color: colors.outlineVariant),
          Expanded(
            child: Column(
              children: <Widget>[
                _TopBar(
                  userName: user?.fullName,
                  locale: locale,
                  l10n: l10n,
                  onLocaleChanged: (Locale next) async {
                    try {
                      await ref
                          .read(settingsServiceProvider)
                          .setLanguage(next.languageCode);
                      if (mounted) {
                        ref.read(localeProvider.notifier).setLocale(next);
                      }
                    } on AppException catch (e) {
                      AppLogger.warn('settings', e.message);
                    } catch (e, st) {
                      AppLogger.error(
                        'settings',
                        'Failed to persist language switch',
                        e,
                        st,
                      );
                    }
                  },
                  onLogout: () async {
                    await ref.read(sessionProvider.notifier).logout();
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
