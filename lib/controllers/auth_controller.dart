import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../services/database_helper.dart';
import '../services/email_service.dart';

/// Controller xử lý nghiệp vụ Xác thực (Đăng ký, Đăng nhập, Đăng xuất, Auto-login).
///
/// Phối hợp giữa [DatabaseHelper] (SQLite) và [SharedPreferences] (lưu phiên đăng nhập).
typedef SaveProfile = Future<int> Function(int userId, {
  required String fullName,
  required String birthDate,
  required String phone,
  required String job,
});

typedef RegisterUserFn = Future<UserModel> Function({
  required String fullName,
  String username,
  required String email,
  required String password,
  bool emailVerified,
});

typedef LoginUserFn = Future<UserModel?> Function({
  required String email,
  required String password,
});

typedef CreateEmailTokenFn = Future<String> Function({
  required String email,
  required String purpose,
});

typedef VerifyEmailTokenFn = Future<bool> Function({
  required String email,
  required String code,
  required String purpose,
});

class AuthController extends ChangeNotifier {
  static const String _sessionUserIdKey = 'logged_in_user_id';
  static const String _rememberLoginKey = 'remember_login';

  AuthController({
    Future<UserModel?> Function(int)? getProfile,
    Future<int> Function(int, String)? saveDisplayName,
    SaveProfile? saveProfile,
    Future<bool> Function(int, String, String)? savePassword,
    EmailService? emailService,
    RegisterUserFn? registerUser,
    LoginUserFn? loginUser,
    Future<UserModel?> Function(String)? getUserByEmail,
    Future<UserModel?> Function(String)? getUserByIdentifier,
    CreateEmailTokenFn? createEmailToken,
    VerifyEmailTokenFn? verifyEmailToken,
    Future<bool> Function(String)? markEmailVerified,
    Future<bool> Function(String, String)? resetPassword,
  }) : _getProfile = getProfile ?? DatabaseHelper.instance.getUserById,
       _saveProfile = saveProfile ?? DatabaseHelper.instance.updateProfile,
       _savePassword = savePassword ?? DatabaseHelper.instance.changePassword,
       _saveDisplayName = saveDisplayName ?? DatabaseHelper.instance.updateDisplayName,
       _emailService = emailService ?? EmailService(),
       _registerUser = registerUser ?? DatabaseHelper.instance.registerUser,
       _loginUser = loginUser ?? DatabaseHelper.instance.loginUser,
       _getUserByEmail = getUserByEmail ?? DatabaseHelper.instance.getUserByEmail,
       _getUserByIdentifier = getUserByIdentifier ??
           getUserByEmail ??
           DatabaseHelper.instance.getUserByIdentifier,
       _createEmailToken = createEmailToken ?? DatabaseHelper.instance.createEmailToken,
       _verifyEmailToken = verifyEmailToken ?? DatabaseHelper.instance.verifyAndConsumeEmailToken,
       _markEmailVerified = markEmailVerified ?? DatabaseHelper.instance.markEmailVerified,
       _resetPassword = resetPassword ?? DatabaseHelper.instance.resetPasswordByEmail;

  final SaveProfile _saveProfile;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Future<UserModel?> Function(int) _getProfile;
  final Future<int> Function(int, String) _saveDisplayName;
  final Future<bool> Function(int, String, String) _savePassword;
  final EmailService _emailService;
  final RegisterUserFn _registerUser;
  final LoginUserFn _loginUser;
  final Future<UserModel?> Function(String) _getUserByEmail;
  final Future<UserModel?> Function(String) _getUserByIdentifier;
  final CreateEmailTokenFn _createEmailToken;
  final VerifyEmailTokenFn _verifyEmailToken;
  final Future<bool> Function(String) _markEmailVerified;
  final Future<bool> Function(String, String) _resetPassword;

  UserModel? _currentUser;
  bool _isLoading = false;
  bool _isInitialized = false;
  bool _rememberLogin = true;
  bool _isGoogleInitialized = false;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _googleAuthSub;
  String? _errorMessage;
  String? _pendingVerificationEmail;
  EmailSendResult? _lastEmailSendResult;

  /// Người dùng đang đăng nhập (`null` nếu chưa đăng nhập).
  UserModel? get currentUser => _currentUser;

  /// Đang thực hiện tác vụ bất đồng bộ (đăng nhập / đăng ký) hay không.
  bool get isLoading => _isLoading;

  /// Đã hoàn tất bước kiểm tra phiên đăng nhập khi khởi động app chưa.
  bool get isInitialized => _isInitialized;

  /// Có ghi nhớ phiên đăng nhập khi mở lại ứng dụng hay không.
  bool get rememberLogin => _rememberLogin;

  /// Thông báo lỗi gần nhất để hiển thị lên UI.
  String? get errorMessage => _errorMessage;

  /// Email đang chờ xác nhận sau khi đăng ký hoặc đăng nhập chưa xác thực.
  String? get pendingVerificationEmail => _pendingVerificationEmail;

  /// Kết quả gửi email gần nhất (dùng để hiển thị thông báo hoặc mã mô phỏng).
  EmailSendResult? get lastEmailSendResult => _lastEmailSendResult;

  /// Kiểm tra người dùng đã đăng nhập hay chưa.
  bool get isLoggedIn => _currentUser != null;

  /// Google Sign-In đã khởi tạo xong chưa (cần thiết cho nút `renderButton` trên Web).
  bool get isGoogleReady => _isGoogleInitialized;

  /// Xóa thông báo lỗi cũ.
  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Kiểm tra phiên đăng nhập đã lưu trong `SharedPreferences` (Auto-login).
  ///
  /// Nên gọi một lần khi khởi tạo [AuthController] trong `main.dart`.
  Future<void> checkLoginStatus() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      _rememberLogin = prefs.getBool(_rememberLoginKey) ?? true;

      if (!_rememberLogin) {
        await prefs.remove(_sessionUserIdKey);
        return;
      }

      final int? savedUserId = prefs.getInt(_sessionUserIdKey);

      if (savedUserId != null) {
        final UserModel? user = await _getProfile(savedUserId);
        if (user != null) {
          _currentUser = user;
        } else {
          // Nếu ID cũ không còn tồn tại trong DB thì xóa phiên cũ cho sạch
          await prefs.remove(_sessionUserIdKey);
        }
      }
    } catch (e) {
      debugPrint('Lỗi kiểm tra phiên đăng nhập: $e');
    } finally {
      _isInitialized = true;
      notifyListeners();
    }
  }

  /// Đăng ký tài khoản mới và gửi email xác nhận đến hòm thư.
  ///
  /// Trả về `true` nếu tạo tài khoản thành công (chưa tự đăng nhập cho tới khi xác nhận email).
  Future<bool> register({
    required String fullName,
    String username = '',
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    _lastEmailSendResult = null;

    try {
      final UserModel createdUser = await _registerUser(
        fullName: fullName,
        username: username,
        email: email,
        password: password,
        emailVerified: false,
      );

      _pendingVerificationEmail = createdUser.email;
      final String code = await _createEmailToken(
        email: createdUser.email,
        purpose: 'verify_email',
      );
      _lastEmailSendResult = await _emailService.sendVerificationEmail(
        email: createdUser.email,
        fullName: createdUser.fullName,
        code: code,
      );
      if (_lastEmailSendResult?.success == false) {
        _errorMessage = _lastEmailSendResult?.errorMessage ??
            'Không thể gửi email xác nhận.';
      }
      return true;
    } on StateError catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e, stackTrace) {
      _errorMessage = 'Đăng ký thất bại: $e';
      debugPrint('Lỗi đăng ký: $e\n$stackTrace');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Gửi lại email xác nhận cho tài khoản chưa kích hoạt.
  Future<EmailSendResult?> resendVerificationEmail(String email) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final UserModel? user = await _getUserByIdentifier(email);
      if (user == null) {
        _errorMessage = 'Không tìm thấy tài khoản nào với email này.';
        return null;
      }
      final String code = await _createEmailToken(
        email: user.email,
        purpose: 'verify_email',
      );
      final EmailSendResult result = await _emailService.sendVerificationEmail(
        email: user.email,
        fullName: user.fullName,
        code: code,
      );
      _lastEmailSendResult = result;
      if (!result.success) {
        _errorMessage = result.errorMessage ?? 'Không thể gửi email xác nhận.';
      }
      return result;
    } catch (e, stackTrace) {
      _errorMessage = 'Không thể gửi email xác nhận. Vui lòng thử lại.';
      debugPrint('Lỗi gửi lại email xác nhận: $e\n$stackTrace');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Xác nhận email bằng mã từ hòm thư / liên kết và đăng nhập vào ứng dụng.
  Future<bool> verifyEmailWithCode({
    required String email,
    required String code,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final bool valid = await _verifyEmailToken(
        email: email,
        code: code,
        purpose: 'verify_email',
      );
      if (!valid) {
        _errorMessage = 'Mã xác nhận không đúng hoặc đã hết hạn.';
        return false;
      }
      await _markEmailVerified(email);
      final UserModel? user = await _getUserByEmail(email);
      if (user == null) {
        _errorMessage = 'Không tìm thấy tài khoản nào với email này.';
        return false;
      }
      _currentUser = user.copyWith(emailVerified: true);
      _pendingVerificationEmail = null;
      _lastEmailSendResult = null;
      await _syncSessionForRememberLogin(user.id);
      return true;
    } catch (e, stackTrace) {
      _errorMessage = 'Không thể xác nhận email. Vui lòng thử lại.';
      debugPrint('Lỗi xác nhận email: $e\n$stackTrace');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Đăng nhập với email và mật khẩu.
  ///
  /// Trả về `true` nếu đúng thông tin, `false` nếu sai hoặc chưa xác nhận email.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    _pendingVerificationEmail = null;

    try {
      final UserModel? user = await _loginUser(
        email: email,
        password: password,
      );

      if (user == null) {
        _errorMessage = 'Email/tên đăng nhập hoặc mật khẩu chưa đúng.';
        return false;
      }

      if (!user.emailVerified) {
        _pendingVerificationEmail = user.email;
        _errorMessage =
            'Email chưa được xác nhận. Vui lòng kiểm tra hòm thư để xác nhận tài khoản.';
        return false;
      }

      _currentUser = user;
      await _syncSessionForRememberLogin(user.id);
      return true;
    } catch (e, stackTrace) {
      _errorMessage = 'Đăng nhập thất bại: $e';
      debugPrint('Lỗi đăng nhập: $e\n$stackTrace');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required String birthDate,
    required String phone,
    required String job,
  }) async {
    final user = _currentUser;
    final name = fullName.trim();
    if (user?.id == null || name.isEmpty || _isLoading) return false;
    _errorMessage = null;
    _setLoading(true);
    try {
      final count = await _saveProfile(user!.id!,
        fullName: name, birthDate: birthDate.trim(),
        phone: phone.trim(), job: job.trim());
      if (count == 0 || _currentUser?.id != user.id) {
        _errorMessage = 'Không cập nhật được hồ sơ.';
        return false;
      }
      _currentUser = user.copyWith(fullName: name, birthDate: birthDate.trim(),
        phone: phone.trim(), job: job.trim());
      return true;
    } catch (_) {
      _errorMessage = 'Không cập nhật được hồ sơ.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  Future<bool> updateDisplayName(String name) async {
    final user = _currentUser;
    final trimmed = name.trim();
    if (user?.id == null || trimmed.isEmpty || _isLoading) return false;
    _errorMessage = null;
    _setLoading(true);
    try {
      final count = await _saveDisplayName(user!.id!, trimmed);
      if (count == 0 || _currentUser?.id != user.id) {
        _errorMessage = 'Không cập nhật được hồ sơ.';
        return false;
      }
      _currentUser = user.copyWith(fullName: trimmed);
      return true;
    } catch (_) {
      _errorMessage = 'Không cập nhật được hồ sơ.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Đổi mật khẩu sau khi xác thực mật khẩu hiện tại (xem [errorMessage]).
  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final int? userId = _currentUser?.id;
    if (userId == null || _isLoading) return false;
    _errorMessage = null;
    if (newPassword.length < 6) {
      _errorMessage = 'Mật khẩu mới phải có ít nhất 6 ký tự.';
      return false;
    }
    if (newPassword == currentPassword) {
      _errorMessage = 'Mật khẩu mới phải khác mật khẩu hiện tại.';
      return false;
    }
    _setLoading(true);
    try {
      if (!await _savePassword(userId, currentPassword, newPassword)) {
        _errorMessage = 'Mật khẩu hiện tại không đúng.';
        return false;
      }
      return true;
    } catch (e) {
      debugPrint('Lỗi đổi mật khẩu: $e');
      _errorMessage = 'Không đổi được mật khẩu.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Bước 1 Quên mật khẩu: gửi liên kết/mã tới email của tài khoản.
  ///
  /// Tài khoản không tồn tại vẫn trả về thành công giả, để không lộ
  /// email hoặc tên đăng nhập nào đã được đăng ký.
  Future<EmailSendResult?> requestPasswordReset(String email) async {
    _errorMessage = null;
    _lastEmailSendResult = null;
    _setLoading(true);
    try {
      final UserModel? user = await _getUserByIdentifier(email);
      if (user == null) {
        return const EmailSendResult(success: true);
      }
      final String code = await _createEmailToken(
        email: user.email,
        purpose: 'reset_password',
      );
      final EmailSendResult result = await _emailService.sendPasswordResetEmail(
        email: user.email,
        fullName: user.fullName,
        code: code,
      );
      _lastEmailSendResult = result;
      if (!result.success) {
        _errorMessage =
            result.errorMessage ?? 'Không thể gửi email khôi phục mật khẩu.';
        return null;
      }
      return result;
    } catch (e, stackTrace) {
      _errorMessage = 'Không thể gửi email khôi phục mật khẩu.';
      debugPrint('Lỗi gửi email khôi phục: $e\n$stackTrace');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Bước 2 Quên mật khẩu: xác thực mã khôi phục và đặt mật khẩu mới.
  Future<bool> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    _errorMessage = null;
    if (newPassword.length < 6) {
      _errorMessage = 'Mật khẩu mới phải có ít nhất 6 ký tự.';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    try {
      // [email] có thể là tên đăng nhập: mã được lưu theo email thật của tài khoản
      final UserModel? user = await _getUserByIdentifier(email);
      if (user == null ||
          !await _verifyEmailToken(
            email: user.email,
            code: code,
            purpose: 'reset_password',
          )) {
        _errorMessage = 'Mã khôi phục không đúng hoặc đã hết hạn.';
        return false;
      }
      final bool updated = await _resetPassword(user.email, newPassword);
      if (!updated) {
        _errorMessage = 'Không tìm thấy tài khoản nào với email này.';
        return false;
      }
      await _markEmailVerified(user.email);
      _lastEmailSendResult = null;
      return true;
    } catch (e, stackTrace) {
      _errorMessage = 'Không thể đặt lại mật khẩu. Vui lòng thử lại.';
      debugPrint('Lỗi đặt lại mật khẩu: $e\n$stackTrace');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Đặt lại mật khẩu theo email (giữ tương thích nội bộ nếu cần gọi trực tiếp).
  Future<bool> resetPasswordByEmail({
    required String email,
    required String newPassword,
  }) async {
    _errorMessage = null;
    if (newPassword.length < 6) {
      _errorMessage = 'Mật khẩu mới phải có ít nhất 6 ký tự.';
      notifyListeners();
      return false;
    }

    _setLoading(true);
    try {
      final bool updated = await _resetPassword(
        email,
        newPassword,
      );
      if (!updated) {
        _errorMessage = 'Không tìm thấy tài khoản nào với email này.';
        return false;
      }
      return true;
    } catch (e, stackTrace) {
      _errorMessage = 'Không thể đặt lại mật khẩu. Vui lòng thử lại.';
      debugPrint('Lỗi đặt lại mật khẩu: $e\n$stackTrace');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Khởi tạo Google Sign-In một lần và lắng nghe sự kiện đăng nhập (phục vụ cả Web `renderButton`).
  Future<void> ensureGoogleInitialized() async {
    if (_isGoogleInitialized) return;
    try {
      await GoogleSignIn.instance.initialize();
      _isGoogleInitialized = true;
      _googleAuthSub ??= GoogleSignIn.instance.authenticationEvents.listen(
        (GoogleSignInAuthenticationEvent event) {
          if (event is GoogleSignInAuthenticationEventSignIn) {
            _completeGoogleSignIn(event.user);
          }
        },
        onError: (Object error) {
          if (error is GoogleSignInException &&
              error.code == GoogleSignInExceptionCode.canceled) {
            return;
          }
          _errorMessage = 'Đăng nhập Google thất bại: $error';
          notifyListeners();
        },
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Lỗi khởi tạo Google Sign-In: $e');
    }
  }

  Future<bool>? _pendingGoogleSignIn;

  /// `authenticate()` và `authenticationEvents` có thể cùng báo một lần đăng nhập,
  /// nên hai lời gọi đồng thời dùng chung một kết quả (tránh chèn trùng email).
  Future<bool> _completeGoogleSignIn(GoogleSignInAccount googleAccount) {
    return _pendingGoogleSignIn ??=
        _saveGoogleAccount(googleAccount).whenComplete(() {
      _pendingGoogleSignIn = null;
    });
  }

  /// Hoàn tất đăng nhập vào SQLite sau khi Google trả về [googleAccount].
  Future<bool> _saveGoogleAccount(GoogleSignInAccount googleAccount) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final String displayName =
          (googleAccount.displayName?.trim().isNotEmpty == true)
              ? googleAccount.displayName!.trim()
              : googleAccount.email.split('@').first;

      final UserModel user = await _dbHelper.loginOrRegisterWithGoogle(
        email: googleAccount.email,
        fullName: displayName,
      );

      _currentUser = user;
      await _syncSessionForRememberLogin(user.id);
      return true;
    } catch (e, stackTrace) {
      _errorMessage = 'Không thể lưu tài khoản Google: $e';
      debugPrint('Lỗi lưu tài khoản Google: $e\n$stackTrace');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Đăng nhập bằng tài khoản Google thật thông qua `google_sign_in`.
  Future<bool> loginWithGoogle() async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await ensureGoogleInitialized();

      if (GoogleSignIn.instance.supportsAuthenticate()) {
        final GoogleSignInAccount account =
            await GoogleSignIn.instance.authenticate();
        return await _completeGoogleSignIn(account);
      }

      // Trên Web, dùng `attemptLightweightAuthentication` hoặc nút `renderButton`
      final Future<GoogleSignInAccount?>? attempt =
          GoogleSignIn.instance.attemptLightweightAuthentication();
      final GoogleSignInAccount? account =
          attempt == null ? null : await attempt;

      if (account == null) {
        return false;
      }
      return await _completeGoogleSignIn(account);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        // Người dùng chủ động đóng hộp thoại chọn tài khoản Google
        _errorMessage = null;
        return false;
      }
      _errorMessage =
          'Đăng nhập Google thất bại (${e.code.name}). Hãy kiểm tra cấu hình OAuth Client ID / SHA-1.';
      debugPrint('GoogleSignInException: ${e.code} - ${e.description}');
      return false;
    } catch (e, stackTrace) {
      _errorMessage = 'Không thể đăng nhập bằng Google: $e';
      debugPrint('Lỗi đăng nhập Google: $e\n$stackTrace');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  @override
  void dispose() {
    _googleAuthSub?.cancel();
    super.dispose();
  }

  /// Đăng xuất người dùng hiện tại và xóa phiên trong `SharedPreferences`.
  Future<void> logout() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionUserIdKey);

    if (_isGoogleInitialized) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (e) {
        debugPrint('Lỗi đăng xuất Google: $e');
      }
    }

    _currentUser = null;
    _errorMessage = null;
    notifyListeners();
  }

  /// Bật hoặc tắt tùy chọn ghi nhớ đăng nhập và lưu vào `SharedPreferences`.
  Future<void> setRememberLogin(bool value) async {
    if (_rememberLogin == value) return;
    _rememberLogin = value;
    notifyListeners();

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberLoginKey, value);
    await _syncSessionForRememberLogin(_currentUser?.id, prefs: prefs);
  }

  /// Đồng bộ phiên lưu trữ theo tùy chọn [_rememberLogin].
  Future<void> _syncSessionForRememberLogin(
    int? userId, {
    SharedPreferences? prefs,
  }) async {
    if (_rememberLogin) {
      await _saveSession(userId);
    } else {
      final SharedPreferences store =
          prefs ?? await SharedPreferences.getInstance();
      await store.remove(_sessionUserIdKey);
    }
  }

  /// Lưu ID người dùng đang đăng nhập vào `SharedPreferences`.
  Future<void> _saveSession(int? userId) async {
    if (userId == null) return;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_sessionUserIdKey, userId);
  }

  /// Cập nhật cờ loading và thông báo cho giao diện.
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
