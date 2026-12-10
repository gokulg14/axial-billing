import '../errors/app_exception.dart';
import 'app_user.dart';
import 'permission.dart';
import 'role.dart';

/// Holds the active authenticated user for service-layer authorization checks.
final class Session {
  Session._();

  static AppUser? current;

  /// Returns the logged-in user or throws [AppException].
  static AppUser requireUser() {
    final AppUser? user = current;
    if (user == null) {
      throw const AppException(
        'You are not allowed to do this.',
        key: 'errNotAllowed',
      );
    }
    return user;
  }

  /// Ensures the logged-in user holds one of [allowed] roles.
  static void requireRole(Set<Role> allowed) {
    final AppUser user = requireUser();
    if (!allowed.contains(user.role)) {
      throw const AppException(
        'You are not allowed to do this.',
        key: 'errNotAllowed',
      );
    }
  }

  /// Ensures the logged-in user has [p].
  static void requirePermission(Permission p, {bool purchaseByUser = false}) {
    final AppUser user = requireUser();
    if (!user.role.can(p, purchaseByUser: purchaseByUser)) {
      throw const AppException(
        'You are not allowed to do this.',
        key: 'errNotAllowed',
      );
    }
  }
}
