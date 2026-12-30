import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/permission.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    Session.current = null;
  });

  test('Role.can matches every cell of the M2 permission matrix', () {
    const Map<Permission, ({bool owner, bool admin, bool user})>
    expected = <Permission, ({bool owner, bool admin, bool user})>{
      Permission.viewDashboardProfit: (owner: true, admin: true, user: false),
      Permission.createSale: (owner: true, admin: true, user: true),
      Permission.editCancelSale: (owner: true, admin: true, user: false),
      Permission.createPurchase: (owner: true, admin: true, user: false),
      Permission.editCancelPurchase: (owner: true, admin: true, user: false),
      Permission.editItems: (owner: true, admin: true, user: false),
      Permission.viewItems: (owner: true, admin: true, user: true),
      Permission.editParties: (owner: true, admin: true, user: false),
      Permission.addParty: (owner: true, admin: true, user: true),
      Permission.viewSalesRegister: (owner: true, admin: true, user: true),
      Permission.viewPurchaseRegister: (owner: true, admin: true, user: false),
      Permission.viewGstReports: (owner: true, admin: true, user: false),
      Permission.editSettings: (owner: true, admin: true, user: false),
      Permission.manageUsers: (owner: true, admin: true, user: false),
      Permission.backupRestore: (owner: true, admin: true, user: false),
      Permission.viewAuditLog: (owner: true, admin: true, user: false),
      Permission.ownerTools: (owner: true, admin: false, user: false),
    };

    expect(expected.keys.toSet(), Permission.values.toSet());

    for (final MapEntry<Permission, ({bool owner, bool admin, bool user})> entry
        in expected.entries) {
      final Permission p = entry.key;
      expect(Role.owner.can(p), entry.value.owner, reason: 'owner.$p');
      expect(Role.admin.can(p), entry.value.admin, reason: 'admin.$p');
      expect(Role.user.can(p), entry.value.user, reason: 'user.$p');
    }

    // Both purchase_by_user cases.
    expect(
      Role.user.can(Permission.createPurchase, purchaseByUser: false),
      isFalse,
    );
    expect(
      Role.user.can(Permission.createPurchase, purchaseByUser: true),
      isTrue,
    );
    expect(
      Role.admin.can(Permission.createPurchase, purchaseByUser: false),
      isTrue,
    );
    expect(
      Role.owner.can(Permission.createPurchase, purchaseByUser: false),
      isTrue,
    );
  });

  test('Session guards enforce login, role, and permission', () {
    expect(Session.requireUser, throwsA(isA<AppException>()));
    expect(
      () => Session.requireRole(<Role>{Role.admin}),
      throwsA(isA<AppException>()),
    );
    expect(
      () => Session.requirePermission(Permission.createSale),
      throwsA(isA<AppException>()),
    );

    Session.current = const AppUser(
      id: 3,
      username: 'cashier',
      fullName: 'Cashier',
      role: Role.user,
      mustChangePassword: false,
    );

    expect(Session.requireUser().id, 3);
    Session.requireRole(<Role>{Role.user});
    Session.requirePermission(Permission.createSale);

    expect(
      () => Session.requireRole(<Role>{Role.admin}),
      throwsA(isA<AppException>()),
    );
    expect(
      () => Session.requirePermission(Permission.manageUsers),
      throwsA(isA<AppException>()),
    );
    expect(
      () => Session.requirePermission(Permission.createPurchase),
      throwsA(isA<AppException>()),
    );
    Session.requirePermission(Permission.createPurchase, purchaseByUser: true);
  });
}
