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
import '../data/repositories/backup_repository.dart';
import 'audit_service.dart';
import 'backup_inspector.dart';
import 'settings_service.dart';

export 'backup_inspector.dart' show BackupCheck, kAxialTableNames;

/// Creates verified SQLite backups, inspects `.db` backups, probes USB drives, and stages restores.
class BackupService {
  BackupService(
    this._db,
    this._settings,
    this._audit, {
    BackupRepository? repo,
    DateTime Function()? clock,
    Future<Directory> Function()? dataDir,
    bool Function(String driveRoot)? driveExists,
    BackupCheck Function(File file, int maxSchemaVersion)? inspector,
  }) : _repo = repo ?? BackupRepository(_db),
       _clock = clock ?? DateTime.now,
       _dataDir = dataDir ?? axialDataDir,
       _driveExists = driveExists ?? _defaultDriveExists,
       _inspector = inspector ?? _defaultInspect;

  final AppDatabase _db;
  final BackupRepository _repo;
  final SettingsService _settings;
  final AuditService _audit;
  final DateTime Function() _clock;
  final Future<Directory> Function() _dataDir;
  final bool Function(String driveRoot) _driveExists;
  final BackupCheck Function(File file, int maxSchemaVersion) _inspector;

  static bool _defaultDriveExists(String driveRoot) =>
      Directory(driveRoot).existsSync();

  static BackupCheck _defaultInspect(File file, int maxSchemaVersion) =>
      inspectSqliteBackupFile(file, maxSchemaVersion: maxSchemaVersion);

  /// Creates a consistent SQLite backup copy in [folder] using `VACUUM INTO` and verifies it. Needs [Permission.backupRestore].
  Future<File> backupTo(Directory folder, {String type = 'manual'}) async {
    Session.requirePermission(Permission.backupRestore);
    final DateTime now = _clock();
    try {
      if (!await folder.exists()) {
        await folder.create(recursive: true);
      }
    } catch (e, st) {
      AppLogger.error('backup', 'Cannot create backup folder', e, st);
      throw const AppException(
        'Could not create or access the backup folder.',
        key: 'errBackupFolder',
      );
    }

    final File target = await _resolveBackupFile(folder, now);
    final String createdAt = localIsoTimestamp(now);
    try {
      // Run outside any transaction so SQLite allows VACUUM INTO.
      await _db.customStatement(
        "VACUUM INTO '${escapeSqlLiteral(target.path)}'",
      );
      final BackupCheck check = _inspector(target, _db.schemaVersion);
      if (!check.ok) {
        await _deleteQuietly(target);
        final String reason = check.reason ?? 'Verification failed.';
        await _tryLogFailed(target.path, type, createdAt);
        throw AppException(
          'Backup failed: $reason',
          key: 'errBackupFailed',
          params: <String, String>{'reason': reason},
        );
      }
      final int logId = await _repo.insertLog(
        path: target.path,
        backupType: type,
        status: 'ok',
        createdAt: createdAt,
      );
      await _settings.set('backup_folder', folder.path);
      await _audit.log(
        'backup_created',
        'backup_log',
        logId,
        newJson: jsonEncode(<String, Object?>{
          'path': target.path,
          'type': type,
          'schemaVersion': check.schemaVersion,
        }),
      );
      AppLogger.info('backup', 'Backup created path=${target.path}');
      return target;
    } on AppException {
      rethrow;
    } catch (e, st) {
      await _deleteQuietly(target);
      AppLogger.error('backup', 'Backup creation failed', e, st);
      final String reason = e.toString().trim().isEmpty
          ? 'Could not write backup.'
          : e.toString().trim();
      await _tryLogFailed(target.path, type, createdAt);
      throw AppException(
        'Backup failed: $reason',
        key: 'errBackupFailed',
        params: <String, String>{'reason': reason},
      );
    }
  }

  /// Validates [file] read-only for SQLite integrity, AXIAL tables, and schema version. Needs [Permission.backupRestore].
  Future<BackupCheck> validateBackup(File file) async {
    Session.requirePermission(Permission.backupRestore);
    return _inspector(file, _db.schemaVersion);
  }

  /// Lists recent backup log entries newest first. Needs [Permission.backupRestore].
  Future<List<BackupLogRow>> history({int limit = 50}) async {
    Session.requirePermission(Permission.backupRestore);
    return _repo.listLogs(limit: limit);
  }

  /// Returns the timestamp of the latest successful backup, or `null` if none. Needs [Permission.backupRestore].
  Future<DateTime?> lastBackup() async {
    Session.requirePermission(Permission.backupRestore);
    final BackupLogRow? latest = await _repo.latestSuccessfulBackup();
    if (latest == null) return null;
    return DateTime.tryParse(latest.createdAt);
  }

  /// Returns existing Windows drive roots (`D:\`..`Z:\`) via the injected probe. Needs [Permission.backupRestore].
  Future<List<String>> usbDriveCandidates() async {
    Session.requirePermission(Permission.backupRestore);
    final List<String> found = <String>[];
    for (int code = 68; code <= 90; code++) {
      final String root = '${String.fromCharCode(code)}:\\';
      if (_driveExists(root)) {
        found.add(root);
      }
    }
    return found;
  }

  /// Stages [backup] for startup restore after verifying `RESTORE`, taking a safety copy first. Needs [Permission.backupRestore].
  Future<void> requestRestore(
    File backup, {
    required String typedConfirmation,
  }) async {
    Session.requirePermission(Permission.backupRestore);
    final AppUser user = Session.requireUser();
    if (typedConfirmation != 'RESTORE') {
      throw const AppException(
        'Type RESTORE in capitals to confirm.',
        key: 'errRestoreConfirm',
      );
    }
    final BackupCheck check = await validateBackup(backup);
    if (!check.ok) {
      final String key = check.reasonKey ?? 'errRestoreInvalid';
      throw AppException(
        key == 'errRestoreNewer'
            ? 'This backup is from a newer version of the app.'
            : 'This file is not a valid AXIAL backup.',
        key: key,
      );
    }

    final DateTime now = _clock();
    final Directory dataDir = await _dataDir();
    final Directory safetyDir = Directory(p.join(dataDir.path, 'safety'));
    if (!await safetyDir.exists()) {
      await safetyDir.create(recursive: true);
    }
    final File safetyFile = await _uniqueSafetyFile(safetyDir, now);
    await _db.customStatement(
      "VACUUM INTO '${escapeSqlLiteral(safetyFile.path)}'",
    );
    await pruneOldSafetyCopies(safetyDir, prefix: 'before_restore_', keep: 10);

    final File marker = File(p.join(dataDir.path, 'pending_restore.json'));
    final String requestedAt = localIsoTimestamp(now);
    final Map<String, Object?> payload = <String, Object?>{
      'backupPath': backup.path,
      'safetyPath': safetyFile.path,
      'requestedByUserId': user.id,
      'requestedByName': user.fullName,
      'requestedAt': requestedAt,
    };
    await marker.writeAsString(jsonEncode(payload), flush: true);

    await _audit.log(
      'restore_requested',
      'database',
      null,
      newJson: jsonEncode(<String, Object?>{
        'backupPath': backup.path,
        'safetyPath': safetyFile.path,
      }),
    );
    AppLogger.info('backup', 'Staged restore from ${backup.path}');
  }

  Future<File> _resolveBackupFile(Directory folder, DateTime now) async {
    final File first = File(
      p.join(folder.path, 'axial_${minuteTimestamp(now)}.db'),
    );
    if (!await first.exists()) {
      return first;
    }
    final String withSecondsBase = 'axial_${compactTimestamp(now)}';
    final File second = File(p.join(folder.path, '$withSecondsBase.db'));
    if (!await second.exists()) {
      return second;
    }
    int suffix = 2;
    while (true) {
      final File candidate = File(
        p.join(folder.path, '${withSecondsBase}_$suffix.db'),
      );
      if (!await candidate.exists()) {
        return candidate;
      }
      suffix++;
    }
  }

  Future<File> _uniqueSafetyFile(Directory safetyDir, DateTime now) async {
    final String base = 'before_restore_${compactTimestamp(now)}';
    final File first = File(p.join(safetyDir.path, '$base.db'));
    if (!await first.exists()) return first;
    int suffix = 2;
    while (true) {
      final File next = File(p.join(safetyDir.path, '${base}_$suffix.db'));
      if (!await next.exists()) return next;
      suffix++;
    }
  }

  Future<void> _tryLogFailed(String path, String type, String createdAt) async {
    try {
      await _repo.insertLog(
        path: path,
        backupType: type,
        status: 'failed',
        createdAt: createdAt,
      );
    } catch (_) {
      // Ignore logging error if database is unavailable.
    }
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup failure after failed backup.
    }
  }
}

/// Provides the application [BackupService].
final Provider<BackupService> backupServiceProvider = Provider<BackupService>(
  (Ref ref) => BackupService(
    ref.watch(appDatabaseProvider),
    ref.watch(settingsServiceProvider),
    ref.watch(auditServiceProvider),
    repo: ref.watch(backupRepositoryProvider),
    clock: ref.watch(clockProvider),
    dataDir: ref.watch(axialDataDirProvider),
  ),
);
