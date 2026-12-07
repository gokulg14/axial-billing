import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

/// File logger writing timestamped lines to `app.log` with size rotation.
final class AppLogger {
  AppLogger._();

  static const int defaultMaxBytes = 2 * 1024 * 1024;
  static const int maxBackupFiles = 3;

  static Directory? _logsDir;
  static int _maxBytes = defaultMaxBytes;

  /// Configures the output directory and rotation threshold.
  static void init(Directory logsDir, {int maxBytes = defaultMaxBytes}) {
    if (!logsDir.existsSync()) {
      logsDir.createSync(recursive: true);
    }
    _logsDir = logsDir;
    _maxBytes = maxBytes;
  }

  /// Clears logger state (intended for unit tests).
  @visibleForTesting
  static void reset() {
    _logsDir = null;
    _maxBytes = defaultMaxBytes;
  }

  /// Writes a debug entry (only recorded in debug builds).
  static void debug(String area, String message) {
    if (!kDebugMode) {
      return;
    }
    _write('DEBUG', area, message);
  }

  /// Writes an informational entry.
  static void info(String area, String message) {
    _write('INFO', area, message);
  }

  /// Writes a warning entry.
  static void warn(String area, String message) {
    _write('WARN', area, message);
  }

  /// Writes an error entry with optional exception and stack trace lines.
  static void error(
    String area,
    String message, [
    Object? error,
    StackTrace? stack,
  ]) {
    final StringBuffer body = StringBuffer(message);
    if (error != null) {
      body.write('\n$error');
    }
    if (stack != null) {
      body.write('\n$stack');
    }
    _write('ERROR', area, body.toString());
  }

  static void _write(String level, String area, String message) {
    final Directory? dir = _logsDir;
    if (dir == null) {
      return;
    }
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    final File logFile = File(p.join(dir.path, 'app.log'));
    if (logFile.existsSync() && logFile.lengthSync() >= _maxBytes) {
      _rotate(dir, logFile);
    }
    final String line =
        '${_formatTimestamp(DateTime.now())} [$level] $area: $message\n';
    logFile.writeAsStringSync(line, mode: FileMode.append, flush: true);
  }

  static void _rotate(Directory dir, File currentFile) {
    final File oldest = File(p.join(dir.path, 'app.$maxBackupFiles.log'));
    if (oldest.existsSync()) {
      oldest.deleteSync();
    }
    for (int i = maxBackupFiles - 1; i >= 1; i--) {
      final File src = File(p.join(dir.path, 'app.$i.log'));
      if (src.existsSync()) {
        src.renameSync(p.join(dir.path, 'app.${i + 1}.log'));
      }
    }
    if (currentFile.existsSync()) {
      currentFile.renameSync(p.join(dir.path, 'app.1.log'));
    }
  }

  static String _formatTimestamp(DateTime dt) {
    final String y = dt.year.toString().padLeft(4, '0');
    final String m = dt.month.toString().padLeft(2, '0');
    final String d = dt.day.toString().padLeft(2, '0');
    final String hh = dt.hour.toString().padLeft(2, '0');
    final String mm = dt.minute.toString().padLeft(2, '0');
    final String ss = dt.second.toString().padLeft(2, '0');
    final String ms = dt.millisecond.toString().padLeft(3, '0');
    return '$y-$m-$d $hh:$mm:$ss.$ms';
  }
}
