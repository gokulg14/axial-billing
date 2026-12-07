import 'dart:io';

import 'package:path/path.dart' as p;

/// Acquires an exclusive lock on `axial.lock` inside [dir]; returns `null` if locked.
Future<RandomAccessFile?> acquireSingleInstanceLock(Directory dir) async {
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  final File lockFile = File(p.join(dir.path, 'axial.lock'));
  final RandomAccessFile raf = await lockFile.open(mode: FileMode.write);
  try {
    await raf.lock(FileLock.exclusive);
    return raf;
  } on FileSystemException {
    await raf.close();
    return null;
  }
}
