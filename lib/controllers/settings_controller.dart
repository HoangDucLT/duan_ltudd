import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/translations.dart';

/// Ngôn ngữ hiển thị của ứng dụng.
enum AppLanguage {
  vi('vi'),
  en('en'),
  zh('zh'),
  ja('ja'),
  ko('ko');

  final String code;

  const AppLanguage(this.code);

  static AppLanguage fromCode(String? code) {
    return values.firstWhere(
      (AppLanguage lang) => lang.code == code,
      orElse: () => vi,
    );
  }
}

/// Mức cỡ chữ hiển thị trên toàn ứng dụng.
enum AppFontSize {
  small(0.9),
  normal(1.0),
  large(1.15);

  final double scale;

  const AppFontSize(this.scale);

  static AppFontSize fromScale(double? scale) {
    if (scale == null) return normal;
    if ((scale - small.scale).abs() < 0.01) return small;
    if ((scale - large.scale).abs() < 0.01) return large;
    return normal;
  }
}

/// Controller quản lý các tùy chọn cài đặt chung: ngôn ngữ và cỡ chữ.
///
/// Lưu trữ bền vững qua [SharedPreferences].
class SettingsController extends ChangeNotifier {
  static const String _languagePrefKey = 'app_language';
  static const String _fontScalePrefKey = 'app_font_scale';

  AppLanguage _language = AppLanguage.vi;
  AppFontSize _fontSize = AppFontSize.normal;

  /// Ngôn ngữ hiện tại.
  AppLanguage get language => _language;

  /// Mức cỡ chữ hiện tại.
  AppFontSize get fontSize => _fontSize;

  /// Hệ số phóng đại cỡ chữ truyền vào `TextScaler.linear`.
  double get fontScale => _fontSize.scale;

  /// Trả về chuỗi theo ngôn ngữ đang chọn.
  ///
  /// Các ngôn ngữ ngoài Việt/Anh được tra trong [kTranslations];
  /// nếu thiếu bản dịch thì dùng tiếng Anh.
  String tr(String vi, String en) {
    switch (_language) {
      case AppLanguage.vi:
        return vi;
      case AppLanguage.en:
        return en;
      case AppLanguage.zh:
        return kTranslations[en]?[0] ?? en;
      case AppLanguage.ja:
        return kTranslations[en]?[1] ?? en;
      case AppLanguage.ko:
        return kTranslations[en]?[2] ?? en;
    }
  }

  /// Dịch thông báo lỗi tiếng Việt do [AuthController] trả về.
  /// Thông báo không có trong bảng được giữ nguyên.
  String trMessage(String message) {
    final String? en = kErrorMessages[message];
    return en == null ? message : tr(message, en);
  }

  /// Tên của ngôn ngữ [lang], viết bằng ngôn ngữ đang chọn.
  String languageName(AppLanguage lang) {
    switch (lang) {
      case AppLanguage.vi:
        return tr('Tiếng Việt', 'Vietnamese');
      case AppLanguage.en:
        return tr('Tiếng Anh', 'English');
      case AppLanguage.zh:
        return tr('Tiếng Trung', 'Chinese');
      case AppLanguage.ja:
        return tr('Tiếng Nhật', 'Japanese');
      case AppLanguage.ko:
        return tr('Tiếng Hàn', 'Korean');
    }
  }

  /// Tải ngôn ngữ và cỡ chữ đã lưu khi khởi động ứng dụng.
  Future<void> loadSettings() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    _language = AppLanguage.fromCode(prefs.getString(_languagePrefKey));
    _fontSize = AppFontSize.fromScale(prefs.getDouble(_fontScalePrefKey));
    notifyListeners();
  }

  /// Thay đổi ngôn ngữ và lưu vào `SharedPreferences`.
  Future<void> setLanguage(AppLanguage value) async {
    if (_language == value) return;
    _language = value;
    notifyListeners();

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languagePrefKey, value.code);
  }

  /// Thay đổi cỡ chữ và lưu vào `SharedPreferences`.
  Future<void> setFontSize(AppFontSize value) async {
    if (_fontSize == value) return;
    _fontSize = value;
    notifyListeners();

    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_fontScalePrefKey, value.scale);
  }
}
