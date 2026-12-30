import 'dart:convert';
import 'dart:io';

import 'package:axial_billing/core/errors/app_exception.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/services/audit_service.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/backup_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:axial_billing/services/settings_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin1',
    fullName: 'Shop Admin',
    role: Role.admin,
    mustChangePassword: false,
  );
  const AppUser ownerUser = AppUser(
    id: 2,
    username: 'owner',
    fullName: 'Owner',
    role: Role.owner,
    mustChangePassword: false,
  );
  const AppUser staffUser = AppUser(
    id: 3,
    username: 'cashier',
    fullName: 'Cashier',
    role: Role.user,
    mustChangePassword: false,
  );

  late AppDatabase db;
  late Directory tempDir;
  late Directory dataDir;
  late DateTime currentClock;
  late ProviderContainer container;
  late BackupService service;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('axial_backup_test_');
    dataDir = Directory(p.join(tempDir.path, 'data'));
    await dataDir.create(recursive: true);
    currentClock = DateTime(2026, 11, 23, 14, 5, 9);
    db = AppDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => currentClock),
        axialDataDirProvider.overrideWithValue(() async => dataDir),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
      ],
    );
    service = BackupService(
      db,
      container.read(settingsServiceProvider),
      container.read(auditServiceProvider),
      clock: () => currentClock,
      dataDir: () async => dataDir,
      driveExists: (String root) => root == 'D:\\' || root == 'F:\\',
    );
    Session.current = adminUser;
  });

  tearDown(() async {
    Session.current = null;
    container.dispose();
    await db.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<void> seedCompanyAndSale() async {
    await container
        .read(authServiceProvider)
        .createFirstAdmin('admin1', 'Shop Admin', 'pass1234');
    await container
        .read(companyServiceProvider)
        .save(
          const CompanyRow(
            id: 1,
            name: 'Test Shop',
            address: 'Kochi',
            phone: '',
            email: '',
            gstin: '',
            stateCode: '32',
            stateName: 'Kerala',
            logoPath: null,
            invoiceFooter: '',
            appName: 'AXIAL',
            appLogoPath: null,
          ),
        );
    final ItemRow item = await container
        .read(itemServiceProvider)
        .create(
          const ItemInput(
            name: 'T-A',
            hsn: '1234',
            unit: 'Nos',
            purchasePrice: 5000,
            sellingPrice: 10000,
            mrp: 10000,
            taxRateId: 3,
            openingStockMilli: 10000,
          ),
        );
    await container
        .read(salesServiceProvider)
        .create(
          SalesDraft(
            partyId: 1,
            date: DateTime(2026, 11, 23),
            paymentMode: 'cash',
            lines: <SalesLineInput>[
              SalesLineInput(itemId: item.id, qtyMilli: 2000, rate: 10000),
            ],
          ),
        );
  }

  test('backupTo creates axial_YYYYMMDD_HHMM.db, verifies integrity, handles name collisions, logs history and backup_folder', () async {
    await seedCompanyAndSale();
    expect(await service.lastBackup(), isNull);

    final Directory dest = Directory(p.join(tempDir.path, "shop's backups"));
    final File f1 = await service.backupTo(dest);
    expect(p.basename(f1.path), 'axial_20261123_1405.db');
    expect(await f1.exists(), isTrue);

    final BackupCheck check = await service.validateBackup(f1);
    expect(check.ok, isTrue);
    expect(check.schemaVersion, 1);
    expect(check.invoiceCount, 1);

    // Same-minute repeat adds seconds, third adds _2.
    final File f2 = await service.backupTo(dest);
    expect(p.basename(f2.path), 'axial_20261123_140509.db');
    final File f3 = await service.backupTo(dest);
    expect(p.basename(f3.path), 'axial_20261123_140509_2.db');

    expect(
      await container.read(settingsServiceProvider).getString('backup_folder'),
      dest.path,
    );
    final DateTime? last = await service.lastBackup();
    expect(last, currentClock);

    final List<BackupLogRow> rows = await service.history();
    expect(rows, hasLength(3));
    expect(rows.every((BackupLogRow r) => r.status == 'ok'), isTrue);

    final List<AuditLogRow> audits = await db.select(db.auditLog).get();
    expect(
      audits.where((AuditLogRow a) => a.action == 'backup_created'),
      hasLength(3),
    );
  });

  test('backupTo deletes partial copy and logs failed when verification fails, and throws errBackupFolder on invalid destination', () async {
    final File blockingFile = File(p.join(tempDir.path, 'not_a_dir'));
    await blockingFile.writeAsString('x');

    await expectLater(
      service.backupTo(Directory(p.join(blockingFile.path, 'child'))),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errBackupFolder',
        ),
      ),
    );

    final BackupService failingInspector = BackupService(
      db,
      container.read(settingsServiceProvider),
      container.read(auditServiceProvider),
      clock: () => currentClock,
      dataDir: () async => dataDir,
      inspector: (_, _) => const BackupCheck(
        ok: false,
        reasonKey: 'errRestoreInvalid',
        reason: 'Simulated corruption',
      ),
    );
    final Directory outDir = Directory(p.join(tempDir.path, 'out'));
    await expectLater(
      failingInspector.backupTo(outDir),
      throwsA(
        isA<AppException>()
            .having((AppException e) => e.key, 'key', 'errBackupFailed')
            .having(
              (AppException e) => e.params['reason'],
              'reason',
              'Simulated corruption',
            ),
      ),
    );
    expect(
      await File(p.join(outDir.path, 'axial_20261123_1405.db')).exists(),
      isFalse,
    );
    final List<BackupLogRow> logs = await service.history();
    expect(logs.single.status, 'failed');
    expect(await service.lastBackup(), isNull);
  });

  test('validateBackup rejects text file, missing table, version 0, and newer schema version without modifying files', () async {
    final Directory out = Directory(p.join(tempDir.path, 'validate'));
    final File valid = await service.backupTo(out);
    expect((await service.validateBackup(valid)).ok, isTrue);

    // Text file -> errRestoreInvalid.
    final File textFile = File(p.join(tempDir.path, 'notes.db'));
    await textFile.writeAsString('not sqlite data');
    final BackupCheck textCheck = await service.validateBackup(textFile);
    expect(textCheck.ok, isFalse);
    expect(textCheck.reasonKey, 'errRestoreInvalid');

    // Missing table -> errRestoreInvalid.
    final File missingTable = File(p.join(tempDir.path, 'missing_table.db'));
    valid.copySync(missingTable.path);
    final sqlite.Database dropDb = sqlite.sqlite3.open(missingTable.path);
    dropDb.execute('DROP TABLE audit_log');
    dropDb.close();
    final BackupCheck missingCheck = await service.validateBackup(missingTable);
    expect(missingCheck.ok, isFalse);
    expect(missingCheck.reasonKey, 'errRestoreInvalid');

    // user_version == 0 -> errRestoreInvalid.
    final File v0 = File(p.join(tempDir.path, 'v0.db'));
    valid.copySync(v0.path);
    final sqlite.Database v0Db = sqlite.sqlite3.open(v0.path);
    v0Db.userVersion = 0;
    v0Db.close();
    expect((await service.validateBackup(v0)).reasonKey, 'errRestoreInvalid');

    // Newer user_version -> errRestoreNewer.
    final File newer = File(p.join(tempDir.path, 'newer.db'));
    valid.copySync(newer.path);
    final sqlite.Database newerDb = sqlite.sqlite3.open(newer.path);
    newerDb.userVersion = 99;
    newerDb.close();
    final BackupCheck newerCheck = await service.validateBackup(newer);
    expect(newerCheck.ok, isFalse);
    expect(newerCheck.reasonKey, 'errRestoreNewer');
    expect(newerCheck.schemaVersion, 99);
  });

  test('usbDriveCandidates returns injected drives and requestRestore creates safety copy (max 10), pending_restore.json, and audit', () async {
    expect(await service.usbDriveCandidates(), <String>['D:\\', 'F:\\']);

    final File backup = await service.backupTo(
      Directory(p.join(tempDir.path, 'bk')),
    );

    // Wrong confirmation text is rejected.
    await expectLater(
      service.requestRestore(backup, typedConfirmation: 'restore'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errRestoreConfirm',
        ),
      ),
    );

    // Invalid backup is rejected before creating marker.
    final File bad = File(p.join(tempDir.path, 'bad.db'));
    await bad.writeAsString('bad');
    await expectLater(
      service.requestRestore(bad, typedConfirmation: 'RESTORE'),
      throwsA(
        isA<AppException>().having(
          (AppException e) => e.key,
          'key',
          'errRestoreInvalid',
        ),
      ),
    );

    // Seed 11 older safety copies to test 10-file retention.
    final Directory safetyDir = Directory(p.join(dataDir.path, 'safety'));
    await safetyDir.create(recursive: true);
    for (int i = 1; i <= 11; i++) {
      final File oldSafety = File(
        p.join(
          safetyDir.path,
          'before_restore_20250101_0000${i.toString().padLeft(2, '0')}.db',
        ),
      );
      await oldSafety.writeAsString('old $i');
    }

    await service.requestRestore(backup, typedConfirmation: 'RESTORE');

    final List<FileSystemEntity> remainingSafety = await safetyDir
        .list()
        .toList();
    expect(remainingSafety, hasLength(10));
    expect(
      await File(p.join(safetyDir.path, 'before_restore_20250101_000001.db'))
          .exists(),
      isFalse,
    );
    expect(
      await File(p.join(safetyDir.path, 'before_restore_20261123_140509.db'))
          .exists(),
      isTrue,
    );

    final File marker = File(p.join(dataDir.path, 'pending_restore.json'));
    expect(await marker.exists(), isTrue);
    final Map<String, Object?> json =
        jsonDecode(await marker.readAsString()) as Map<String, Object?>;
    expect(json['backupPath'], backup.path);
    expect(json['requestedByUserId'], adminUser.id);
    expect(json['requestedByName'], adminUser.fullName);

    final List<AuditLogRow> audits = await db.select(db.auditLog).get();
    expect(
      audits.any((AuditLogRow a) => a.action == 'restore_requested'),
      isTrue,
    );
  });

  test('enforces Permission.backupRestore across Admin, Owner, User, and null session', () async {
    final File backup = await service.backupTo(
      Directory(p.join(tempDir.path, 'perm')),
    );

    Session.current = ownerUser;
    await service.validateBackup(backup);
    await service.history();
    await service.lastBackup();
    await service.usbDriveCandidates();

    for (final AppUser? blocked in <AppUser?>[staffUser, null]) {
      Session.current = blocked;
      for (final Future<Object?> Function() call
          in <Future<Object?> Function()>[
            () => service.backupTo(Directory(p.join(tempDir.path, 'x'))),
            () => service.validateBackup(backup),
            () => service.history(),
            () => service.lastBackup(),
            () => service.usbDriveCandidates(),
            () => service.requestRestore(backup, typedConfirmation: 'RESTORE'),
          ]) {
        await expectLater(
          call(),
          throwsA(
            isA<AppException>().having(
              (AppException e) => e.key,
              'key',
              'errNotAllowed',
            ),
          ),
        );
      }
    }
  });
}
