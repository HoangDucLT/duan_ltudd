import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../utils/auth_identifier.dart';
import 'email_verification_dialog.dart';
import '../widgets/app_background.dart';

/// Màn hình Đăng ký tài khoản mới (Material 3, có validate đầy đủ).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Biểu thức chính quy kiểm tra định dạng email
  static final RegExp _emailRegex = RegExp(
    r'^[\w\.-]+@([\w-]+\.)+[\w-]{2,}$',
  );
  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// Xử lý khi người dùng nhấn nút "Tạo tài khoản".
  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    final AuthController authController = context.read<AuthController>();
    final bool success = await authController.register(
      fullName: _fullNameController.text,
      username: _usernameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (success) {
      final String targetEmail =
          authController.pendingVerificationEmail ?? _emailController.text.trim();
      final bool? verified = await showEmailVerificationDialog(
        context,
        email: targetEmail,
        initialSendResult: authController.lastEmailSendResult,
      );

      if (!mounted) return;
      if (verified == true) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(context.read<SettingsController>().tr(
                  'Xác nhận email thành công! Đang vào trang chính...',
                  'Email verified! Opening the app...')),
              behavior: SnackBarBehavior.floating,
            ),
          );
        // Quay về route gốc; `main.dart` sẽ tự hiển thị `MainScreen`
        Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(context.read<SettingsController>().tr(
                  'Tài khoản đã tạo. Vui lòng xác nhận email trước khi đăng nhập.',
                  'Account created. Please verify your email before logging in.')),
              behavior: SnackBarBehavior.floating,
            ),
          );
        Navigator.of(context).pop();
      }
    } else if (authController.errorMessage != null) {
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

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final SettingsController s = context.watch<SettingsController>();

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(s.tr('Tạo tài khoản', 'Create account')),
      ),
      body: AppBackground(
        child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.tr('Bắt đầu hành trình tài chính',
                        'Start your finance journey'),
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.tr('Tạo tài khoản miễn phí để theo dõi thu chi mỗi ngày',
                        'Create a free account to track daily income and spending'),
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // --- Khung Form Đăng ký ---
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Họ và tên
                            TextFormField(
                              controller: _fullNameController,
                              textCapitalization: TextCapitalization.words,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: s.tr('Họ và tên', 'Full name'),
                                hintText: s.tr('ví dụ: Nguyễn Văn A', 'e.g. John Smith'),
                                prefixIcon: const Icon(Icons.person_outline),
                              ),
                              validator: (String? value) {
                                final String trimmed = value?.trim() ?? '';
                                if (trimmed.isEmpty) {
                                  return s.tr('Vui lòng nhập họ và tên',
                                      'Please enter your name');
                                }
                                if (trimmed.length < 2) {
                                  return s.tr('Họ và tên quá ngắn', 'Name is too short');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Tên đăng nhập
                            TextFormField(
                              controller: _usernameController,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              enableSuggestions: false,
                              decoration: InputDecoration(
                                labelText: s.tr('Tên đăng nhập', 'Username'),
                                hintText: s.tr('vd. an_nguyen', 'e.g. an_nguyen'),
                                helperText: s.tr(
                                  '3–20 ký tự: chữ, số, dấu . hoặc _. Không dấu, không khoảng trắng.',
                                  '3–20 characters: letters, numbers, . or _. No spaces.',
                                ),
                                helperMaxLines: 2,
                                prefixIcon: const Icon(Icons.badge_outlined),
                              ),
                              validator: (String? value) {
                                final UsernameIssue? issue =
                                    AuthIdentifier.validateUsername(value ?? '');
                                if (issue == null) return null;
                                return s.tr(issue.vi, issue.en);
                              },
                            ),
                            const SizedBox(height: 16),

                            // Email
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autocorrect: false,
                              decoration: InputDecoration(
                                labelText: 'Email',
                                hintText: s.tr('ví dụ: sinhvien@email.com',
                                    'e.g. student@email.com'),
                                prefixIcon: const Icon(Icons.email_outlined),
                              ),
                              validator: (String? value) {
                                final String trimmed = value?.trim() ?? '';
                                if (trimmed.isEmpty) {
                                  return s.tr('Vui lòng nhập email',
                                      'Please enter your email');
                                }
                                if (!_emailRegex.hasMatch(trimmed)) {
                                  return s.tr('Địa chỉ email không hợp lệ',
                                      'Invalid email');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 16),

                            // Mật khẩu
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText: s.tr('Mật khẩu', 'Password'),
                                hintText: s.tr('Ít nhất 6 ký tự', 'At least 6 characters'),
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
                            const SizedBox(height: 16),

                            // Xác nhận mật khẩu
                            TextFormField(
                              controller: _confirmPasswordController,
                              obscureText: _obscureConfirmPassword,
                              textInputAction: TextInputAction.done,
                              onFieldSubmitted: (_) => _handleRegister(),
                              decoration: InputDecoration(
                                labelText: s.tr('Xác nhận mật khẩu', 'Confirm password'),
                                hintText: s.tr('Nhập lại mật khẩu ở trên',
                                    'Re-enter the password above'),
                                prefixIcon:
                                    const Icon(Icons.lock_reset_outlined),
                                suffixIcon: IconButton(
                                  tooltip: _obscureConfirmPassword
                                      ? s.tr('Hiện mật khẩu', 'Show password')
                                      : s.tr('Ẩn mật khẩu', 'Hide password'),
                                  icon: Icon(
                                    _obscureConfirmPassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _obscureConfirmPassword =
                                          !_obscureConfirmPassword;
                                    });
                                  },
                                ),
                              ),
                              validator: (String? value) {
                                if (value == null || value.isEmpty) {
                                  return s.tr('Vui lòng xác nhận mật khẩu',
                                      'Please confirm your password');
                                }
                                if (value != _passwordController.text) {
                                  return s.tr('Mật khẩu xác nhận không khớp',
                                      'Passwords do not match');
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 24),

                            // Nút Đăng ký
                            Consumer<AuthController>(
                              builder: (
                                BuildContext context,
                                AuthController auth,
                                Widget? _,
                              ) {
                                return FilledButton(
                                  onPressed:
                                      auth.isLoading ? null : _handleRegister,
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
                                          s.tr('Đăng ký', 'Sign up'),
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Quay lại màn hình Đăng nhập
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        s.tr('Đã có tài khoản?', 'Have an account?'),
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          s.tr('Đăng nhập', 'Log in'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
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
