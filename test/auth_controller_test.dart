import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quan_ly_chi_tieu/controllers/auth_controller.dart';
import 'package:quan_ly_chi_tieu/models/user_model.dart';

void main() {

  String? savedName;
  Future<UserModel?> getProfile(int id) async => const UserModel(
    id: 1, fullName: 'An', email: 'an@example.com',
    passwordHash: '', createdAt: '2026-01-01',
  );
  Future<int> saveName(int id, String name) async {
    savedName = name;
    return 1;
  }

  setUp(() {
    savedName = null;
    SharedPreferences.setMockInitialValues({'logged_in_user_id': 1});
  });

  test('updates and trims the display name', () async {
    final controller = AuthController(getProfile: getProfile, saveDisplayName: saveName);
    await controller.checkLoginStatus();
    expect(await controller.updateDisplayName('  Bình  '), isTrue);
    expect(savedName, 'Bình');
    expect(controller.currentUser?.fullName, 'Bình');
    controller.dispose();
  });

  test('rejects empty names and missing profiles', () async {
    final controller = AuthController(getProfile: getProfile, saveDisplayName: saveName);
    expect(await controller.updateDisplayName('An'), isFalse);
    await controller.checkLoginStatus();
    expect(await controller.updateDisplayName('  '), isFalse);
    expect(savedName, isNull);
    controller.dispose();
  });

  test('changes password and reports a wrong current password', () async {
    final controller = AuthController(
      getProfile: getProfile,
      savePassword: (id, current, next) async => current == 'matkhaucu',
    );
    await controller.checkLoginStatus();
    expect(await controller.changePassword(
        currentPassword: 'matkhaucu', newPassword: 'matkhaumoi'), isTrue);
    expect(await controller.changePassword(
        currentPassword: 'sai123', newPassword: 'matkhaumoi'), isFalse);
    expect(controller.errorMessage, 'Mật khẩu hiện tại không đúng.');
    controller.dispose();
  });

  test('rejects invalid password changes before saving', () async {
    var calls = 0;
    final controller = AuthController(
      getProfile: getProfile,
      savePassword: (id, current, next) async {
        calls++;
        return true;
      },
    );
    // Chưa đăng nhập
    expect(await controller.changePassword(
        currentPassword: 'matkhaucu', newPassword: 'matkhaumoi'), isFalse);
    await controller.checkLoginStatus();
    expect(await controller.changePassword(
        currentPassword: 'matkhaucu', newPassword: '123'), isFalse);
    expect(await controller.changePassword(
        currentPassword: 'matkhaucu', newPassword: 'matkhaucu'), isFalse);
    expect(calls, 0);
    controller.dispose();
  });
}

