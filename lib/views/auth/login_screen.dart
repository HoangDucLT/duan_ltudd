import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../utils/auth_identifier.dart';
import '../../services/database_helper.dart';
import '../../services/email_service.dart';
import 'email_verification_dialog.dart';
import 'google_sign_in_button.dart';
import 'register_screen.dart';
import '../widgets/app_background.dart';

/// Màn hình Đăng nhập (Material 3, hỗ trợ Light/Dark Mode).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      if (kIsWeb) {
        context.read<AuthController>().ensureGoogleInitialized();
      }
      _handleInitialEmailAction();
    });
  }

  /// Tự động mở hộp thoại xác nhận email hoặc đặt lại mật khẩu khi mở từ liên kết Web.
  void _handleInitialEmailAction() {
    final Map<String, String> params = Uri.base.queryParameters;
    final String? action = params['action'];
    final String email = params['email']?.trim() ?? '';
    final String code = params['code']?.trim() ?? '';
    if (action == null || email.isEmpty) return;

    _emailController.text = email;
    if (action == 'verify-email') {
      showEmailVerificationDialog(
        context,
        email: email,
        initialCode: code,
      );
    } else if (action == 'reset-password') {
      _openForgotPasswordDialog(
        initialEmail: email,
        initialCode: code,
      );
    }
  }

  // Biểu thức chính quy kiểm tra định dạng email và tên đăng nhập
  static final RegExp _emailRegex = RegExp(
    r'^[\w\.-]+@([\w-]+\.)+[\w-]{2,}$',
  );
  static String? _validateLoginId(String? value, SettingsController s) {
    final String raw = value ?? '';
    if (AuthIdentifier.hasHiddenChars(raw)) {
      return s.tr(UsernameIssue.charset.vi, UsernameIssue.charset.en);
    }
    final String trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return s.tr(
        'Vui lòng nhập email hoặc tên đăng nhập',
        'Please enter your email or username',
      );
    }
    if (trimmed.contains('@')) {
      if (!_emailRegex.hasMatch(trimmed)) {
        return s.tr('Địa chỉ email không hợp lệ', 'Invalid email');
      }
      return null;
    }
    final UsernameIssue? issue = AuthIdentifier.validateUsername(trimmed);
    if (issue == null) return null;
    return s.tr(issue.vi, issue.en);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Xử lý khi người dùng nhấn nút "Đăng nhập".
  Future<void> _handleLogin() async {
    // Ẩn bàn phím cho gọn giao diện
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    final AuthController authController = context.read<AuthController>();
    final bool success = await authController.login(
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (!success) {
      if (authController.pendingVerificationEmail != null) {
        final String pendingEmail = authController.pendingVerificationEmail!;
        final EmailSendResult? resent =
            await authController.resendVerificationEmail(pendingEmail);
        if (!mounted) return;
        await showEmailVerificationDialog(
          context,
          email: pendingEmail,
          initialSendResult: resent,
        );
        return;
      }

      if (authController.errorMessage != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(context
                  .read<SettingsController>()
                  .trMessage(authController.errorMessage!)),
              backgroundColor: Theme.of(context).colorScheme.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    }
    // Nếu thành công, `main.dart` tự chuyển sang `MainScreen` nhờ Consumer<AuthController>.
  }

  /// Xử lý khi người dùng nhấn nút "Đăng nhập bằng Google".
  Future<void> _handleGoogleLogin() async {
    FocusScope.of(context).unfocus();

    final AuthController authController = context.read<AuthController>();
    final bool success = await authController.loginWithGoogle();

    if (!mounted) return;

    if (!success) {
      if (authController.pendingVerificationEmail != null) {
        final String pendingEmail = authController.pendingVerificationEmail!;
        final EmailSendResult? resent =
            await authController.resendVerificationEmail(pendingEmail);
        if (!mounted) return;
        await showEmailVerificationDialog(
          context,
          email: pendingEmail,
          initialSendResult: resent,
        );
        return;
      }

      if (authController.errorMessage != null) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(context
                  .read<SettingsController>()
                  .trMessage(authController.errorMessage!)),
              backgroundColor: Theme.of(context).colorScheme.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
      }
    }
  }

  /// Mở hộp thoại Quên mật khẩu (2 bước: nhập email -> nhận liên kết/mã -> đặt mật khẩu mới).
  Future<void> _openForgotPasswordDialog({
    String? initialEmail,
    String initialCode = '',
  }) async {
    final AuthController authController = context.read<AuthController>();
    authController.clearError();

    final bool? resetOk = await showDialog<bool>(
      context: context,
      builder: (_) => _ForgotPasswordDialog(
        initialEmail: initialEmail ?? _emailController.text.trim(),
        initialCode: initialCode,
      ),
    );

    if (resetOk == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              context.read<SettingsController>().tr(
                    'Đặt lại mật khẩu thành công. Bạn có thể đăng nhập với mật khẩu mới.',
                    'Password reset. You can now log in with your new password.',
                  ),
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  /// Điều hướng sang màn hình Đăng ký.
  void _goToRegister() {
    context.read<AuthController>().clearError();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const RegisterScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final SettingsController s = context.watch<SettingsController>();

    return Scaffold(
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- Logo & Tiêu đề ---
                    Center(
                      child: Container(
                        width: 84,
                        height: 84,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: AppGradients.hero(context),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color:
                                  colorScheme.primary.withValues(alpha: 0.30),
                              blurRadius: 22,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  Text(
                    s.tr('Chào mừng trở lại!', 'Welcome back!'),
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.tr('Đăng nhập để tiếp tục quản lý chi tiêu cá nhân',
                        'Log in to keep managing your expenses'),
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // --- Khung Form Đăng nhập ---
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Ô nhập Email hoặc Tên đăng nhập
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.text,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              enableSuggestions: false,
                              decoration: InputDecoration(
                                labelText: s.tr(
                                  'Email hoặc tên đăng nhập',
                                  'Email or username',
                                ),
                                hintText: s.tr(
                                  'email hoặc tên đăng nhập',
                                  'email or username',
                                ),
                                prefixIcon:
                                    const Icon(Icons.person_outline_rounded),
                              ),
                              validator: (String? value) =>
                                  _validateLoginId(value, s),
                            ),
                            const SizedBox(height: 16),

                            // Ô nhập Mật khẩu
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _handleLogin(),
                              decoration: InputDecoration(
                                labelText: s.tr('Mật khẩu', 'Password'),
                                hintText: s.tr(
                                    'Ít nhất 6 ký tự', 'At least 6 characters'),
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  tooltip: _obscurePassword
                                      ? s.tr('Hiện mật khẩu', 'Show password')
                                      : s.tr('Ẩn mật khẩu', 'Hide password'),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscurePassword = !_obscurePassword;
                                    });
                                  },
                                ),
                              ),
                              validator: (String? value) {
                                if (value == null || value.isEmpty) {
                                  return s.tr('Vui lòng nhập mật khẩu',
                                      'Please enter your password');
                                }
                                if (value.length < 6) {
                                  return s.tr('Mật khẩu phải có ít nhất 6 ký tự',
                                      'Password must be at least 6 characters');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 8),

                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _openForgotPasswordDialog,
                                child: Text(
                                    s.tr('Quên mật khẩu?', 'Forgot password?')),
                              ),
                            ),
                            const SizedBox(height: 12),

                            // Nút Đăng nhập + Đăng nhập bằng Google (lắng nghe trạng thái loading)
                            Consumer<AuthController>(
                              builder: (
                                BuildContext context,
                                AuthController auth,
                                Widget? _,
                              ) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    FilledButton(
                                      onPressed:
                                          auth.isLoading ? null : _handleLogin,
                                      style: FilledButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                      ),
                                      child: auth.isLoading
                                          ? const SizedBox(
                                              width: 22,
                                              height: 22,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.5,
                                              ),
                                            )
                                          : Text(
                                              s.tr('Đăng nhập', 'Log in'),
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                    ),
                                    const SizedBox(height: 14),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Divider(
                                            color: colorScheme.outlineVariant,
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                          ),
                                          child: Text(
                                            s.tr('Hoặc', 'Or'),
                                            style:
                                                textTheme.bodySmall?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Divider(
                                            color: colorScheme.outlineVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 14),
                                    if (kIsWeb && auth.isGoogleReady)
                                      Center(
                                        child: buildWebGoogleSignInButton(
                                              isDarkMode: Theme.of(context)
                                                      .brightness ==
                                                  Brightness.dark,
                                            ) ??
                                            const SizedBox.shrink(),
                                      )
                                    else
                                      OutlinedButton.icon(
                                        onPressed: auth.isLoading
                                            ? null
                                            : _handleGoogleLogin,
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 12,
                                          ),
                                        ),
                                        icon: const Icon(
                                          Icons.g_mobiledata_rounded,
                                          size: 26,
                                        ),
                                        label: Text(
                                          s.tr('Đăng nhập bằng Google',
                                              'Sign in with Google'),
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // --- Chuyển sang màn hình Đăng ký ---
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        s.tr('Chưa có tài khoản?', 'No account yet?'),
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      TextButton(
                        onPressed: _goToRegister,
                        child: Text(
                          s.tr('Đăng ký ngay', 'Sign up now'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // --- Gợi ý tài khoản mẫu để nhóm kiểm thử & demo ---
                  Card(
                    color: colorScheme.surfaceContainerLow,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 20,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.tr('Tài khoản mẫu (có sẵn dữ liệu)',
                                      'Demo account (with sample data)'),
                                  style: textTheme.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${DatabaseHelper.demoUsername}  /  ${DatabaseHelper.demoEmail}  •  ${DatabaseHelper.demoPassword}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              _emailController.text = DatabaseHelper.demoEmail;
                              _passwordController.text =
                                  DatabaseHelper.demoPassword;
                            },
                            child: Text(s.tr('Điền nhanh', 'Autofill')),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }
}

/// Hộp thoại Quên mật khẩu 2 bước: nhập email để gửi liên kết/mã, sau đó đặt lại mật khẩu mới.
class _ForgotPasswordDialog extends StatefulWidget {
  final String initialEmail;
  final String initialCode;

  const _ForgotPasswordDialog({
    required this.initialEmail,
    this.initialCode = '',
  });

  @override
  State<_ForgotPasswordDialog> createState() => _ForgotPasswordDialogState();
}

class _ForgotPasswordDialogState extends State<_ForgotPasswordDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController =
      TextEditingController(text: widget.initialEmail);
  late final TextEditingController _codeController =
      TextEditingController(text: widget.initialCode);
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  late bool _codeSent = widget.initialCode.isNotEmpty;
  EmailSendResult? _sendResult;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _submitting = false;
  String? _errorText;
  String? _infoText;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _sendResetCode({bool isResend = false}) async {
    if (!isResend && !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorText = null;
      _infoText = null;
    });

    final AuthController auth = context.read<AuthController>();
    final EmailSendResult? result =
        await auth.requestPasswordReset(_emailController.text.trim());

    if (!mounted) return;
    if (result != null && result.success) {
      setState(() {
        _submitting = false;
        _codeSent = true;
        _sendResult = result;
        _infoText = isResend
            ? 'Đã gửi lại liên kết và mã khôi phục đến hòm thư.'
            : null;
      });
    } else {
      setState(() {
        _submitting = false;
        _errorText =
            auth.errorMessage ?? 'Không thể gửi email khôi phục mật khẩu.';
      });
    }
  }

  Future<void> _submitReset() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _errorText = null;
      _infoText = null;
    });

    final AuthController auth = context.read<AuthController>();
    final bool ok = await auth.confirmPasswordReset(
      email: _emailController.text.trim(),
      code: _codeController.text.trim(),
      newPassword: _newPasswordController.text,
    );

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _submitting = false;
        _errorText = auth.errorMessage ?? 'Không thể đặt lại mật khẩu.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final SettingsController s = context.watch<SettingsController>();

    return AlertDialog(
      title: Text(s.tr('Quên mật khẩu', 'Forgot password')),
      content: SizedBox(
        width: 350,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _codeSent
                      ? s.tr(
                          'Nếu tài khoản tồn tại, hướng dẫn đã được gửi tới email đã đăng ký. Nhập mã 6 số từ email để đặt lại mật khẩu.',
                          'If an account exists, instructions were sent to the registered email. Enter the 6-digit code to reset your password.',
                        )
                      : s.tr(
                          'Nhập email hoặc tên đăng nhập. Nếu tài khoản tồn tại, hướng dẫn sẽ được gửi tới email đã đăng ký.',
                          'Enter your email or username. If an account exists, instructions will be sent to the registered email.',
                        ),
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (_codeSent &&
                    _sendResult?.isSimulated == true &&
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
                        'Chế độ kiểm thử (chưa cấu hình EmailJS):\nMã khôi phục: ${_sendResult!.code}',
                        'Test mode (EmailJS not configured):\nRecovery code: ${_sendResult!.code}',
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
                  controller: _emailController,
                  enabled: !_codeSent && !_submitting,
                  keyboardType: TextInputType.text,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: s.tr(
                      'Email hoặc tên đăng nhập',
                      'Email or username',
                    ),
                    hintText: s.tr(
                      'email hoặc tên đăng nhập',
                      'email or username',
                    ),
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                  ),
                  validator: (String? value) =>
                      _LoginScreenState._validateLoginId(value, s),
                ),
                if (_codeSent) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: InputDecoration(
                      labelText: s.tr('Mã khôi phục (6 số)', 'Recovery code'),
                      prefixIcon: const Icon(Icons.vpn_key_outlined),
                      counterText: '',
                    ),
                    validator: (String? value) {
                      if ((value?.trim().length ?? 0) != 6) {
                        return s.tr('Vui lòng nhập đủ 6 chữ số',
                            'Please enter the 6-digit code');
                      }
                      return null;
                    },
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed:
                          _submitting ? null : () => _sendResetCode(isResend: true),
                      child: Text(s.tr('Gửi lại mã', 'Resend code')),
                    ),
                  ),
                  const SizedBox(height: 4),
                  TextFormField(
                    controller: _newPasswordController,
                    obscureText: _obscureNew,
                    decoration: InputDecoration(
                      labelText: s.tr('Mật khẩu mới', 'New password'),
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureNew
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () =>
                            setState(() => _obscureNew = !_obscureNew),
                      ),
                    ),
                    validator: (String? value) {
                      if (value == null || value.length < 6) {
                        return s.tr('Mật khẩu mới phải có ít nhất 6 ký tự',
                            'New password must be at least 6 characters');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirmController,
                    obscureText: _obscureConfirm,
                    decoration: InputDecoration(
                      labelText:
                          s.tr('Xác nhận mật khẩu mới', 'Confirm new password'),
                      prefixIcon: const Icon(Icons.lock_reset_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirm
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () =>
                            setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                    ),
                    validator: (String? value) {
                      if (value != _newPasswordController.text) {
                        return s.tr('Mật khẩu xác nhận không khớp',
                            'Passwords do not match');
                      }
                      return null;
                    },
                  ),
                ],
                if (_infoText != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    s.trMessage(_infoText!),
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                if (_errorText != null) ...[
                  const SizedBox(height: 10),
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
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: Text(s.tr('Hủy', 'Cancel')),
        ),
        FilledButton(
          onPressed: _submitting
              ? null
              : (_codeSent ? _submitReset : () => _sendResetCode()),
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  _codeSent
                      ? s.tr('Đặt lại', 'Reset')
                      : s.tr('Gửi mã', 'Send code'),
                ),
        ),
      ],
    );
  }
}
