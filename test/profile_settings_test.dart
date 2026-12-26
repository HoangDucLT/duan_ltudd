import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quan_ly_chi_tieu/controllers/auth_controller.dart';
import 'package:quan_ly_chi_tieu/controllers/settings_controller.dart';
import 'package:quan_ly_chi_tieu/models/user_model.dart';

void main() {
  const user = UserModel(id: 1, fullName: 'An', email: 'an@example.com',
      passwordHash: '', createdAt: '2026-01-01',
      birthDate: '2000-01-01', phone: '0123', job: 'Designer');

  test('profile fields round trip and default for older rows', () {
    final restored = UserModel.fromMap(user.toMap());
    expect(restored.birthDate, user.birthDate);
    expect(restored.phone, user.phone);
    expect(restored.job, user.job);
    expect(restored.copyWith(phone: '0456').phone, '0456');
    final legacy = user.toMap()
      ..remove('birth_date')..remove('phone')..remove('job');
    final old = UserModel.fromMap(legacy);
    expect([old.birthDate, old.phone, old.job], ['', '', '']);
  });

  test('profile update saves trimmed values', () async {
    SharedPreferences.setMockInitialValues({'logged_in_user_id': 1});
    Map<String, String>? saved;
    final controller = AuthController(
      getProfile: (_) async => user,
      saveProfile: (id, {required fullName, required birthDate,
          required phone, required job}) async {
        saved = {'name': fullName, 'birth': birthDate, 'phone': phone, 'job': job};
        return 1;
      },
    );
    await controller.checkLoginStatus();
    expect(await controller.updateProfile(fullName: ' Bình ', birthDate: ' 2001-01-01 ',
      phone: ' 456 ', job: ' Engineer '), isTrue);
    expect(saved, {'name': 'Bình', 'birth': '2001-01-01', 'phone': '456', 'job': 'Engineer'});
    expect(controller.currentUser?.job, 'Engineer');
    controller.dispose();
  });

  test('settings persist and restore language and font size', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = SettingsController();
    await settings.setLanguage(AppLanguage.ja);
    await settings.setFontSize(AppFontSize.large);
    final restored = SettingsController();
    await restored.loadSettings();
    expect(restored.language, AppLanguage.ja);
    expect(restored.fontScale, 1.15);
    expect(restored.tr('Cài đặt', 'Settings'), '設定');
    expect(restored.tr('Khác', 'Unknown'), 'Unknown');
    settings.dispose();
    restored.dispose();
  });

  test('rememberLogin disables auto-login and clears saved session', () async {
    SharedPreferences.setMockInitialValues({
      'logged_in_user_id': 1,
      'remember_login': false,
    });
    final controller = AuthController(getProfile: (_) async => user);
    await controller.checkLoginStatus();
    expect(controller.rememberLogin, isFalse);
    expect(controller.currentUser, isNull);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('logged_in_user_id'), isNull);

    await controller.setRememberLogin(true);
    expect(controller.rememberLogin, isTrue);
    expect(prefs.getBool('remember_login'), isTrue);
    controller.dispose();
  });
}
