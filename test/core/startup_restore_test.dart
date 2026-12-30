import 'dart:async';
import 'dart:io';

import 'package:axial_billing/app.dart';
import 'package:axial_billing/core/providers/clock_provider.dart';
import 'package:axial_billing/core/session/app_user.dart';
import 'package:axial_billing/core/session/role.dart';
import 'package:axial_billing/core/session/session.dart';
import 'package:axial_billing/core/single_instance.dart';
import 'package:axial_billing/core/startup_restore.dart';
import 'package:axial_billing/data/database.dart';
import 'package:axial_billing/data/providers.dart';
import 'package:axial_billing/services/auth_service.dart';
import 'package:axial_billing/services/backup_service.dart';
import 'package:axial_billing/services/company_service.dart';
import 'package:axial_billing/services/item_service.dart';
import 'package:axial_billing/services/password_hasher.dart';
import 'package:axial_billing/services/sales_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  const AppUser adminUser = AppUser(
    id: 1,
    username: 'admin1',
    fullName: 'Shop Admin',
    role: Role.admin,
    mustChangePassword: false,
  );

  test('requestRestore + applyPendingRestore replaces real file DB cleanly, removes marker, and consumeRestoreResult audits database_restored', () async {
    final Directory tempDir = await Directory.systemTemp.createTemp(
      'axial_startup_restore_',
    );
    final Directory dataDir = Directory(p.join(tempDir.path, 'data'));
    final Directory backupDir = Directory(p.join(tempDir.path, 'backups'));
    await dataDir.create(recursive: true);
    addTearDown(() async {
      Session.current = null;
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final File liveDbFile = File(p.join(dataDir.path, 'axial.db'));
    AppDatabase db = AppDatabase(NativeDatabase(liveDbFile));
    ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        axialDataDirProvider.overrideWithValue(() async => dataDir),
        clockProvider.overrideWithValue(() => DateTime(2026, 11, 23, 10, 0)),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
      ],
    );

    await container
        .read(authServiceProvider)
        .createFirstAdmin('admin1', 'Shop Admin', 'pass1234');
    Session.current = adminUser;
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
            name: 'Rice',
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
              SalesLineInput(itemId: item.id, qtyMilli: 1000, rate: 10000),
            ],
          ),
        );

    // Take backup when 1 invoice exists.
    final File backupFile = await container
        .read(backupServiceProvider)
        .backupTo(backupDir);

    // Add a second invoice AFTER backup, then stage restore.
    await container
        .read(salesServiceProvider)
        .create(
          SalesDraft(
            partyId: 1,
            date: DateTime(2026, 11, 23),
            paymentMode: 'cash',
            lines: <SalesLineInput>[
              SalesLineInput(itemId: item.id, qtyMilli: 1000, rate: 10000),
            ],
          ),
        );
    expect(await db.select(db.salesInvoices).get(), hasLength(2));

    await container
        .read(backupServiceProvider)
        .requestRestore(backupFile, typedConfirmation: 'RESTORE');
    // Even after staging, current DB still has 2 invoices until restart.
    expect(await db.select(db.salesInvoices).get(), hasLength(2));

    container.dispose();
    await db.close();

    final RestoreOutcome outcome = await applyPendingRestore(dataDir);
    expect(outcome.attempted, isTrue);
    expect(outcome.ok, isTrue);
    expect(
      await File(p.join(dataDir.path, 'pending_restore.json')).exists(),
      isFalse,
    );
    expect(
      await File(p.join(dataDir.path, 'restore_result.json')).exists(),
      isTrue,
    );

    db = AppDatabase(NativeDatabase(liveDbFile));
    final RestoreOutcome? consumed = await consumeRestoreResult(db, dataDir);
    expect(consumed?.ok, isTrue);
    expect(
      await File(p.join(dataDir.path, 'restore_result.json')).exists(),
      isFalse,
    );
    // Restored DB has only the 1 invoice from backup + database_restored audit.
    expect(await db.select(db.salesInvoices).get(), hasLength(1));
    final List<AuditLogRow> audits = await db.select(db.auditLog).get();
    expect(
      audits.any((AuditLogRow a) => a.action == 'database_restored'),
      isTrue,
    );
    await db.close();
  });

  test('applyPendingRestore rolls back to safety copy when backup copy fails and preserves original data', () async {
    final Directory tempDir = await Directory.systemTemp.createTemp(
      'axial_restore_rollback_',
    );
    final Directory dataDir = Directory(p.join(tempDir.path, 'data'));
    final Directory backupDir = Directory(p.join(tempDir.path, 'backups'));
    await dataDir.create(recursive: true);
    addTearDown(() async {
      Session.current = null;
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final File liveDbFile = File(p.join(dataDir.path, 'axial.db'));
    AppDatabase db = AppDatabase(NativeDatabase(liveDbFile));
    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        axialDataDirProvider.overrideWithValue(() async => dataDir),
        clockProvider.overrideWithValue(() => DateTime(2026, 11, 23, 10, 0)),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
      ],
    );
    await container
        .read(authServiceProvider)
        .createFirstAdmin('admin1', 'Shop Admin', 'pass1234');
    Session.current = adminUser;
    await container
        .read(companyServiceProvider)
        .save(
          const CompanyRow(
            id: 1,
            name: 'Shop Original',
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
    final File backupFile = await container
        .read(backupServiceProvider)
        .backupTo(backupDir);
    await container
        .read(itemServiceProvider)
        .create(
          const ItemInput(
            name: 'Post Backup Item',
            hsn: '1234',
            unit: 'Nos',
            purchasePrice: 100,
            sellingPrice: 200,
            mrp: 200,
            taxRateId: 3,
          ),
        );
    await container
        .read(backupServiceProvider)
        .requestRestore(backupFile, typedConfirmation: 'RESTORE');
    container.dispose();
    await db.close();

    final RestoreOutcome outcome = await applyPendingRestore(
      dataDir,
      copyFile: (_, _) async => throw const FileSystemException('Disk error'),
    );
    expect(outcome.attempted, isTrue);
    expect(outcome.ok, isFalse);
    expect(await liveDbFile.exists(), isTrue);

    db = AppDatabase(NativeDatabase(liveDbFile));
    final RestoreOutcome? consumed = await consumeRestoreResult(db, dataDir);
    expect(consumed?.ok, isFalse);
    expect(
      (await db.select(db.items).get()).any(
        (ItemRow r) => r.name == 'Post Backup Item',
      ),
      isTrue,
    );
    final List<AuditLogRow> audits = await db.select(db.auditLog).get();
    expect(audits.any((AuditLogRow a) => a.action == 'restore_failed'), isTrue);
    await db.close();
  });

  test('applyPendingRestore does nothing without marker, acquireSingleInstanceLock retries on restart, and restartApp launches --restarted', () async {
    final Directory tempDir = await Directory.systemTemp.createTemp(
      'axial_lock_retry_',
    );
    addTearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    final RestoreOutcome noop = await applyPendingRestore(tempDir);
    expect(noop.attempted, isFalse);

    // Hold lock briefly and verify retry succeeds once released.
    final RandomAccessFile? initial = await acquireSingleInstanceLock(tempDir);
    expect(initial, isNotNull);
    final SingleInstanceLockHolder holder = SingleInstanceLockHolder(initial);
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 60), holder.release),
    );

    final RandomAccessFile? retried = await acquireSingleInstanceLock(
      tempDir,
      maxAttempts: 5,
      retryDelay: const Duration(milliseconds: 30),
    );
    expect(retried, isNotNull);
    await retried!.close();

    String? launchedExe;
    List<String>? launchedArgs;
    int? exitCode;
    await restartApp(
      launcher: (String exe, List<String> args) async {
        launchedExe = exe;
        launchedArgs = args;
      },
      exitProcess: (int code) {
        exitCode = code;
      },
    );
    expect(launchedExe, Platform.resolvedExecutable);
    expect(launchedArgs, <String>['--restarted']);
    expect(exitCode, 0);
  });

  testWidgets('AxialApp shows initial restore outcome toast once', (
    WidgetTester tester,
  ) async {
    final AppDatabase db = AppDatabase(NativeDatabase.memory());
    addTearDown(() async {
      Session.current = null;
      await db.close();
    });

    final ProviderContainer container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        initialRestoreOutcomeProvider.overrideWithValue(
          const RestoreOutcome(attempted: true, ok: true, message: 'Restored'),
        ),
        passwordHasherProvider.overrideWithValue(
          const PasswordHasher(iterations: 10, useIsolate: false),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const AxialApp()),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Database restored from backup.'), findsOneWidget);
    // Let SnackBar dismiss timer complete cleanly before teardown.
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
