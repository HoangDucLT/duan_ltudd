import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../models/user_model.dart';
import '../widgets/app_background.dart';
import 'profile_screen.dart';

/// Màn hình Cài đặt: thông tin người dùng, bật/tắt Dark Mode và Đăng xuất.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Lấy chữ cái đầu của họ tên để hiển thị trên avatar (ví dụ: "Nguyễn An" -> "NA").
  String _getInitials(String fullName) {
    final List<String> parts =
        fullName.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  /// Định dạng ngày tạo tài khoản theo kiểu Việt Nam (`dd/MM/yyyy`).
  String _formatDate(String isoDate) {
    final DateTime? parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return isoDate;
    return DateFormat('dd/MM/yyyy').format(parsed);
  }

  String _fontSizeLabel(AppFontSize size, SettingsController settings) {
    switch (size) {
      case AppFontSize.small:
        return settings.tr('Nhỏ', 'Small');
      case AppFontSize.normal:
        return settings.tr('Mặc định', 'Default');
      case AppFontSize.large:
        return settings.tr('Lớn', 'Large');
    }
  }

  Future<void> _showLanguageDialog(
    BuildContext context,
    SettingsController settings,
  ) async {
    final AppLanguage? selected = await showDialog<AppLanguage>(
      context: context,
      builder: (BuildContext dialogContext) {
        return SimpleDialog(
          title: Text(settings.tr('Chọn ngôn ngữ', 'Choose language')),
          children: AppLanguage.values.map((AppLanguage lang) {
            return ListTile(
              title: Text(settings.languageName(lang)),
              trailing: settings.language == lang
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.of(dialogContext).pop(lang),
            );
          }).toList(),
        );
      },
    );

    if (selected != null && context.mounted) {
      await context.read<SettingsController>().setLanguage(selected);
    }
  }

  /// Hiện hộp thoại xác nhận trước khi đăng xuất.
  Future<void> _confirmLogout(
    BuildContext context,
    SettingsController settings,
  ) async {
    final bool? shouldLogout = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          icon: const Icon(Icons.logout_rounded),
          title: Text(settings.tr('Đăng xuất', 'Log out')),
          content: Text(
            settings.tr(
              'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản này không?',
              'Are you sure you want to log out of this account?',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(settings.tr('Hủy', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              child: Text(settings.tr('Đăng xuất', 'Log out')),
            ),
          ],
        );
      },
    );

    if (shouldLogout == true && context.mounted) {
      await context.read<AuthController>().logout();
    }
  }

  Future<void> _editName(BuildContext context, UserModel user) async {
    final controller = context.read<AuthController>();
    final settings = context.read<SettingsController>();
    final messenger = ScaffoldMessenger.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initialName: user.fullName),
    );
    if (name == null || !context.mounted) return;
    final success = await controller.updateDisplayName(name);
    if (!context.mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(
      success
          ? settings.tr('Đã cập nhật hồ sơ', 'Profile updated')
          : settings.trMessage(
              controller.errorMessage ?? 'Không cập nhật được hồ sơ.'),
    )));
  }

  Future<void> _changePassword(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final settings = context.read<SettingsController>();
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ChangePasswordDialog(),
    );
    if (changed == true) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(settings.tr('Đã đổi mật khẩu', 'Password changed')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final AuthController auth = context.watch<AuthController>();
    final UserModel? user = auth.currentUser;
    final ThemeController themeController = context.watch<ThemeController>();
    final SettingsController settings = context.watch<SettingsController>();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(settings.tr('Cài đặt', 'Settings')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
        children: [
          // --- Thẻ thông tin người dùng (bấm để mở Hồ sơ) ---
          Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: user == null
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const ProfileScreen(),
                        ),
                      ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: AppGradients.hero(context),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: colorScheme.primary.withValues(alpha: 0.25),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Text(
                        user != null ? _getInitials(user.fullName) : '?',
                        style: textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.fullName ?? settings.tr('Người dùng', 'User'),
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user?.email ?? '',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (user != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              '${settings.tr('Ngày tham gia', 'Joined')}: ${_formatDate(user.createdAt)}',
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (user != null)
                      IconButton(
                        tooltip: settings.tr('Sửa tên hiển thị', 'Edit display name'),
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _editName(context, user),
                      ),
                    if (user != null)
                      const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // --- Tài khoản & Bảo mật ---
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text(
              settings.tr('Tài khoản & Bảo mật', 'Account & Security'),
              style: textTheme.labelLarge?.copyWith(
                color: colorScheme.primary,
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    Icons.verified_user_outlined,
                    color: colorScheme.primary,
                  ),
                  title: Text(settings.tr('Nhớ đăng nhập', 'Remember login')),
                  subtitle: Text(
                    auth.rememberLogin
                        ? settings.tr(
                            'Tự động đăng nhập ở lần mở app sau',
                            'Automatically log in next time you open the app',
                          )
                        : settings.tr(
                            'Yêu cầu đăng nhập lại khi mở app',
                            'Require login again when reopening the app',
                          ),
                  ),
                  value: auth.rememberLogin,
                  onChanged: (bool value) =>
                      context.read<AuthController>().setRememberLogin(value),
                ),
                if (user != null) ...[
                  Divider(
                    height: 1,
                    indent: 56,
                    color: colorScheme.outlineVariant,
                  ),
                  ListTile(
                    leading:
                        Icon(Icons.password_rounded, color: colorScheme.primary),
                    title: Text(settings.tr('Đổi mật khẩu', 'Change password')),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _changePassword(context),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // --- Nhóm tùy chọn giao diện & hiển thị ---
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text(
              settings.tr('Giao diện & Hiển thị', 'Appearance & Display'),
              style: textTheme.labelLarge?.copyWith(
                color: colorScheme.primary,
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    themeController.isDarkMode
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    color: colorScheme.primary,
                  ),
                  title: Text(
                    settings.tr('Chế độ tối (Dark Mode)', 'Dark Mode'),
                  ),
                  subtitle: Text(
                    themeController.isDarkMode
                        ? settings.tr('Đang bật', 'On')
                        : settings.tr('Đang tắt', 'Off'),
                  ),
                  value: themeController.isDarkMode,
                  onChanged: (bool value) {
                    context.read<ThemeController>().toggleTheme(value);
                  },
                ),
                Divider(
                  height: 1,
                  indent: 56,
                  color: colorScheme.outlineVariant,
                ),
                ListTile(
                  leading: Icon(
                    Icons.language_rounded,
                    color: colorScheme.primary,
                  ),
                  title: Text(settings.tr('Ngôn ngữ', 'Language')),
                  subtitle: Text(settings.languageName(settings.language)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showLanguageDialog(context, settings),
                ),
                Divider(
                  height: 1,
                  indent: 56,
                  color: colorScheme.outlineVariant,
                ),
                ListTile(
                  leading: Icon(
                    Icons.format_size_rounded,
                    color: colorScheme.primary,
                  ),
                  title: Text(settings.tr('Cỡ chữ', 'Font size')),
                  subtitle: Text(_fontSizeLabel(settings.fontSize, settings)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<AppFontSize>(
                      segments: AppFontSize.values
                          .map(
                            (AppFontSize size) => ButtonSegment<AppFontSize>(
                              value: size,
                              label: Text(_fontSizeLabel(size, settings)),
                            ),
                          )
                          .toList(),
                      selected: <AppFontSize>{settings.fontSize},
                      showSelectedIcon: false,
                      onSelectionChanged: (Set<AppFontSize> selection) =>
                          context
                              .read<SettingsController>()
                              .setFontSize(selection.first),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // --- Nhóm thông tin ứng dụng ---
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text(
              settings.tr('Thông tin', 'About'),
              style: textTheme.labelLarge?.copyWith(
                color: colorScheme.primary,
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: Text(
                    settings.tr('Phiên bản ứng dụng', 'App version'),
                  ),
                  trailing: const Text('1.0.0'),
                ),
                Divider(
                  height: 1,
                  indent: 56,
                  color: colorScheme.outlineVariant,
                ),
                ListTile(
                  leading: const Icon(Icons.storage_rounded),
                  title: Text(settings.tr('Cơ sở dữ liệu', 'Database')),
                  subtitle: Text(
                    settings.tr(
                      'SQLite cục bộ (lưu trên thiết bị)',
                      'Local SQLite (stored on device)',
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // --- Nút Đăng xuất ---
          FilledButton.tonalIcon(
            onPressed: () => _confirmLogout(context, settings),
            icon: const Icon(Icons.logout_rounded),
            label: Text(
              settings.tr('Đăng xuất', 'Log out'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor: colorScheme.errorContainer,
              foregroundColor: colorScheme.onErrorContainer,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog();

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final auth = context.read<AuthController>();
    setState(() {
      _saving = true;
      _error = null;
    });
    final success = await auth.changePassword(
      currentPassword: _current.text,
      newPassword: _new.text,
    );
    if (!mounted) return;
    if (success) return Navigator.pop(context, true);
    setState(() {
      _saving = false;
      _error = auth.errorMessage ?? 'Không đổi được mật khẩu.';
    });
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String? Function(String) validate,
  ) =>
      TextFormField(
        controller: controller,
        obscureText: true,
        decoration: InputDecoration(labelText: label),
        validator: (value) => validate(value ?? ''),
      );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    return PopScope(
        canPop: !_saving,
        child: AlertDialog(
          title: Text(s.tr('Đổi mật khẩu', 'Change password')),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _field(_current, s.tr('Mật khẩu hiện tại', 'Current password'),
                      (v) => v.isEmpty
                          ? s.tr('Vui lòng nhập mật khẩu', 'Please enter your password')
                          : null),
                  const SizedBox(height: 12),
                  _field(_new, s.tr('Mật khẩu mới', 'New password'),
                      (v) => v.length < 6
                          ? s.tr('Ít nhất 6 ký tự', 'At least 6 characters')
                          : null),
                  const SizedBox(height: 12),
                  _field(_confirm, s.tr('Xác nhận mật khẩu mới', 'Confirm new password'),
                      (v) => v != _new.text
                          ? s.tr('Mật khẩu không khớp', 'Passwords do not match')
                          : null),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      s.trMessage(_error!),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context, false),
              child: Text(s.tr('Hủy', 'Cancel')),
            ),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving
                  ? s.tr('Đang lưu...', 'Saving...')
                  : s.tr('Lưu', 'Save')),
            ),
          ],
        ),
      );
  }
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initialName});
  final String initialName;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final _name = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();
    return AlertDialog(
        title: Text(s.tr('Sửa tên hiển thị', 'Edit display name')),
        content: TextField(
          controller: _name,
          autofocus: true,
          decoration: InputDecoration(labelText: s.tr('Tên hiển thị', 'Display name')),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(s.tr('Hủy', 'Cancel'))),
          FilledButton(
            onPressed: _name.text.trim().isEmpty
                ? null
                : () => Navigator.pop(context, _name.text.trim()),
            child: Text(s.tr('Lưu', 'Save')),
          ),
        ],
      );
  }
}
