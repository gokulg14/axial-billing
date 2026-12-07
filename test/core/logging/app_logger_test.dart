import 'dart:io';

import 'package:axial_billing/core/logging/app_logger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('axial_logger_test_');
    AppLogger.reset();
  });

  tearDown(() async {
    AppLogger.reset();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('writes info, warn, debug, and error entries with stack traces', () {
    AppLogger.init(tempDir);

    AppLogger.debug('test', 'debug entry');
    AppLogger.info('sales', 'invoice created id=12');
    AppLogger.warn('stock', 'low stock id=3');
    AppLogger.error(
      'db',
      'query failed',
      StateError('bad state'),
      StackTrace.current,
    );

    final String content = File(p.join(tempDir.path, 'app.log'))
        .readAsStringSync();
    expect(content, contains('[DEBUG] test: debug entry'));
    expect(content, contains('[INFO] sales: invoice created id=12'));
    expect(content, contains('[WARN] stock: low stock id=3'));
    expect(content, contains('[ERROR] db: query failed'));
    expect(content, contains('Bad state: bad state'));
  });

  test('rotates app.log when passing maxBytes and keeps 3 old files', () {
    AppLogger.init(tempDir, maxBytes: 80);

    for (int i = 0; i < 12; i++) {
      AppLogger.info(
        'rotate',
        'entry number $i with enough text to exceed limit',
      );
    }

    expect(File(p.join(tempDir.path, 'app.log')).existsSync(), isTrue);
    expect(File(p.join(tempDir.path, 'app.1.log')).existsSync(), isTrue);
    expect(File(p.join(tempDir.path, 'app.2.log')).existsSync(), isTrue);
    expect(File(p.join(tempDir.path, 'app.3.log')).existsSync(), isTrue);
    expect(File(p.join(tempDir.path, 'app.4.log')).existsSync(), isFalse);
  });
}
