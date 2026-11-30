import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

class SecurityUtils {
  static final Random _secureRandom = Random.secure();

  /// Menghasilkan token hex acak kriptografis sepanjang `byteLength * 2` karakter.
  static String generateSecureHexToken([int byteLength = 24]) {
    final bytes = Uint8List(byteLength);
    for (var i = 0; i < byteLength; i++) {
      bytes[i] = _secureRandom.nextInt(256);
    }
    final buffer = StringBuffer();
    for (final b in bytes) {
      buffer.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }

  /// Menghasilkan kode OTP 6 digit numerik (`100000` - `999999`) menggunakan `Random.secure()`.
  static String generateSixDigitOtp() {
    final value = 100000 + _secureRandom.nextInt(900000);
    return value.toString();
  }

  /// Menghitung SHA-256 hex digest dari input string.
  static String sha256Hex(String input) {
    final bytes = utf8.encode(input);
    return sha256.convert(bytes).toString();
  }

  /// Menghitung HMAC-SHA256 hex digest untuk hashing OTP dengan server pepper.
  static String hmacSha256Hex({
    required String secretPepper,
    required String message,
  }) {
    final hmac = Hmac(sha256, utf8.encode(secretPepper));
    final digest = hmac.convert(utf8.encode(message));
    return digest.toString();
  }

  /// Perbandingan dua string secara constant-time untuk mencegah timing side-channel attack
  /// pada verifikasi hash OTP dan reset token.
  static bool constantTimeEquals(String a, String b) {
    final aBytes = utf8.encode(a);
    final bBytes = utf8.encode(b);
    if (aBytes.length != bBytes.length) {
      return false;
    }
    var diff = 0;
    for (var i = 0; i < aBytes.length; i++) {
      diff |= aBytes[i] ^ bBytes[i];
    }
    return diff == 0;
  }

  /// Escape karakter spesial HTML untuk mencegah XSS pada template email server-side.
  static String escapeHtml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }
}
