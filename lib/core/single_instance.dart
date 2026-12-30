import 'dart:io';

import 'package:path/path.dart' as p;

/// Holds the active single-instance lock file so restore restart can release it cleanly.
class SingleInstanceLockHolder {
  SingleInstanceLockHolder(this._file);

  RandomAccessFile? _file;

  /// Closes the lock handle if currently open.
  Future<void> release() async {
    final RandomAccessFile? handle = _file;
    _file = null;
    if (handle != null) {
      await handle.close();
    }
  }
}

/// Acquires an exclusive lock on `axial.lock` inside [dir]; retries up to [maxAttempts] times when restarting.
Future<RandomAccessFile?> acquireSingleInstanceLock(
  Directory dir, {
  int maxAttempts = 1,
  Duration retryDelay = const Duration(milliseconds: 500),
}) async {
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  final File lockFile = File(p.join(dir.path, 'axial.lock'));
  final int attempts = maxAttempts < 1 ? 1 : maxAttempts;
  for (int attempt = 1; attempt <= attempts; attempt++) {
    final RandomAccessFile? acquired = await _tryLockOnce(lockFile);
    if (acquired != null) {
      return acquired;
    }
    if (attempt < attempts) {
      await Future<void>.delayed(retryDelay);
    }
  }
  return null;
}

Future<RandomAccessFile?> _tryLockOnce(File lockFile) async {
  final RandomAccessFile raf = await lockFile.open(mode: FileMode.write);
  try {
    await raf.lock(FileLock.exclusive);
    return raf;
  } on FileSystemException {
    await raf.close();
    return null;
  }
}
