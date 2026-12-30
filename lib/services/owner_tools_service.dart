import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../core/constants/app_info.dart';
import '../core/errors/app_exception.dart';
import '../core/logging/app_logger.dart';
import '../core/providers/clock_provider.dart';
import '../core/session/permission.dart';
import '../core/session/session.dart';
import '../data/database.dart';
import '../data/providers.dart';
import 'audit_service.dart';
import 'backup_inspector.dart';

/// Signature for opening a local folder in Windows Explorer (injectable in tests).
typedef FolderOpener = Future<void> Function(
  String executable,
  List<String> args,
);

/// Owner-only maintenance actions: logs folder launch and sanitized diagnostics folder export.
class OwnerToolsService {
  OwnerToolsService(
    this._db,
    this._audit, {
    Future<Directory> Function()? dataDir,
    DateTime Function()? clock,
    FolderOpener? processStarter,
  }) : _dataDir = dataDir ?? axialDataDir,
       _clock = clock ?? DateTime.now,
       _startProcess = processStarter ?? _defaultStartProcess;

  final AppDatabase _db;
  final AuditService _audit;
  final Future<Directory> Function() _dataDir;
  final DateTime Function() _clock;
  final FolderOpener _startProcess;

  static Future<void> _defaultStartProcess(
    String exe,
    List<String> args,
  ) async {
    await Process.start(exe, args);
  }

  /// Opens `<dataDir>\logs` in Windows Explorer. Needs [Permission.ownerTools].
  Future<Directory> openLogsFolder() async {
    Session.requirePermission(Permission.ownerTools);
    final Directory dir = await _dataDir();
    final Directory logsDir = Directory(p.join(dir.path, 'logs'));
    if (!logsDir.existsSync()) {
      logsDir.createSync(recursive: true);
    }
    await _startProcess('explorer.exe', <String>[logsDir.path]);
    return logsDir;
  }

  /// Exports logs and sanitized diagnostics summary (never the database) into a new folder inside [destinationParent].
  /// Needs [Permission.ownerTools].
  Future<Directory> exportDiagnostics(
    Directory destinationParent, {
    required Size screenSize,
    required String localeCode,
  }) async {
    Session.requirePermission(Permission.ownerTools);
    if (!destinationParent.existsSync()) {
      destinationParent.createSync(recursive: true);
    }
    final DateTime now = _clock();
    final Directory outDir = _uniqueDiagnosticsFolder(destinationParent, now);
    outDir.createSync(recursive: true);

    final Directory dataDir = await _dataDir();
    final Directory logsDir = Directory(p.join(dataDir.path, 'logs'));
    if (logsDir.existsSync()) {
      for (final FileSystemEntity entity in logsDir.listSync()) {
        if (entity is File) {
          final String name = p.basename(entity.path);
          if (name.startsWith('app') && name.endsWith('.log')) {
            entity.copySync(p.join(outDir.path, name));
          }
        }
      }
    }

    final Map<String, int> tableCounts = <String, int>{};
    for (final String table in kAxialTableNames) {
      final res = await _db
          .customSelect('SELECT COUNT(*) AS cnt FROM $table')
          .getSingle();
      tableCounts[table] = res.read<int>('cnt');
    }

    final StringBuffer info = StringBuffer()
      ..writeln('AXIAL Billing Diagnostics')
      ..writeln('Generated at: ${localIsoTimestamp(now)}')
      ..writeln('App version: $kAppVersion')
      ..writeln('Schema version: ${_db.schemaVersion}')
      ..writeln('OS version: ${Platform.operatingSystemVersion}')
      ..writeln(
        'Screen size: ${screenSize.width.toInt()}x${screenSize.height.toInt()}',
      )
      ..writeln('Locale: $localeCode')
      ..writeln('Table row counts:');
    for (final MapEntry<String, int> e in tableCounts.entries) {
      info.writeln('  ${e.key}: ${e.value}');
    }

    try {
      final File summary = File(p.join(outDir.path, 'diagnostics.txt'));
      summary.writeAsStringSync(info.toString(), flush: true);
    } catch (e, st) {
      AppLogger.error('owner', 'Diagnostics export failed', e, st);
      throw const AppException(
        'Could not save the file. Check folder permissions and try again.',
        key: 'errExportFailed',
      );
    }

    await _audit.log(
      'diagnostics_exported',
      'diagnostics',
      null,
      newJson: jsonEncode(<String, Object?>{'folder': outDir.path}),
    );
    AppLogger.info('owner', 'Exported diagnostics to ${outDir.path}');
    return outDir;
  }

  Directory _uniqueDiagnosticsFolder(Directory parent, DateTime now) {
    final String base = 'axial_diagnostics_${minuteTimestamp(now)}';
    final Directory first = Directory(p.join(parent.path, base));
    if (!first.existsSync()) return first;
    int suffix = 2;
    while (true) {
      final Directory next = Directory(p.join(parent.path, '${base}_$suffix'));
      if (!next.existsSync()) return next;
      suffix++;
    }
  }
}

/// Overridable Windows process starter (for testing Explorer launch).
final Provider<FolderOpener> ownerFolderOpenerProvider = Provider<FolderOpener>(
  (Ref _) => (String exe, List<String> args) async {
    await Process.start(exe, args);
  },
);

/// Provides the application [OwnerToolsService].
final Provider<OwnerToolsService> ownerToolsServiceProvider =
    Provider<OwnerToolsService>(
      (Ref ref) => OwnerToolsService(
        ref.watch(appDatabaseProvider),
        ref.watch(auditServiceProvider),
        dataDir: ref.watch(axialDataDirProvider),
        clock: ref.watch(clockProvider),
        processStarter: ref.watch(ownerFolderOpenerProvider),
      ),
    );
