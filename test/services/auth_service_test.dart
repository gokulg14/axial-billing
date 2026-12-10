import 'dart:io';

import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/logging/app_logger.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/repositories/user_repository.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase db;
  late UserRepository repo;
  late AuditService audit;
  late AuthService auth;
  late DateTime now;
  late Directory logDir;

  setUp(() async {
    now = DateTime(2026, 12, 11, 10, 0, 0);
    db = AppDatabase(NativeDatabase.memory());
    repo = UserRepository(db);
    audit = AuditService(db, currentUserId: () => Session.current?.id);
    auth = AuthService(
      db,
      repo,
      const PasswordHasher(iterations: 100),
      audit,
      clock: () => now,
    );
    logDir = await Directory.systemTemp.createTemp('axial_auth_test_');
    AppLogger.init(logDir);
    Session.current = null;
  });

  tearDown(() async {
    Session.current = null;
    AppLogger.reset();
    await db.close();
    if (await logDir.exists()) {
      await logDir.delete(recursive: true);
    }
  });

  test('fresh database has no admin and createFirstAdmin stores lower-case username', () async {
    expect(await auth.hasAnyAdmin(), isFalse);

    final AppUser admin = await auth.createFirstAdmin(
      ' Admin.One ',
      ' Shop Admin ',
      'secret123',
    );
    expect(admin.username, 'admin.one');
    expect(admin.fullName, 'Shop Admin');
    expect(admin.role, Role.admin);
    expect(admin.mustChangePassword, isFalse);
    expect(await auth.hasAnyAdmin(), isTrue);

    await expectLater(
      auth.createFirstAdmin('second', 'Second Admin', 'secret123'),
      throwsA(isA<AppException>()),
    );
  });

  test(
    'login succeeds case-insensitively, updates last_login, and writes audit',
    () async {
      await auth.createFirstAdmin('admin1', 'Admin One', 'pass1234');
      now = DateTime(2026, 12, 11, 11, 15, 30);

      final AppUser user = await auth.login('  ADMIN1 ', 'pass1234');
      expect(user.username, 'admin1');
      expect(user.lastLogin, '2026-12-11T11:15:30');
      expect(Session.current?.id, user.id);

      final UserRow? row = await repo.findByUsername('admin1');
      expect(row?.lastLogin, '2026-12-11T11:15:30');
      expect(row?.passwordHash, isNot('pass1234'));

      final List<AuditLogRow> audits = await db.select(db.auditLog).get();
      expect(
        audits.any(
          (AuditLogRow a) => a.action == 'login' && a.userId == user.id,
        ),
        isTrue,
      );

      await auth.logout();
      expect(Session.current, isNull);
    },
  );

  test('unknown user and wrong password throw identical errInvalidLogin and do not audit', () async {
    await auth.createFirstAdmin('admin1', 'Admin One', 'pass1234');
    final int beforeAuditCount = (await db.select(db.auditLog).get()).length;

    late AppException unknownErr;
    try {
      await auth.login('nobody', 'pass1234');
      fail('Expected AppException');
    } on AppException catch (e) {
      unknownErr = e;
    }

    late AppException wrongPwErr;
    try {
      await auth.login('admin1', 'wrongpass');
      fail('Expected AppException');
    } on AppException catch (e) {
      wrongPwErr = e;
    }

    expect(unknownErr.key, 'errInvalidLogin');
    expect(wrongPwErr.key, 'errInvalidLogin');
    expect(unknownErr.message, wrongPwErr.message);

    final int afterAuditCount = (await db.select(db.auditLog).get()).length;
    expect(afterAuditCount, beforeAuditCount);

    final String logText = File(p.join(logDir.path, 'app.log'))
        .readAsStringSync();
    expect(logText, contains('Failed login'));
    expect(logText, isNot(contains('wrongpass')));
  });

  test('disabled user cannot log in and receives errUserDisabled', () async {
    final AppUser admin = await auth.createFirstAdmin(
      'admin1',
      'Admin',
      'pass1234',
    );
    await repo.updateActive(admin.id, isActive: false);

    await expectLater(
      auth.login('admin1', 'pass1234'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errUserDisabled',
        ),
      ),
    );
  });

  test(
    '5 failed logins trigger 30-second lockout and recover after 30 seconds',
    () async {
      await auth.createFirstAdmin('admin1', 'Admin', 'pass1234');

      for (int i = 0; i < 5; i++) {
        await expectLater(
          auth.login('admin1', 'wrong-$i'),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.key,
              'key',
              'errInvalidLogin',
            ),
          ),
        );
      }

      now = now.add(const Duration(seconds: 29));
      await expectLater(
        auth.login('admin1', 'pass1234'),
        throwsA(
          isA<AppException>().having(
            (AppException e) => e.key,
            'key',
            'errTooManyLogins',
          ),
        ),
      );

      now = now.add(const Duration(seconds: 1));
      final AppUser user = await auth.login('admin1', 'pass1234');
      expect(user.username, 'admin1');
    },
  );

  test('changePassword verifies old password, clears mustChangePassword, and audits without password text', () async {
    await auth.ensureOwner('initPass99');
    final AppUser owner = await auth.login('owner', 'initPass99');
    expect(owner.mustChangePassword, isTrue);

    await expectLater(
      auth.changePassword('wrongOld', 'newPass123'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errInvalidOldPassword',
        ),
      ),
    );

    await auth.changePassword('initPass99', 'newPass123');
    expect(Session.current?.mustChangePassword, isFalse);

    await auth.logout();
    await expectLater(
      auth.login('owner', 'initPass99'),
      throwsA(isA<AppException>()),
    );
    final AppUser relogin = await auth.login('owner', 'newPass123');
    expect(relogin.mustChangePassword, isFalse);

    final List<AuditLogRow> audits = await db.select(db.auditLog).get();
    final String joinedJson = audits
        .map((AuditLogRow a) => '${a.action}:${a.oldJson}:${a.newJson}')
        .join('|');
    expect(joinedJson, contains('password_changed'));
    expect(joinedJson, isNot(contains('initPass99')));
    expect(joinedJson, isNot(contains('newPass123')));
  });

  test('ensureOwner skips empty password with log warning and seeds once when valid', () async {
    await auth.ensureOwner('');
    expect(await repo.findByUsername('owner'), isNull);
    final String logText = File(p.join(logDir.path, 'app.log'))
        .readAsStringSync();
    expect(logText, contains('OWNER_INITIAL_PASSWORD is empty'));

    await auth.ensureOwner('seedPass123');
    final UserRow? seeded = await repo.findByUsername('owner');
    expect(seeded, isNotNull);
    expect(seeded?.role, 'owner');
    expect(seeded?.mustChangePassword, 1);

    await auth.ensureOwner('differentPass456');
    final List<UserRow> owners = await (db.select(
      db.users,
    )..where(($UsersTable u) => u.username.equals('owner'))).get();
    expect(owners, hasLength(1));
  });
}
