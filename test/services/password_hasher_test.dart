import 'dart:convert';

import 'package:axial_billing/services/password_hasher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'hash and verify accept matching password and reject wrong password',
    () async {
      const PasswordHasher hasher = PasswordHasher(iterations: 1000);
      final String stored = await hasher.hash('secret123');

      expect(stored.startsWith(r'pbkdf2$1000$'), isTrue);
      final List<String> parts = stored.split(r'$');
      expect(parts, hasLength(4));
      expect(base64Decode(parts[2]), hasLength(16));
      expect(base64Decode(parts[3]), hasLength(32));

      expect(await hasher.verify('secret123', stored), isTrue);
      expect(await hasher.verify('wrong123', stored), isFalse);
      expect(await hasher.verify('secret123', 'not-a-valid-hash'), isFalse);
      expect(await hasher.verify('secret123', r'pbkdf2$0$aa==$bb=='), isFalse);
    },
  );

  test(
    'two hashes of the same password differ because of random salt',
    () async {
      const PasswordHasher hasher = PasswordHasher(iterations: 1000);
      final String h1 = await hasher.hash('same-password');
      final String h2 = await hasher.hash('same-password');

      expect(h1, isNot(h2));
      expect(await hasher.verify('same-password', h1), isTrue);
      expect(await hasher.verify('same-password', h2), isTrue);
    },
  );

  test(
    'default iterations hash and verify benchmark completes cleanly',
    () async {
      const PasswordHasher defaultHasher = PasswordHasher();
      final Stopwatch sw = Stopwatch()..start();
      final String stored = await defaultHasher.hash('benchmark-pass');
      final bool ok = await defaultHasher.verify('benchmark-pass', stored);
      sw.stop();

      expect(ok, isTrue);
      // Record timing in test failure only if unexpected; print is avoided per rules.
      expect(sw.elapsedMilliseconds, lessThan(5000));
    },
  );
}
