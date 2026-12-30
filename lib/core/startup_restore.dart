import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../data/database.dart';
import '../data/providers.dart';
import '../services/audit_service.dart';
import '../services/backup_inspector.dart';
import 'logging/app_logger.dart';
import 'single_instance.dart';

/// Result of processing a staged restore marker before opening the database.
class RestoreOutcome {
  const RestoreOutcome({
    required this.attempted,
    required this.ok,
    required this.message,
    this.backupPath,
    this.safetyPath,
    this.requestedByUserId,
    this.at,
  });

  final bool attempted;
  final bool ok;
  final String message;
  final String? backupPath;
  final String? safetyPath;
  final int? requestedByUserId;
  final String? at;

  Map<String, Object?> toJson() => <String, Object?>{
    'attempted': attempted,
    'ok': ok,
    'message': message,
    'backupPath': backupPath,
    'safetyPath': safetyPath,
    'requestedByUserId': requestedByUserId,
    'at': at,
  };

  factory RestoreOutcome.fromJson(Map<String, Object?> map) => RestoreOutcome(
    attempted: (map['attempted'] as bool?) ?? true,
    ok: (map['ok'] as bool?) ?? false,
    message: (map['message'] as String?) ?? '',
    backupPath: map['backupPath'] as String?,
    safetyPath: map['safetyPath'] as String?,
    requestedByUserId: map['requestedByUserId'] as int?,
    at: map['at'] as String?,
  );
}

/// Applies a staged `pending_restore.json` before `AppDatabase` opens, rolling back to the safety copy on any copy error.
Future<RestoreOutcome> applyPendingRestore(
  Directory dataDir, {
  void Function(String level, String message)? log,
  Future<void> Function(File src, File dst)? copyFile,
  int maxSchemaVersion = 1,
}) async {
  void writeLog(String level, String message) {
    if (log != null) {
      log(level, message);
      return;
    }
    if (level == 'error') {
      AppLogger.error('restore', message);
    } else if (level == 'warn') {
      AppLogger.warn('restore', message);
    } else {
      AppLogger.info('restore', message);
    }
  }

  final File marker = File(p.join(dataDir.path, 'pending_restore.json'));
  if (!await marker.exists()) {
    return const RestoreOutcome(attempted: false, ok: true, message: '');
  }

  String? backupPath;
  String? safetyPath;
  int? requestedByUserId;
  bool mainDbDeleted = false;
  final File dbFile = File(p.join(dataDir.path, 'axial.db'));
  final String nowIso = localIsoTimestamp(DateTime.now());

  try {
    final Map<String, Object?> raw =
        jsonDecode(await marker.readAsString()) as Map<String, Object?>;
    backupPath = raw['backupPath'] as String?;
    safetyPath = raw['safetyPath'] as String?;
    requestedByUserId = raw['requestedByUserId'] as int?;

    if (backupPath == null || backupPath.isEmpty) {
      return await _writeFailedResult(
        dataDir,
        marker,
        message: 'Restore marker had no backup path.',
        backupPath: backupPath,
        safetyPath: safetyPath,
        requestedByUserId: requestedByUserId,
        at: nowIso,
      );
    }

    final File backupFile = File(backupPath);
    final BackupCheck check = inspectSqliteBackupFile(
      backupFile,
      maxSchemaVersion: maxSchemaVersion,
    );
    if (!check.ok) {
      writeLog('warn', 'Pending restore rejected: ${check.reason}');
      return await _writeFailedResult(
        dataDir,
        marker,
        message: check.reason ?? 'Backup validation failed.',
        backupPath: backupPath,
        safetyPath: safetyPath,
        requestedByUserId: requestedByUserId,
        at: nowIso,
      );
    }

    await _deleteIfExists(File(p.join(dataDir.path, 'axial.db-wal')));
    await _deleteIfExists(File(p.join(dataDir.path, 'axial.db-shm')));
    if (await dbFile.exists()) {
      mainDbDeleted = true;
      await dbFile.delete();
    } else {
      mainDbDeleted = true;
    }

    if (copyFile != null) {
      await copyFile(backupFile, dbFile);
    } else {
      await backupFile.copy(dbFile.path);
    }

    await _deleteIfExists(marker);
    final RestoreOutcome okOutcome = RestoreOutcome(
      attempted: true,
      ok: true,
      message: 'Database restored from backup.',
      backupPath: backupPath,
      safetyPath: safetyPath,
      requestedByUserId: requestedByUserId,
      at: nowIso,
    );
    await _writeResultFile(dataDir, okOutcome);
    writeLog('info', 'Restored axial.db from $backupPath');
    return okOutcome;
  } catch (e) {
    writeLog('error', 'Startup restore failed: $e');
    if (mainDbDeleted && safetyPath != null && safetyPath.isNotEmpty) {
      final File safetyFile = File(safetyPath);
      if (await safetyFile.exists()) {
        await _deleteIfExists(dbFile);
        await safetyFile.copy(dbFile.path);
        writeLog('warn', 'Rolled back axial.db from safety copy $safetyPath');
      }
    }
    return await _writeFailedResult(
      dataDir,
      marker,
      message: 'Restore failed: $e',
      backupPath: backupPath,
      safetyPath: safetyPath,
      requestedByUserId: requestedByUserId,
      at: nowIso,
    );
  }
}

/// Consumes `restore_result.json` once after DB opens, writes an audit entry, and removes the file.
Future<RestoreOutcome?> consumeRestoreResult(
  AppDatabase db,
  Directory dataDir,
) async {
  final File resultFile = File(p.join(dataDir.path, 'restore_result.json'));
  if (!await resultFile.exists()) {
    return null;
  }
  try {
    final Map<String, Object?> map =
        jsonDecode(await resultFile.readAsString()) as Map<String, Object?>;
    final RestoreOutcome outcome = RestoreOutcome.fromJson(map);
    final AuditService audit = AuditService(
      db,
      currentUserId: () => outcome.requestedByUserId,
    );
    await audit.log(
      outcome.ok ? 'database_restored' : 'restore_failed',
      'database',
      null,
      newJson: jsonEncode(outcome.toJson()),
    );
    await _deleteIfExists(resultFile);
    return outcome;
  } catch (e, st) {
    AppLogger.error('restore', 'Failed to consume restore_result.json', e, st);
    await _deleteIfExists(resultFile);
    return null;
  }
}

/// Launches a fresh `--restarted` instance of the app in detached mode and exits the current process.
Future<void> restartApp({
  Future<void> Function(String executable, List<String> args)? launcher,
  void Function(int code)? exitProcess,
  SingleInstanceLockHolder? lockHolder,
}) async {
  await lockHolder?.release();
  final String exe = Platform.resolvedExecutable;
  const List<String> args = <String>['--restarted'];
  if (launcher != null) {
    await launcher(exe, args);
  } else {
    await Process.start(exe, args, mode: ProcessStartMode.detached);
  }
  (exitProcess ?? exit)(0);
}

/// Provides any startup [RestoreOutcome] loaded by `main.dart` so the first screen shows a toast.
final Provider<RestoreOutcome?> initialRestoreOutcomeProvider =
    Provider<RestoreOutcome?>((Ref _) => null);

/// Provides the app restart trigger used after staging a restore (overridable in widget tests).
final Provider<Future<void> Function()> appRestarterProvider =
    Provider<Future<void> Function()>(
      (Ref ref) =>
          () => restartApp(lockHolder: ref.read(singleInstanceLockProvider)),
    );

Future<void> _deleteIfExists(File file) async {
  if (await file.exists()) {
    await file.delete();
  }
}

Future<void> _writeResultFile(Directory dataDir, RestoreOutcome outcome) async {
  final File resultFile = File(p.join(dataDir.path, 'restore_result.json'));
  await resultFile.writeAsString(jsonEncode(outcome.toJson()), flush: true);
}

Future<RestoreOutcome> _writeFailedResult(
  Directory dataDir,
  File marker, {
  required String message,
  String? backupPath,
  String? safetyPath,
  int? requestedByUserId,
  required String at,
}) async {
  await _deleteIfExists(marker);
  final RestoreOutcome failed = RestoreOutcome(
    attempted: true,
    ok: false,
    message: message,
    backupPath: backupPath,
    safetyPath: safetyPath,
    requestedByUserId: requestedByUserId,
    at: at,
  );
  await _writeResultFile(dataDir, failed);
  return failed;
}
