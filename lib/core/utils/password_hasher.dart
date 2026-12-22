import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

/// Cryptographically secure password hashing and verification utility.
/// Never stores or compares plaintext passwords.
class PasswordHasher {
  static const int _iterations = 1000;

  /// Generates a cryptographically secure random salt encoded in hex.
  static String generateSalt([int length = 16]) {
    final rand = Random.secure();
    final bytes = List<int>.generate(length, (_) => rand.nextInt(256));
    return base64UrlEncode(bytes);
  }

  /// Hashes a password with the provided salt using multi-round key stretching.
  static String hashPassword(String password, String salt) {
    List<int> current = utf8.encode('$salt:$password');
    for (int i = 0; i < _iterations; i++) {
      current = sha256.convert(current).bytes;
    }
    return base64UrlEncode(current);
  }

  /// Verifies whether the submitted password matches the expected salt and hash.
  static bool verifyPassword(String password, String salt, String expectedHash) {
    final computedHash = hashPassword(password, salt);
    // Constant-time length and byte comparison
    if (computedHash.length != expectedHash.length) {
      return false;
    }
    int result = 0;
    for (int i = 0; i < computedHash.length; i++) {
      result |= computedHash.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
    }
    return result == 0;
  }
}
