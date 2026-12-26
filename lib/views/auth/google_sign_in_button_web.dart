import 'package:flutter/material.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

/// Trên nền tảng Web, `google_sign_in` yêu cầu dùng nút chính thức từ `renderButton()`
/// để mở cửa sổ chọn tài khoản Google thật.
Widget? buildWebGoogleSignInButton({required bool isDarkMode}) {
  return web.renderButton(
    configuration: web.GSIButtonConfiguration(
      theme: isDarkMode
          ? web.GSIButtonTheme.filledBlack
          : web.GSIButtonTheme.outline,
      size: web.GSIButtonSize.large,
      text: web.GSIButtonText.signinWith,
      shape: web.GSIButtonShape.rectangular,
      minimumWidth: 320,
    ),
  );
}
