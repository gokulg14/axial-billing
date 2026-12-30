import '../../features/reports/providers/report_providers.dart';
import '../session/app_user.dart';
import '../session/permission.dart';

/// Canonical list of all routes rendered inside [AppShell] (`1` = sample id for edit routes).
const List<String> kAllShellSweepRoutes = <String>[
  '/dashboard',
  '/sales',
  '/sales/new',
  '/sales/1/edit',
  '/purchases',
  '/purchases/new',
  '/purchases/1/edit',
  '/items',
  '/parties',
  '/reports',
  '/reports/sales-register',
  '/reports/purchase-register',
  '/reports/gst-summary',
  '/reports/hsn-summary',
  '/settings',
  '/users',
  '/backup',
  '/audit',
  '/owner',
  '/about',
  '/setup',
  '/not-allowed',
];

/// Returns whether [user] is permitted to open [path] with [purchaseByUser].
bool isAppRouteAllowed(AppUser user, String path, bool purchaseByUser) {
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
  if (path.startsWith('/reports/')) {
    final String reportId = path.substring('/reports/'.length);
    final Permission? needed = permissionForReportId(reportId);
    return needed != null && user.role.can(needed);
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
  if (path == '/audit') {
    return user.role.can(Permission.viewAuditLog);
  }
  if (path == '/owner') {
    return user.role.can(Permission.ownerTools);
  }
  return true;
}
