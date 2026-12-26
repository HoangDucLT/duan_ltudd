import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:quan_ly_chi_tieu/controllers/auth_controller.dart';
import 'package:quan_ly_chi_tieu/models/user_model.dart';
import 'package:quan_ly_chi_tieu/services/email_service.dart';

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

  group('Email verification & 2-step password reset', () {
    test('register sends verification email and holds login until verified', () async {
      bool verified = false;
      String? issuedCode;
      final controller = AuthController(
        emailService: EmailService(serviceId: '', templateId: '', publicKey: ''),
        registerUser: ({
          required fullName,
          required email,
          required password,
          bool emailVerified = false,
        }) async {
          verified = emailVerified;
          return UserModel(
            id: 10,
            fullName: fullName,
            email: email,
            emailVerified: emailVerified,
            passwordHash: 'h',
            createdAt: '2026-12-26',
          );
        },
        createEmailToken: ({required email, required purpose}) async {
          issuedCode = '123456';
          return issuedCode!;
        },
        verifyEmailToken: ({required email, required code, required purpose}) async =>
            purpose == 'verify_email' && code == issuedCode,
        markEmailVerified: (email) async {
          verified = true;
          return true;
        },
        getUserByEmail: (email) async => UserModel(
          id: 10,
          fullName: 'Lan',
          email: email,
          emailVerified: verified,
          passwordHash: 'h',
          createdAt: '2026-12-26',
        ),
      );

      expect(
        await controller.register(
          fullName: 'Lan',
          email: 'lan@example.com',
          password: 'password1',
        ),
        isTrue,
      );
      expect(controller.currentUser, isNull);
      expect(controller.pendingVerificationEmail, 'lan@example.com');
      expect(controller.lastEmailSendResult?.isSimulated, isTrue);
      expect(controller.lastEmailSendResult?.code, '123456');

      expect(
        await controller.verifyEmailWithCode(
          email: 'lan@example.com',
          code: '000000',
        ),
        isFalse,
      );
      expect(controller.currentUser, isNull);

      expect(
        await controller.verifyEmailWithCode(
          email: 'lan@example.com',
          code: '123456',
        ),
        isTrue,
      );
      expect(verified, isTrue);
      expect(controller.currentUser?.emailVerified, isTrue);
      expect(controller.pendingVerificationEmail, isNull);
      controller.dispose();
    });

    test('login blocks unverified account and sets pendingVerificationEmail', () async {
      final controller = AuthController(
        loginUser: ({required email, required password}) async => const UserModel(
          id: 11,
          fullName: 'Minh',
          email: 'minh@example.com',
          emailVerified: false,
          passwordHash: 'h',
          createdAt: '2026-12-26',
        ),
      );

      expect(
        await controller.login(email: 'minh@example.com', password: 'secret'),
        isFalse,
      );
      expect(controller.currentUser, isNull);
      expect(controller.pendingVerificationEmail, 'minh@example.com');
      controller.dispose();
    });

    test('requestPasswordReset & confirmPasswordReset enforce email and token', () async {
      String? resetTo;
      final controller = AuthController(
        emailService: EmailService(serviceId: '', templateId: '', publicKey: ''),
        getUserByEmail: (email) async => email == 'an@example.com'
            ? const UserModel(
                id: 1,
                fullName: 'An',
                email: 'an@example.com',
                passwordHash: 'h',
                createdAt: '2026-12-26',
              )
            : null,
        createEmailToken: ({required email, required purpose}) async => '654321',
        verifyEmailToken: ({required email, required code, required purpose}) async =>
            purpose == 'reset_password' && code == '654321',
        resetPassword: (email, newPassword) async {
          resetTo = newPassword;
          return true;
        },
        markEmailVerified: (_) async => true,
      );

      expect(await controller.requestPasswordReset('missing@example.com'), isNull);
      expect(controller.errorMessage, isNotEmpty);

      final sent = await controller.requestPasswordReset('an@example.com');
      expect(sent?.success, isTrue);
      expect(sent?.code, '654321');

      expect(
        await controller.confirmPasswordReset(
          email: 'an@example.com',
          code: '999999',
          newPassword: 'newpassword',
        ),
        isFalse,
      );
      expect(resetTo, isNull);

      expect(
        await controller.confirmPasswordReset(
          email: 'an@example.com',
          code: '654321',
          newPassword: 'newpassword',
        ),
        isTrue,
      );
      expect(resetTo, 'newpassword');
      controller.dispose();
    });
  });
}

