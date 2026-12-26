import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Controller quản lý giao diện Sáng / Tối (Light / Dark Mode).
///
/// Kế thừa [ChangeNotifier] để thông báo cho `MaterialApp` cập nhật ngay lập tức
/// khi người dùng gạt nút chuyển đổi trong màn hình Cài đặt.
class ThemeController extends ChangeNotifier {
  static const String _themePrefKey = 'is_dark_mode';

  bool _isDarkMode = false;

  /// Trạng thái hiện tại: `true` là Dark Mode, `false` là Light Mode.
  bool get isDarkMode => _isDarkMode;

  /// Trả về [ThemeMode] tương ứng để truyền trực tiếp vào `MaterialApp`.
  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  /// Đọc trạng thái Dark Mode đã lưu trong `SharedPreferences` khi mở app.
  Future<void> loadTheme() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    _isDarkMode = prefs.getBool(_themePrefKey) ?? false;
    notifyListeners();
  }

  /// Bật hoặc tắt Dark Mode và lưu lại vào `SharedPreferences`.
  Future<void> toggleTheme(bool value) async {
    if (_isDarkMode == value) return;

    _isDarkMode = value;
    notifyListeners();

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themePrefKey, _isDarkMode);
  }
}
