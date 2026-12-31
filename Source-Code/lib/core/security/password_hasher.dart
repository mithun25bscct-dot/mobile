import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

/// Salted password hasher using pure-Dart cryptographic SHA-256 stretching.
///
/// Format stored in SQLite (`users.password_hash`):
/// `sha256$<iterations>$<saltHex>$<hashHex>`
///
/// Plaintext passwords are NEVER stored anywhere in the app or database.
abstract final class PasswordHasher {
  static const int defaultIterations = 10000;
  static const int _saltByteLength = 16;

  static final Random _secureRandom = Random.secure();

  /// Generates a cryptographically secure random hex salt.
  static String generateSalt([int byteLength = _saltByteLength]) {
    final bytes = List<int>.generate(byteLength, (_) => _secureRandom.nextInt(256));
    return _bytesToHex(bytes);
  }

  /// Hashes [password] with a random per-user salt (or a provided [salt] for testing).
  static String hashPassword(
    String password, {
    String? salt,
    int iterations = defaultIterations,
  }) {
    if (password.isEmpty) {
      throw ArgumentError('Password must not be empty.');
    }
    final activeSalt = salt ?? generateSalt();
    final derived = _derive(password, activeSalt, iterations);
    return 'sha256\$$iterations\$$activeSalt\$$derived';
  }

  /// Verifies a plaintext [password] against a stored `sha256$iter$salt$hash` string
  /// using constant-time byte comparison to reduce timing side-channel leaks.
  static bool verifyPassword(String password, String storedHash) {
    final parts = storedHash.split(r'$');
    if (parts.length != 4 || parts[0] != 'sha256') {
      return false;
    }
    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations <= 0) {
      return false;
    }
    final salt = parts[2];
    final expectedHex = parts[3];
    final actualHex = _derive(password, salt, iterations);
    return _constantTimeEquals(actualHex, expectedHex);
  }

  static String _derive(String password, String salt, int iterations) {
    final saltBytes = utf8.encode(salt);
    List<int> digestBytes = utf8.encode('$salt:$password');
    for (var i = 0; i < iterations; i++) {
      digestBytes = sha256.convert([...digestBytes, ...saltBytes]).bytes;
    }
    return _bytesToHex(digestBytes);
  }

  static String _bytesToHex(List<int> bytes) {
    final buffer = StringBuffer();
    for (final byte in bytes) {
      buffer.write(byte.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
