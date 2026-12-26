import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../services/database_helper.dart';

/// Controller xử lý nghiệp vụ Xác thực (Đăng ký, Đăng nhập, Đăng xuất, Auto-login).
///
/// Phối hợp giữa [DatabaseHelper] (SQLite) và [SharedPreferences] (lưu phiên đăng nhập).
class AuthController extends ChangeNotifier {
  static const String _sessionUserIdKey = 'logged_in_user_id';

  AuthController({
    Future<UserModel?> Function(int)? getProfile,
    Future<int> Function(int, String)? saveDisplayName,
    Future<bool> Function(int, String, String)? savePassword,
  }) : _getProfile = getProfile ?? DatabaseHelper.instance.getUserById,
       _savePassword = savePassword ?? DatabaseHelper.instance.changePassword,
       _saveDisplayName = saveDisplayName ?? DatabaseHelper.instance.updateDisplayName;

  final DatabaseHelper _dbHelper = DatabaseHelper.instance;
  final Future<UserModel?> Function(int) _getProfile;
  final Future<int> Function(int, String) _saveDisplayName;
  final Future<bool> Function(int, String, String) _savePassword;

  UserModel? _currentUser;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  /// Người dùng đang đăng nhập (`null` nếu chưa đăng nhập).
  UserModel? get currentUser => _currentUser;

  /// Đang thực hiện tác vụ bất đồng bộ (đăng nhập / đăng ký) hay không.
  bool get isLoading => _isLoading;

  /// Đã hoàn tất bước kiểm tra phiên đăng nhập khi khởi động app chưa.
  bool get isInitialized => _isInitialized;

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

  /// Đăng ký tài khoản mới và tự động đăng nhập sau khi thành công.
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
      final UserModel createdUser = await _dbHelper.registerUser(
        fullName: fullName,
        email: email,
        password: password,
      );

      _currentUser = createdUser;
      await _saveSession(createdUser.id);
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
      await _saveSession(user.id);
      return true;
    } catch (e, stackTrace) {
      _errorMessage = 'Đăng nhập thất bại: $e';
      debugPrint('Lỗi đăng nhập: $e\n$stackTrace');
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
