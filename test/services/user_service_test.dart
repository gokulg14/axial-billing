import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/repositories/user_repository.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/user_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late UserRepository repo;
  late AuditService audit;
  late AuthService auth;
  late UserService users;
  late AppUser admin;
  late AppUser owner;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = UserRepository(db);
    audit = AuditService(db, currentUserId: () => Session.current?.id);
    const PasswordHasher hasher = PasswordHasher(iterations: 100);
    auth = AuthService(db, repo, hasher, audit);
    users = UserService(db, repo, hasher, audit);

    admin = await auth.createFirstAdmin('admin1', 'Shop Admin', 'adminPass1');
    await auth.ensureOwner('ownerPass1');
    final UserRow? ownerRow = await repo.findByUsername('owner');
    if (ownerRow == null) {
      fail('Expected owner user to be seeded');
    }
    owner = userRowToAppUser(ownerRow);
    Session.current = admin;
  });

  tearDown(() async {
    Session.current = null;
    await db.close();
  });

  test('User role cannot call UserService methods', () async {
    final AppUser staff = await users.createUser(
      'staff1',
      'Staff One',
      'staffPass1',
      Role.user,
    );
    Session.current = staff;

    await expectLater(users.listUsers(), throwsA(isA<AppException>()));
    await expectLater(
      users.createUser('staff2', 'Staff Two', 'staffPass2', Role.user),
      throwsA(isA<AppException>()),
    );
    await expectLater(
      users.setActive(admin.id, false),
      throwsA(isA<AppException>()),
    );
    await expectLater(
      users.resetPassword(admin.id, 'newPass123'),
      throwsA(isA<AppException>()),
    );
  });

  test('Admin creates a User, sees admins+users only, and cannot create Admin or Owner', () async {
    final AppUser created = await users.createUser(
      ' Cashier.1 ',
      'Cashier One',
      'cashier123',
      Role.user,
    );
    expect(created.username, 'cashier.1');
    expect(created.role, Role.user);

    await expectLater(
      users.createUser('admin2', 'Admin Two', 'pass1234', Role.admin),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );
    await expectLater(
      users.createUser('owner2', 'Owner Two', 'pass1234', Role.owner),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );

    final List<AppUser> adminVisible = await users.listUsers();
    expect(adminVisible.any((AppUser u) => u.role == Role.owner), isFalse);
    expect(
      adminVisible.map((AppUser u) => u.username),
      containsAll(<String>['admin1', 'cashier.1']),
    );

    Session.current = owner;
    final List<AppUser> ownerVisible = await users.listUsers();
    expect(ownerVisible.any((AppUser u) => u.role == Role.owner), isTrue);
  });

  test('Admin cannot disable self, last active Admin, or Owner; Owner can create second Admin', () async {
    await expectLater(
      users.setActive(admin.id, false),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errCannotDisableSelf',
        ),
      ),
    );

    await expectLater(
      users.setActive(owner.id, false),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );

    Session.current = owner;
    await expectLater(
      users.setActive(admin.id, false),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errLastAdmin',
        ),
      ),
    );

    final AppUser secondAdmin = await users.createUser(
      'admin2',
      'Second Admin',
      'pass1234',
      Role.admin,
    );
    await users.setActive(admin.id, false);
    expect((await repo.findById(admin.id))?.isActive, 0);
    await users.setActive(admin.id, true);
    expect((await repo.findById(admin.id))?.isActive, 1);
    expect(secondAdmin.role, Role.admin);
  });

  test('resetPassword sets must_change_password = 1, invalidates old password, and Admin cannot reset Owner', () async {
    final AppUser staff = await users.createUser(
      'staff1',
      'Staff One',
      'oldPass123',
      Role.user,
    );

    await expectLater(
      users.resetPassword(owner.id, 'hijack123'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errNotAllowed',
        ),
      ),
    );

    await users.resetPassword(staff.id, 'tempPass123');
    final UserRow? row = await repo.findById(staff.id);
    expect(row?.mustChangePassword, 1);

    await expectLater(
      auth.login('staff1', 'oldPass123'),
      throwsA(isA<AppException>()),
    );
    final AppUser loggedIn = await auth.login('staff1', 'tempPass123');
    expect(loggedIn.mustChangePassword, isTrue);

    final List<AuditLogRow> audits = await db.select(db.auditLog).get();
    final String joined = audits
        .map((AuditLogRow a) => '${a.action}:${a.oldJson}:${a.newJson}')
        .join('|');
    expect(joined, contains('password_reset'));
    expect(joined, isNot(contains('tempPass123')));
  });
}
