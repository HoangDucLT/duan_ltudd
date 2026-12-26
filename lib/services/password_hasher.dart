import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// Băm mật khẩu bằng PBKDF2-HMAC-SHA256 với salt ngẫu nhiên cho từng tài khoản.
///
/// Chuỗi lưu trong DB: `pbkdf2_sha256$<số vòng>$<salt base64>$<hash base64>`.
/// Hash SHA-256 cũ (không salt) vẫn đăng nhập được và được nâng cấp sau đó.
class PasswordHasher {
  static const String _prefix = 'pbkdf2_sha256';

  // Thấp hơn mức OWASP (600.000) vì PBKDF2 viết bằng Dart chạy chậm trên máy yếu.
  // Số vòng được lưu kèm hash nên có thể tăng sau.
  static const int iterations = 100000;

  static String hash(String password) {
    final Random random = Random.secure();
    final List<int> salt = List<int>.generate(16, (_) => random.nextInt(256));
    final List<int> key = derive(password, salt, iterations);
    return '$_prefix\$$iterations\$${base64Encode(salt)}\$${base64Encode(key)}';
  }

  static bool verify(String password, String stored) {
    if (isLegacy(stored)) {
      return sha256.convert(utf8.encode(password)).toString() == stored;
    }
    final List<String> parts = stored.split(r'$');
    if (parts.length != 4) return false;
    final int? rounds = int.tryParse(parts[1]);
    if (rounds == null || rounds <= 0) return false;

    final List<int> expected = base64Decode(parts[3]);
    final List<int> actual = derive(password, base64Decode(parts[2]), rounds);
    if (expected.length != actual.length) return false;
    int diff = 0;
    for (int i = 0; i < actual.length; i++) {
      diff |= actual[i] ^ expected[i];
    }
    return diff == 0;
  }

  static bool isLegacy(String stored) => !stored.startsWith('$_prefix\$');

  /// Chạy trên isolate riêng để không đơ giao diện (Web vẫn chạy trên luồng chính).
  static Future<String> hashAsync(String password) => compute(hash, password);

  static Future<bool> verifyAsync(String password, String stored) =>
      compute(_verifyPair, (password, stored));

  static bool _verifyPair((String, String) args) => verify(args.$1, args.$2);

  /// Một khối PBKDF2 (32 byte).
  @visibleForTesting
  static List<int> derive(String password, List<int> salt, int rounds) {
    final Hmac hmac = Hmac(sha256, utf8.encode(password));
    List<int> u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final List<int> result = List<int>.of(u);
    for (int i = 1; i < rounds; i++) {
      u = hmac.convert(u).bytes;
      for (int j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }
    return result;
  }
}
