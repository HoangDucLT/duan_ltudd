import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../models/user_model.dart';

/// Màn hình Cài đặt: thông tin người dùng, bật/tắt Dark Mode và Đăng xuất.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Lấy chữ cái đầu của họ tên để hiển thị trên avatar (ví dụ: "Nguyễn An" -> "NA").
  String _getInitials(String fullName) {
    final List<String> parts =
        fullName.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  /// Định dạng ngày tạo tài khoản theo kiểu Việt Nam (`dd/MM/yyyy`).
  String _formatDate(String isoDate) {
    final DateTime? parsed = DateTime.tryParse(isoDate);
    if (parsed == null) return isoDate;
    return DateFormat('dd/MM/yyyy').format(parsed);
  }

  /// Hiện hộp thoại xác nhận trước khi đăng xuất.
  Future<void> _confirmLogout(BuildContext context) async {
    final bool? shouldLogout = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          icon: const Icon(Icons.logout_rounded),
          title: const Text('Đăng xuất'),
          content: const Text(
            'Bạn có chắc chắn muốn đăng xuất khỏi tài khoản này không?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              child: const Text('Đăng xuất'),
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
    final messenger = ScaffoldMessenger.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initialName: user.fullName),
    );
    if (name == null || !context.mounted) return;
    final success = await controller.updateDisplayName(name);
    if (!context.mounted) return;
    messenger.showSnackBar(SnackBar(content: Text(
      success ? 'Đã cập nhật hồ sơ' : controller.errorMessage ?? 'Không cập nhật được hồ sơ',
    )));
  }

  Future<void> _changePassword(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ChangePasswordDialog(),
    );
    if (changed == true) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Đã đổi mật khẩu')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final UserModel? user = context.watch<AuthController>().currentUser;
    final ThemeController themeController = context.watch<ThemeController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cài đặt'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- Thẻ thông tin người dùng ---
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: colorScheme.primaryContainer,
                    child: Text(
                      user != null ? _getInitials(user.fullName) : '?',
                      style: textTheme.titleLarge?.copyWith(
                        color: colorScheme.onPrimaryContainer,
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
                          user?.fullName ?? 'Người dùng',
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
                            'Ngày tham gia: ${_formatDate(user.createdAt)}',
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
                      tooltip: 'Sửa tên hiển thị',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _editName(context, user),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // --- Tài khoản ---
          if (user != null) ...[
            Card(
              child: ListTile(
                leading: Icon(Icons.password_rounded, color: colorScheme.primary),
                title: const Text('Đổi mật khẩu'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _changePassword(context),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // --- Nhóm tùy chọn giao diện ---
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text(
              'Giao diện',
              style: textTheme.labelLarge?.copyWith(
                color: colorScheme.primary,
              ),
            ),
          ),
          Card(
            child: SwitchListTile(
              secondary: Icon(
                themeController.isDarkMode
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
                color: colorScheme.primary,
              ),
              title: const Text('Chế độ tối (Dark Mode)'),
              subtitle: Text(
                themeController.isDarkMode ? 'Đang bật' : 'Đang tắt',
              ),
              value: themeController.isDarkMode,
              onChanged: (bool value) {
                context.read<ThemeController>().toggleTheme(value);
              },
            ),
          ),
          const SizedBox(height: 16),

          // --- Nhóm thông tin ứng dụng ---
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text(
              'Thông tin',
              style: textTheme.labelLarge?.copyWith(
                color: colorScheme.primary,
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('Phiên bản ứng dụng'),
                  trailing: Text('1.0.0'),
                ),
                Divider(
                  height: 1,
                  indent: 56,
                  color: colorScheme.outlineVariant,
                ),
                const ListTile(
                  leading: Icon(Icons.storage_rounded),
                  title: Text('Cơ sở dữ liệu'),
                  subtitle: Text('SQLite cục bộ (lưu trên thiết bị)'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // --- Nút Đăng xuất ---
          FilledButton.tonalIcon(
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout_rounded),
            label: const Text(
              'Đăng xuất',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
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
  Widget build(BuildContext context) => PopScope(
        canPop: !_saving,
        child: AlertDialog(
          title: const Text('Đổi mật khẩu'),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _field(_current, 'Mật khẩu hiện tại',
                      (v) => v.isEmpty ? 'Vui lòng nhập mật khẩu' : null),
                  const SizedBox(height: 12),
                  _field(_new, 'Mật khẩu mới',
                      (v) => v.length < 6 ? 'Ít nhất 6 ký tự' : null),
                  const SizedBox(height: 12),
                  _field(_confirm, 'Xác nhận mật khẩu mới',
                      (v) => v != _new.text ? 'Mật khẩu không khớp' : null),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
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
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Đang lưu...' : 'Lưu'),
            ),
          ],
        ),
      );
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
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Sửa tên hiển thị'),
        content: TextField(
          controller: _name,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Tên hiển thị'),
          onChanged: (_) => setState(() {}),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          FilledButton(
            onPressed: _name.text.trim().isEmpty
                ? null
                : () => Navigator.pop(context, _name.text.trim()),
            child: const Text('Lưu'),
          ),
        ],
      );
}
