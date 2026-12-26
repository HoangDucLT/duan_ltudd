import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../services/database_helper.dart';

/// Controller xử lý nghiệp vụ Xác thực (Đăng ký, Đăng nhập, Đăng xuất, Auto-login).
///
/// Phối hợp giữa [DatabaseHelper] (SQLite) và [SharedPreferences] (lưu phiên đăng nhập).
class AuthController extends ChangeNotifier {
  static const String _sessionUserIdKey = 'logged_in_user_id';
  static const String _rememberLoginKey = 'remember_login';

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  UserModel? _currentUser;
  bool _isLoading = false;
  bool _isInitialized = false;
  bool _rememberLogin = true;
  String? _errorMessage;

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

  /// Kiểm tra người dùng đã đăng nhập hay chưa.
  bool get isLoggedIn => _currentUser != null;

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
        final UserModel? user = await _dbHelper.getUserById(savedUserId);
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

  /// Bật hoặc tắt tùy chọn ghi nhớ đăng nhập và lưu vào `SharedPreferences`.
  Future<void> setRememberLogin(bool value) async {
    if (_rememberLogin == value) return;
    _rememberLogin = value;
    notifyListeners();

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberLoginKey, value);

    if (value) {
      await _saveSession(_currentUser?.id);
    } else {
      await prefs.remove(_sessionUserIdKey);
    }
  }

  /// Đăng ký tài khoản mới (không tự động đăng nhập).
  ///
  /// Trả về `true` nếu thành công, `false` nếu thất bại (xem [errorMessage]).
  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      await _dbHelper.registerUser(
        fullName: fullName,
        email: email,
        password: password,
      );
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

  /// Đăng nhập với email và mật khẩu.
  ///
  /// Trả về `true` nếu đúng thông tin, `false` nếu sai (xem [errorMessage]).
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      final UserModel? user = await _dbHelper.loginUser(
        email: email,
        password: password,
      );

      if (user == null) {
        _errorMessage = 'Email hoặc mật khẩu không chính xác.';
        return false;
      }

      _currentUser = user;
      if (_rememberLogin) {
        await _saveSession(user.id);
      } else {
        final SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.remove(_sessionUserIdKey);
      }
      return true;
    } catch (e, stackTrace) {
      _errorMessage = 'Đăng nhập thất bại: $e';
      debugPrint('Lỗi đăng nhập: $e\n$stackTrace');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Đặt lại mật khẩu theo email (luồng Quên mật khẩu trên DB cục bộ).
  Future<bool> resetPassword({
    required String email,
    required String newPassword,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    try {
      final bool updated = await _dbHelper.resetPasswordByEmail(
        email: email,
        newPassword: newPassword,
      );
      if (!updated) {
        _errorMessage = 'Không tìm thấy tài khoản với email này.';
      }
      return updated;
    } catch (e, stackTrace) {
      _errorMessage = 'Đặt lại mật khẩu thất bại: $e';
      debugPrint('Lỗi đặt lại mật khẩu: $e\n$stackTrace');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// Cập nhật thông tin hồ sơ của người dùng đang đăng nhập.
  Future<bool> updateProfile({
    required String fullName,
    required String email,
    required String birthDate,
    required String phone,
    required String job,
  }) async {
    final UserModel? user = _currentUser;
    if (user == null) return false;
    _errorMessage = null;

    try {
      final String newEmail = DatabaseHelper.normalizeEmail(email);
      if (newEmail != user.email && await _dbHelper.isEmailExists(newEmail)) {
        _errorMessage = 'Email này đã được đăng ký. Vui lòng dùng email khác.';
        return false;
      }

      final UserModel updated = user.copyWith(
        fullName: fullName.trim(),
        email: newEmail,
        birthDate: birthDate,
        phone: phone.trim(),
        job: job.trim(),
      );
      if (await _dbHelper.updateUser(updated) == 0) {
        _errorMessage = 'Không tìm thấy tài khoản để cập nhật.';
        return false;
      }

      _currentUser = updated;
      notifyListeners();
      return true;
    } catch (e, stackTrace) {
      _errorMessage = 'Cập nhật hồ sơ thất bại: $e';
      debugPrint('Lỗi cập nhật hồ sơ: $e\n$stackTrace');
      return false;
    }
  }

  /// Đăng xuất người dùng hiện tại và xóa phiên trong `SharedPreferences`.
  Future<void> logout() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionUserIdKey);

    _currentUser = null;
    _errorMessage = null;
    notifyListeners();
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
