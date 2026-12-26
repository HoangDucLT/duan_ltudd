import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../services/email_service.dart';

/// Hiển thị hộp thoại xác nhận email (nhập mã 6 số từ liên kết/hòm thư).
Future<bool?> showEmailVerificationDialog(
  BuildContext context, {
  required String email,
  EmailSendResult? initialSendResult,
  String initialCode = '',
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _EmailVerificationDialog(
      email: email,
      initialSendResult: initialSendResult,
      initialCode: initialCode,
    ),
  );
}

class _EmailVerificationDialog extends StatefulWidget {
  final String email;
  final EmailSendResult? initialSendResult;
  final String initialCode;

  const _EmailVerificationDialog({
    required this.email,
    this.initialSendResult,
    this.initialCode = '',
  });

  @override
  State<_EmailVerificationDialog> createState() =>
      _EmailVerificationDialogState();
}

class _EmailVerificationDialogState extends State<_EmailVerificationDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeController =
      TextEditingController(text: widget.initialCode);

  late EmailSendResult? _sendResult = widget.initialSendResult;
  bool _submitting = false;
  bool _resending = false;
  String? _errorText;
  String? _infoText;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    setState(() {
      _resending = true;
      _errorText = null;
      _infoText = null;
    });

    final AuthController auth = context.read<AuthController>();
    final EmailSendResult? result =
        await auth.resendVerificationEmail(widget.email);

    if (!mounted) return;
    setState(() {
      _resending = false;
      _sendResult = result;
      if (result != null && result.success) {
        _infoText = 'Đã gửi lại liên kết và mã xác nhận đến hòm thư.';
      } else {
        _errorText = auth.errorMessage ?? 'Không thể gửi email xác nhận.';
      }
    });
  }

  Future<void> _verify() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorText = null;
      _infoText = null;
    });

    final AuthController auth = context.read<AuthController>();
    final bool ok = await auth.verifyEmailWithCode(
      email: widget.email,
      code: _codeController.text,
    );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _submitting = false;
        _errorText =
            auth.errorMessage ?? 'Mã xác nhận không đúng hoặc đã hết hạn.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final SettingsController s = context.watch<SettingsController>();
    final bool busy = _submitting || _resending;

    return AlertDialog(
      title: Text(s.tr('Xác nhận email', 'Verify email')),
      content: SizedBox(
        width: 360,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.tr(
                    'Chúng tôi đã gửi liên kết và mã xác nhận đến hòm thư ${widget.email}. Vui lòng kiểm tra email và nhập mã 6 số bên dưới.',
                    'We sent a verification link and 6-digit code to ${widget.email}. Please check your inbox and enter the code below.',
                  ),
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (_sendResult?.isSimulated == true &&
                    _sendResult?.code != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SelectableText(
                      s.tr(
                        'Chế độ kiểm thử (chưa cấu hình EmailJS):\nMã xác nhận: ${_sendResult!.code}',
                        'Test mode (EmailJS not configured):\nVerification code: ${_sendResult!.code}',
                      ),
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: _codeController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: InputDecoration(
                    labelText: s.tr('Mã xác nhận (6 số)', 'Verification code'),
                    prefixIcon: const Icon(Icons.mark_email_read_outlined),
                    counterText: '',
                  ),
                  validator: (String? value) {
                    final String trimmed = value?.trim() ?? '';
                    if (trimmed.length != 6) {
                      return s.tr(
                        'Vui lòng nhập đủ 6 chữ số',
                        'Please enter the 6-digit code',
                      );
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: busy ? null : _resend,
                    child: Text(
                      _resending
                          ? s.tr('Đang gửi...', 'Sending...')
                          : s.tr('Gửi lại email', 'Resend email'),
                    ),
                  ),
                ),
                if (_infoText != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    s.trMessage(_infoText!),
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (_errorText != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    s.trMessage(_errorText!),
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.of(context).pop(false),
          child: Text(s.tr('Để sau', 'Later')),
        ),
        FilledButton(
          onPressed: busy ? null : _verify,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(s.tr('Xác nhận', 'Verify')),
        ),
      ],
    );
  }
}
