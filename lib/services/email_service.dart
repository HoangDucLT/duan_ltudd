import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Kết quả gửi email xác thực hoặc khôi phục mật khẩu.
class EmailSendResult {
  final bool success;
  final bool isSimulated;
  final String? code;
  final String? actionLink;
  final String? errorMessage;

  const EmailSendResult({
    required this.success,
    this.isSimulated = false,
    this.code,
    this.actionLink,
    this.errorMessage,
  });
}

/// Dịch vụ gửi email qua EmailJS HTTP API (hỗ trợ cả Web & Mobile).
///
/// Khi chưa cấu hình các biến `--dart-define=EMAILJS_SERVICE_ID=...`,
/// `EMAILJS_TEMPLATE_ID=...`, `EMAILJS_PUBLIC_KEY=...`, dịch vụ tự chuyển
/// sang chế độ mô phỏng để vẫn kiểm thử được toàn bộ luồng xác thực.
class EmailService {
  static const String _defaultServiceId = String.fromEnvironment(
    'EMAILJS_SERVICE_ID',
    defaultValue: 'service_4aoe8e6',
  );
  static const String _defaultTemplateId = String.fromEnvironment(
    'EMAILJS_TEMPLATE_ID',
    defaultValue: 'template_uu9esss',
  );
  static const String _defaultPublicKey = String.fromEnvironment(
    'EMAILJS_PUBLIC_KEY',
    defaultValue: '6R4d_RqEZHEhrfJNs',
  );

  static final Uri _emailJsEndpoint =
      Uri.parse('https://api.emailjs.com/api/v1.0/email/send');

  final String serviceId;
  final String templateId;
  final String publicKey;
  final http.Client? _client;
  final Uri? _baseUri;

  EmailService({
    String? serviceId,
    String? templateId,
    String? publicKey,
    http.Client? client,
    Uri? baseUri,
  })  : serviceId = serviceId ?? _defaultServiceId,
        templateId = templateId ?? _defaultTemplateId,
        publicKey = publicKey ?? _defaultPublicKey,
        _client = client,
        _baseUri = baseUri;

  bool get isConfigured =>
      serviceId.isNotEmpty && templateId.isNotEmpty && publicKey.isNotEmpty;

  /// Tạo liên kết xác nhận / khôi phục tương thích Web và Mobile.
  String buildActionLink({
    required String action,
    required String email,
    required String code,
  }) {
    final Uri originUri = _baseUri ?? Uri.base;
    final Map<String, String> params = {
      'action': action,
      'email': email.trim().toLowerCase(),
      'code': code.trim(),
    };

    if (originUri.scheme == 'http' || originUri.scheme == 'https') {
      return originUri
          .replace(queryParameters: params, fragment: '')
          .toString();
    }

    return Uri(
      scheme: 'quanlychitieu',
      host: 'auth',
      queryParameters: params,
    ).toString();
  }

  /// Gửi email chứa liên kết & mã xác nhận tài khoản mới.
  Future<EmailSendResult> sendVerificationEmail({
    required String email,
    required String fullName,
    required String code,
  }) {
    final String link = buildActionLink(
      action: 'verify-email',
      email: email,
      code: code,
    );
    return _sendEmail(
      email: email,
      fullName: fullName,
      code: code,
      actionLink: link,
      subject: 'Xác nhận địa chỉ email tài khoản Quản lý chi tiêu',
      message:
          'Mã xác nhận email của bạn là: $code (hiệu lực 15 phút).\n'
          'Hoặc mở liên kết xác nhận: $link',
    );
  }

  /// Gửi email chứa liên kết & mã khôi phục mật khẩu.
  Future<EmailSendResult> sendPasswordResetEmail({
    required String email,
    required String fullName,
    required String code,
  }) {
    final String link = buildActionLink(
      action: 'reset-password',
      email: email,
      code: code,
    );
    return _sendEmail(
      email: email,
      fullName: fullName,
      code: code,
      actionLink: link,
      subject: 'Khôi phục mật khẩu tài khoản Quản lý chi tiêu',
      message:
          'Mã khôi phục mật khẩu của bạn là: $code (hiệu lực 15 phút).\n'
          'Hoặc mở liên kết đặt lại mật khẩu: $link',
    );
  }

  Future<EmailSendResult> _sendEmail({
    required String email,
    required String fullName,
    required String code,
    required String actionLink,
    required String subject,
    required String message,
  }) async {
    if (!isConfigured) {
      return EmailSendResult(
        success: true,
        isSimulated: true,
        code: code,
        actionLink: actionLink,
      );
    }

    final http.Client client = _client ?? http.Client();
    final bool shouldCloseClient = _client == null;

    try {
      final http.Response response = await client
          .post(
            _emailJsEndpoint,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'service_id': serviceId,
              'template_id': templateId,
              'user_id': publicKey,
              'template_params': {
                'to_email': email.trim().toLowerCase(),
                'to_name': fullName.trim().isEmpty ? email : fullName.trim(),
                'code': code,
                'action_link': actionLink,
                'subject': subject,
                'message': message,
              },
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return EmailSendResult(
          success: true,
          isSimulated: false,
          code: code,
          actionLink: actionLink,
        );
      }

      return EmailSendResult(
        success: false,
        isSimulated: false,
        errorMessage:
            'Không thể gửi email (${response.statusCode}). Vui lòng thử lại.',
      );
    } catch (e) {
      debugPrint('Lỗi gửi email qua EmailJS: $e');
      return const EmailSendResult(
        success: false,
        isSimulated: false,
        errorMessage: 'Lỗi kết nối khi gửi email. Vui lòng thử lại.',
      );
    } finally {
      if (shouldCloseClient) {
        client.close();
      }
    }
  }
}
