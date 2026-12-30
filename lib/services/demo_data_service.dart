import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core/errors/app_exception.dart';
import '../core/logging/app_logger.dart';
import '../core/providers/clock_provider.dart';
import '../core/session/app_user.dart';
import '../core/session/permission.dart';
import '../core/session/session.dart';
import '../data/database.dart';
import '../data/providers.dart';
import 'audit_service.dart';
import 'backup_inspector.dart';
import 'backup_service.dart';
import 'company_service.dart';
import 'demo_data_runner.dart';
import 'settings_service.dart';

/// Summary counts produced by [DemoDataService.loadDemoData].
class DemoLoadSummary {
  const DemoLoadSummary({
    required this.itemsCreated,
    required this.customersCreated,
    required this.suppliersCreated,
    required this.purchasesCreated,
    required this.salesCreated,
    required this.safetyPath,
  });

  final int itemsCreated;
  final int customersCreated;
  final int suppliersCreated;
  final int purchasesCreated;
  final int salesCreated;
  final String safetyPath;
}

/// Populates deterministic demo inventory, parties, purchases, and sales using real services.
class DemoDataService {
  DemoDataService(
    this._db,
    this._company,
    this._settings,
    this._backup,
    this._audit, {
    DateTime Function()? clock,
    Future<Directory> Function()? dataDir,
  }) : _clock = clock ?? DateTime.now,
       _dataDir = dataDir ?? axialDataDir;

  final AppDatabase _db;
  final CompanyService _company;
  final SettingsService _settings;
  final BackupService _backup;
  final AuditService _audit;
  final DateTime Function() _clock;
  final Future<Directory> Function() _dataDir;

  /// Loads deterministic demo data into an invoice-free database. Needs [Permission.ownerTools].
  Future<DemoLoadSummary> loadDemoData() async {
    final AppUser actor = Session.requireUser();
    Session.requirePermission(Permission.ownerTools);

    final CompanyRow? company = await _company.get();
    if (!CompanyService.isSetupComplete(company)) {
      throw const AppException(
        'Complete the company setup first.',
        key: 'errCompanySetup',
      );
    }

    final int salesCount = (await _db.select(_db.salesInvoices).get()).length;
    final int purchasesCount =
        (await _db.select(_db.purchaseInvoices).get()).length;
    if (salesCount > 0 || purchasesCount > 0) {
      throw const AppException(
        'Cannot load demo data because invoices already exist.',
        key: 'errDemoNotEmpty',
      );
    }

    final DateTime baseNow = _clock();
    final Directory dir = await _dataDir();
    final Directory safetyDir = Directory(p.join(dir.path, 'safety'));
    if (!safetyDir.existsSync()) {
      safetyDir.createSync(recursive: true);
    }
    final File safetyFile = File(
      p.join(safetyDir.path, 'before_demo_${compactTimestamp(baseNow)}.db'),
    );
    await _db.customStatement(
      "VACUUM INTO '${escapeSqlLiteral(safetyFile.path)}'",
    );
    await _settings.set('demo_safety_path', safetyFile.path);

    final DemoSeedStats stats = await runDemoSeed(
      db: _db,
      companyService: _company,
      settingsService: _settings,
      actor: actor,
      homeState: company!.stateCode,
      baseNow: baseNow,
    );

    await _audit.log(
      'demo_data_loaded',
      'database',
      null,
      newJson: jsonEncode(<String, Object?>{
        'items': stats.itemsCreated,
        'customers': stats.customersCreated,
        'suppliers': stats.suppliersCreated,
        'purchases': stats.purchasesCreated,
        'sales': stats.salesCreated,
        'safetyPath': safetyFile.path,
      }),
    );
    AppLogger.info('demo', 'Loaded demo dataset sales=${stats.salesCreated}');

    return DemoLoadSummary(
      itemsCreated: stats.itemsCreated,
      customersCreated: stats.customersCreated,
      suppliersCreated: stats.suppliersCreated,
      purchasesCreated: stats.purchasesCreated,
      salesCreated: stats.salesCreated,
      safetyPath: safetyFile.path,
    );
  }

  /// Stages a startup restore back to the saved `demo_safety_path`. Needs [Permission.ownerTools].
  Future<void> removeDemoData({required String typedConfirmation}) async {
    Session.requirePermission(Permission.ownerTools);
    final String safetyPath = (await _settings.getString('demo_safety_path'))
        .trim();
    if (safetyPath.isEmpty || !File(safetyPath).existsSync()) {
      throw const AppException(
        'This file is not a valid AXIAL backup.',
        key: 'errRestoreInvalid',
      );
    }
    await _backup.requestRestore(
      File(safetyPath),
      typedConfirmation: typedConfirmation,
    );
    await _settings.set('demo_safety_path', '');
    await _audit.log(
      'demo_data_remove_requested',
      'database',
      null,
      newJson: jsonEncode(<String, Object?>{'safetyPath': safetyPath}),
    );
  }
}

/// Provides the application [DemoDataService].
final Provider<DemoDataService> demoDataServiceProvider =
    Provider<DemoDataService>(
      (Ref ref) => DemoDataService(
        ref.watch(appDatabaseProvider),
        ref.watch(companyServiceProvider),
        ref.watch(settingsServiceProvider),
        ref.watch(backupServiceProvider),
        ref.watch(auditServiceProvider),
        clock: ref.watch(clockProvider),
        dataDir: ref.watch(axialDataDirProvider),
      ),
    );
