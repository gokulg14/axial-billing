import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart' as sqlite;

/// Canonical 14 SQLite table names expected in every valid AXIAL database.
const List<String> kAxialTableNames = <String>[
  'users',
  'company',
  'settings',
  'tax_rates',
  'items',
  'parties',
  'number_series',
  'sales_invoices',
  'sales_invoice_items',
  'purchase_invoices',
  'purchase_invoice_items',
  'stock_movements',
  'audit_log',
  'backup_log',
];

/// Result of inspecting a SQLite backup file without modifying it.
class BackupCheck {
  const BackupCheck({
    required this.ok,
    this.reasonKey,
    this.reason,
    this.schemaVersion,
    this.invoiceCount,
  });

  final bool ok;
  final String? reasonKey;
  final String? reason;
  final int? schemaVersion;
  final int? invoiceCount;
}

/// Escapes single quotes for SQLite string literals such as `VACUUM INTO`.
String escapeSqlLiteral(String value) => value.replaceAll("'", "''");

/// Formats [dt] as `YYYYMMDD_HHMM` for backup file names.
String minuteTimestamp(DateTime dt) {
  final String y = dt.year.toString().padLeft(4, '0');
  final String m = dt.month.toString().padLeft(2, '0');
  final String d = dt.day.toString().padLeft(2, '0');
  final String hh = dt.hour.toString().padLeft(2, '0');
  final String mm = dt.minute.toString().padLeft(2, '0');
  return '$y$m${d}_$hh$mm';
}

/// Formats [dt] as `YYYYMMDD_HHMMSS` for unique/safety file names.
String compactTimestamp(DateTime dt) {
  final String ss = dt.second.toString().padLeft(2, '0');
  return '${minuteTimestamp(dt)}$ss';
}

/// Formats [dt] as local ISO-8601 without offset (`YYYY-MM-DDTHH:MM:SS`).
String localIsoTimestamp(DateTime dt) {
  final String y = dt.year.toString().padLeft(4, '0');
  final String m = dt.month.toString().padLeft(2, '0');
  final String d = dt.day.toString().padLeft(2, '0');
  final String hh = dt.hour.toString().padLeft(2, '0');
  final String mm = dt.minute.toString().padLeft(2, '0');
  final String ss = dt.second.toString().padLeft(2, '0');
  return '$y-$m-${d}T$hh:$mm:$ss';
}

/// Opens [file] read-only with `sqlite3` and validates integrity, tables, and schema version.
BackupCheck inspectSqliteBackupFile(
  File file, {
  required int maxSchemaVersion,
}) {
  if (!file.existsSync() || file.lengthSync() <= 0) {
    return const BackupCheck(
      ok: false,
      reasonKey: 'errRestoreInvalid',
      reason: 'Backup file does not exist or is empty.',
    );
  }
  sqlite.Database? rawDb;
  try {
    rawDb = sqlite.sqlite3.open(file.path, mode: sqlite.OpenMode.readOnly);
    final sqlite.ResultSet integrity = rawDb.select('PRAGMA integrity_check');
    if (integrity.isEmpty ||
        integrity.first.columnAt(0).toString().toLowerCase() != 'ok') {
      return const BackupCheck(
        ok: false,
        reasonKey: 'errRestoreInvalid',
        reason: 'Integrity check failed.',
      );
    }
    final sqlite.ResultSet tables = rawDb.select(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    final Set<String> presentTables = <String>{
      for (final sqlite.Row row in tables) row.columnAt(0).toString(),
    };
    for (final String requiredTable in kAxialTableNames) {
      if (!presentTables.contains(requiredTable)) {
        return BackupCheck(
          ok: false,
          reasonKey: 'errRestoreInvalid',
          reason: 'Missing required table $requiredTable.',
        );
      }
    }
    final int version = rawDb.userVersion;
    if (version <= 0) {
      return const BackupCheck(
        ok: false,
        reasonKey: 'errRestoreInvalid',
        reason: 'Unrecognized database version.',
      );
    }
    if (version > maxSchemaVersion) {
      return BackupCheck(
        ok: false,
        reasonKey: 'errRestoreNewer',
        reason: 'Database schema version $version is newer than supported.',
        schemaVersion: version,
      );
    }
    final sqlite.ResultSet countRes = rawDb.select(
      'SELECT COUNT(*) FROM sales_invoices',
    );
    final int invoiceCount = countRes.first.columnAt(0) as int;
    return BackupCheck(
      ok: true,
      schemaVersion: version,
      invoiceCount: invoiceCount,
    );
  } catch (_) {
    return const BackupCheck(
      ok: false,
      reasonKey: 'errRestoreInvalid',
      reason: 'File is not a valid SQLite database.',
    );
  } finally {
    rawDb?.close();
  }
}

/// Deletes older safety copies in [safetyDir], keeping only the [keep] newest files.
Future<void> pruneOldSafetyCopies(
  Directory safetyDir, {
  String prefix = 'before_restore_',
  int keep = 10,
}) async {
  if (!await safetyDir.exists()) return;
  final List<File> matching = <File>[];
  await for (final FileSystemEntity entity in safetyDir.list()) {
    if (entity is File) {
      final String name = p.basename(entity.path);
      if (name.startsWith(prefix) && name.endsWith('.db')) {
        matching.add(entity);
      }
    }
  }
  matching.sort(
    (File a, File b) => p.basename(b.path).compareTo(p.basename(a.path)),
  );
  for (int i = keep; i < matching.length; i++) {
    if (await matching[i].exists()) {
      await matching[i].delete();
    }
  }
}
