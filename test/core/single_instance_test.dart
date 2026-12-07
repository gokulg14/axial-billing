import 'dart:io';

import 'package:axial_billing/core/single_instance.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'acquireSingleInstanceLock locks exclusively and releases on close',
    () async {
      final Directory tempDir = await Directory.systemTemp.createTemp(
        'axial_lock_test_',
      );
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final RandomAccessFile? first = await acquireSingleInstanceLock(tempDir);
      if (first == null) {
        fail('Expected initial lock acquisition to succeed');
      }

      final RandomAccessFile? secondWhileHeld = await acquireSingleInstanceLock(
        tempDir,
      );
      expect(secondWhileHeld, isNull);

      await first.close();

      final RandomAccessFile? thirdAfterRelease =
          await acquireSingleInstanceLock(tempDir);
      if (thirdAfterRelease == null) {
        fail('Expected lock acquisition after release to succeed');
      }
      await thirdAfterRelease.close();
    },
  );
}
