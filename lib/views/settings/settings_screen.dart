import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../controllers/theme_controller.dart';
import '../../models/user_model.dart';
import 'profile_screen.dart';

/// Màn hình Cài đặt: hồ sơ, nhớ đăng nhập, Dark Mode, ngôn ngữ, cỡ chữ và Đăng xuất.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  String _getInitials(String fullName) {
    final List<String> parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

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

  Widget _sectionTitle(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, top: 16, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final AuthController auth = context.watch<AuthController>();
    final UserModel? user = auth.currentUser;
    final ThemeController theme = context.watch<ThemeController>();
    final SettingsController settings = context.watch<SettingsController>();

    return Scaffold(
      appBar: AppBar(title: Text(settings.tr('Cài đặt', 'Settings'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- Thẻ người dùng: bấm để mở Hồ sơ ---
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
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (user != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              '${settings.tr('Ngày tham gia', 'Joined')}: ${_formatDate(user.createdAt)}',
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          ),

          _sectionTitle(
            context,
            settings.tr('Tài khoản & Bảo mật', 'Account & Security'),
          ),
          Card(
            child: SwitchListTile(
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
          ),

          _sectionTitle(
            context,
            settings.tr('Giao diện & Hiển thị', 'Appearance & Display'),
          ),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: Icon(
                    theme.isDarkMode
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    color: colorScheme.primary,
                  ),
                  title: Text(
                    settings.tr('Chế độ tối (Dark Mode)', 'Dark Mode'),
                  ),
                  subtitle: Text(
                    theme.isDarkMode
                        ? settings.tr('Đang bật', 'On')
                        : settings.tr('Đang tắt', 'Off'),
                  ),
                  value: theme.isDarkMode,
                  onChanged: (bool value) =>
                      context.read<ThemeController>().toggleTheme(value),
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

          _sectionTitle(context, settings.tr('Thông tin', 'About')),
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

          FilledButton.tonalIcon(
            onPressed: () => _confirmLogout(context, settings),
            icon: const Icon(Icons.logout_rounded),
            label: Text(settings.tr('Đăng xuất', 'Log out')),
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
