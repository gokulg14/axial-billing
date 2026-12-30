import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('installer/axial_setup.iss meets safety, path, and VC++ redistributable rules', () {
    final File issFile = File('installer/axial_setup.iss');
    expect(issFile.existsSync(), isTrue);
    final String content = issFile.readAsStringSync();
    final String lower = content.toLowerCase();

    expect(
      lower.contains('[uninstalldelete]') || lower.contains('uninstalldelete'),
      isFalse,
      reason: 'Installer must never have UninstallDelete',
    );
    expect(
      lower.contains('appdata'),
      isFalse,
      reason: 'Installer must never reference APPDATA',
    );
    expect(
      content.contains('vc_redist.x64.exe'),
      isTrue,
      reason: 'Installer must bundle and conditionally run vc_redist.x64.exe',
    );
    expect(
      content.contains('{autopf}'),
      isTrue,
      reason: 'Installer must install under {autopf}',
    );
  });
}
