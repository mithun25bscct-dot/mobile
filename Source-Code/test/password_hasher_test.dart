import 'package:community_patrol/core/security/password_hasher.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PasswordHasher', () {
    test('never stores plaintext password and uses unique random salts', () {
      const secret = 'Patrol#2026!';
      final hash1 = PasswordHasher.hashPassword(secret, iterations: 100);
      final hash2 = PasswordHasher.hashPassword(secret, iterations: 100);

      expect(hash1.contains(secret), isFalse);
      expect(hash2.contains(secret), isFalse);
      expect(hash1, isNot(equals(hash2)));
      expect(hash1.startsWith(r'sha256$100$'), isTrue);
    });

    test('verifies matching password and rejects wrong or malformed hash', () {
      const secret = 'LeaderPass99';
      final stored = PasswordHasher.hashPassword(secret, iterations: 100);

      expect(PasswordHasher.verifyPassword(secret, stored), isTrue);
      expect(PasswordHasher.verifyPassword('WrongPass', stored), isFalse);
      expect(PasswordHasher.verifyPassword(secret, 'plaintext'), isFalse);
    });

    test('rejects empty password', () {
      expect(() => PasswordHasher.hashPassword(''), throwsArgumentError);
    });
  });
}
