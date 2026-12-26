import 'package:flutter_test/flutter_test.dart';
import 'package:quan_ly_chi_tieu/models/user_model.dart';

void main() {
  group('UserModel emailVerified', () {
    test('defaults emailVerified to true for legacy rows without column', () {
      final user = UserModel.fromMap({
        'id': 1,
        'full_name': 'Demo',
        'email': 'demo@gmail.com',
        'password_hash': 'hash',
        'created_at': '2026-01-01',
      });

      expect(user.emailVerified, isTrue);
      expect(user.toMap()['email_verified'], 1);
    });

    test('round-trips emailVerified=false and updates via copyWith', () {
      final user = UserModel.fromMap({
        'id': 2,
        'full_name': 'New User',
        'email': 'new@example.com',
        'email_verified': 0,
        'password_hash': 'hash',
        'created_at': '2026-01-01',
      });

      expect(user.emailVerified, isFalse);
      expect(user.toMap()['email_verified'], 0);

      final verified = user.copyWith(emailVerified: true);
      expect(verified.emailVerified, isTrue);
      expect(verified.toMap()['email_verified'], 1);
    });
  });
}
