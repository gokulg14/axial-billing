import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// PBKDF2-HMAC-SHA256 password hasher using per-password 16-byte random salts.
class PasswordHasher {
  const PasswordHasher({
    this.iterations = defaultIterations,
    this.useIsolate = true,
  });

  /// Default PBKDF2 iteration count tuned to stay under 1 second on this PC
  /// (benchmarked: 100k = 1961 ms, 60k = 1081 ms, 50k = 867 ms).
  static const int defaultIterations = 50000;
  static const int _saltBytes = 16;
  static const int _hashBits = 256;

  final int iterations;

  /// Runs PBKDF2 in [Isolate.run] in production; set `false` only in widget tests (`FakeAsync`).
  final bool useIsolate;

  /// Hashes [password] as `pbkdf2$<iterations>$<saltBase64>$<hashBase64>`.
  Future<String> hash(String password) {
    final int iter = iterations;
    if (!useIsolate) {
      return _hashSyncOrFuture(password, iter);
    }
    return Isolate.run(() => _hashSyncOrFuture(password, iter));
  }

  /// Verifies [password] against a stored PBKDF2 string in constant time.
  Future<bool> verify(String password, String stored) {
    final List<String> parts = stored.split(r'$');
    if (parts.length != 4 || parts[0] != 'pbkdf2') {
      return Future<bool>.value(false);
    }
    final int? parsedIterations = int.tryParse(parts[1]);
    if (parsedIterations == null || parsedIterations <= 0) {
      return Future<bool>.value(false);
    }
    late final Uint8List salt;
    late final Uint8List expected;
    try {
      salt = base64Decode(parts[2]);
      expected = base64Decode(parts[3]);
    } on FormatException {
      return Future<bool>.value(false);
    }
    if (salt.isEmpty || expected.isEmpty) {
      return Future<bool>.value(false);
    }
    if (!useIsolate) {
      return _verifySyncOrFuture(password, salt, expected, parsedIterations);
    }
    return Isolate.run(
      () => _verifySyncOrFuture(password, salt, expected, parsedIterations),
    );
  }

  static Future<String> _hashSyncOrFuture(
    String password,
    int iterations,
  ) async {
    final Random secureRandom = Random.secure();
    final Uint8List salt = Uint8List(_saltBytes);
    for (int i = 0; i < _saltBytes; i++) {
      salt[i] = secureRandom.nextInt(256);
    }
    final List<int> derived = await _derive(
      password: password,
      salt: salt,
      iterations: iterations,
    );
    return 'pbkdf2\$$iterations\$${base64Encode(salt)}\$${base64Encode(derived)}';
  }

  static Future<bool> _verifySyncOrFuture(
    String password,
    Uint8List salt,
    Uint8List expected,
    int iterations,
  ) async {
    final List<int> actual = await _derive(
      password: password,
      salt: salt,
      iterations: iterations,
    );
    return _constantTimeEquals(actual, expected);
  }

  static Future<List<int>> _derive({
    required String password,
    required Uint8List salt,
    required int iterations,
  }) async {
    final Pbkdf2 algorithm = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: _hashBits,
    );
    final SecretKey key = await algorithm.deriveKeyFromPassword(
      password: password,
      nonce: salt,
    );
    return key.extractBytes();
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) {
      return false;
    }
    int diff = 0;
    for (int i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}

/// Provides the application [PasswordHasher].
final Provider<PasswordHasher> passwordHasherProvider =
    Provider<PasswordHasher>((Ref ref) => const PasswordHasher());
