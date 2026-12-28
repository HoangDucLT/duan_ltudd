import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// Băm mật khẩu bằng PBKDF2-HMAC-SHA256 với salt ngẫu nhiên cho từng tài khoản.
///
/// Chuỗi lưu trong DB: `pbkdf2_sha256$<số vòng>$<salt base64>$<hash base64>`.
/// Hash SHA-256 cũ (không salt) hoặc hash PBKDF2 số vòng cao cũ vẫn đăng nhập được
/// và sẽ tự động nâng cấp về số vòng hiện tại để đăng nhập nhanh hơn.
class PasswordHasher {
  static const String _prefix = 'pbkdf2_sha256';

  // Cân bằng tốc độ và bảo mật cho PBKDF2 thuần Dart chạy cục bộ trên thiết bị:
  // Trên Flutter Web, compute() vẫn chạy trên luồng JS chính nên dùng ít vòng hơn.
  // Số vòng được lưu kèm hash nên luôn tương thích ngược với hash cũ (vd: 100.000 vòng).
  static const int iterations = kIsWeb ? 5000 : 10000;

  static String hash(String password) {
    final Random random = Random.secure();
    final Uint8List salt = Uint8List.fromList(
      List<int>.generate(16, (_) => random.nextInt(256)),
    );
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

  /// Cần băm lại nếu là SHA-256 cũ hoặc hash PBKDF2 có số vòng cao hơn mức hiện tại.
  static bool needsRehash(String stored) {
    if (isLegacy(stored)) return true;
    final List<String> parts = stored.split(r'$');
    if (parts.length != 4) return false;
    final int? rounds = int.tryParse(parts[1]);
    return rounds != null && rounds > iterations;
  }

  /// Chạy trên isolate riêng để không đơ giao diện (Web vẫn chạy trên luồng chính).
  static Future<String> hashAsync(String password) => compute(hash, password);

  static Future<bool> verifyAsync(String password, String stored) =>
      compute(_verifyPair, (password, stored));

  static bool _verifyPair((String, String) args) => verify(args.$1, args.$2);

  /// Một khối PBKDF2 (32 byte).
  @visibleForTesting
  static List<int> derive(String password, List<int> salt, int rounds) {
    final Hmac hmac = Hmac(sha256, utf8.encode(password));
    final Uint8List block = Uint8List(salt.length + 4);
    block.setRange(0, salt.length, salt);
    block[salt.length + 3] = 1;

    List<int> u = hmac.convert(block).bytes;
    final Uint8List result = Uint8List.fromList(u);
    for (int i = 1; i < rounds; i++) {
      u = hmac.convert(u).bytes;
      for (int j = 0; j < result.length; j++) {
        result[j] ^= u[j];
      }
    }
    return result;
  }
}
