import 'package:flutter_test/flutter_test.dart';
import 'package:quan_ly_chi_tieu/services/password_hasher.dart';

void main() {
  String hex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  test('khớp vector chuẩn PBKDF2-HMAC-SHA256', () {
    final salt = 'salt'.codeUnits;
    expect(hex(PasswordHasher.derive('password', salt, 1)),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b');
    expect(hex(PasswordHasher.derive('password', salt, 2)),
        'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43');
  });

  test('mỗi lần băm có salt riêng và xác thực đúng', () {
    final a = PasswordHasher.hash('matkhau123');
    final b = PasswordHasher.hash('matkhau123');
    expect(a, isNot(b));
    expect(PasswordHasher.verify('matkhau123', a), isTrue);
    expect(PasswordHasher.verify('sai', a), isFalse);
    expect(PasswordHasher.isLegacy(a), isFalse);
  });

  test('vẫn nhận hash SHA-256 cũ để nâng cấp', () {
    const old =
        '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92';
    expect(PasswordHasher.isLegacy(old), isTrue);
    expect(PasswordHasher.needsRehash(old), isTrue);
    expect(PasswordHasher.verify('123456', old), isTrue);
    expect(PasswordHasher.verify('654321', old), isFalse);
  });

  test('đánh dấu rehash với hash PBKDF2 có số vòng cao hơn mức hiện tại', () {
    final current = PasswordHasher.hash('matkhau123');
    expect(PasswordHasher.needsRehash(current), isFalse);

    final parts = current.split(r'$');
    final highRoundHash =
        '${parts[0]}\$${PasswordHasher.iterations + 1}\$${parts[2]}\$${parts[3]}';
    expect(PasswordHasher.needsRehash(highRoundHash), isTrue);
  });
}
