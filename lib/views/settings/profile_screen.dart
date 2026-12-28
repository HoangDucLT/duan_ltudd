import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../models/user_model.dart';

/// Màn hình Hồ sơ: ảnh bìa, ảnh đại diện, xem và chỉnh sửa thông tin cá nhân.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const double _coverHeight = 170;
  static const double _avatarRadius = 56;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _birth = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _job = TextEditingController();

  DateTime? _birthDate;
  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    _birth.dispose();
    _phone.dispose();
    _job.dispose();
    super.dispose();
  }

  void _startEditing(UserModel user) {
    _name.text = user.fullName;
    _phone.text = user.phone;
    _job.text = user.job;
    _setBirthDate(DateTime.tryParse(user.birthDate));
    setState(() => _isEditing = true);
  }

  void _setBirthDate(DateTime? date) {
    _birthDate = date;
    _birth.text = date == null ? '' : DateFormat('dd/MM/yyyy').format(date);
  }

  Future<void> _pickBirthDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(2000),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null && mounted) {
      setState(() => _setBirthDate(picked));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final AuthController auth = context.read<AuthController>();
    final SettingsController settings = context.read<SettingsController>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    final bool success = await auth.updateProfile(
      fullName: _name.text,
      birthDate: _birthDate == null
          ? ''
          : DateFormat('yyyy-MM-dd').format(_birthDate!),
      phone: _phone.text,
      job: _job.text,
    );
    if (!mounted) return;

    setState(() {
      _isSaving = false;
      if (success) _isEditing = false;
    });
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          success
              ? settings.tr('Đã cập nhật hồ sơ', 'Profile updated')
              : auth.errorMessage ??
                  settings.tr('Cập nhật thất bại', 'Update failed'),
        ),
      ),
    );
  }

  String _initials(String fullName) {
    final List<String> parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  String _formatDate(String isoDate, String fallback) {
    final DateTime? parsed = DateTime.tryParse(isoDate);
    return parsed == null ? fallback : DateFormat('dd/MM/yyyy').format(parsed);
  }

  /// Ảnh bìa, với ảnh đại diện tròn đè lên ranh giới phía dưới.
  Widget _header(UserModel user) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: _coverHeight + _avatarRadius,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _coverHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [colorScheme.primary, colorScheme.tertiary],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: CircleAvatar(
              radius: _avatarRadius,
              backgroundColor: colorScheme.surface,
              child: CircleAvatar(
                radius: _avatarRadius - 5,
                backgroundColor: colorScheme.primaryContainer,
                child: Text(
                  _initials(user.fullName),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(label, style: Theme.of(context).textTheme.bodySmall),
      subtitle: Text(value, style: Theme.of(context).textTheme.bodyLarge),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    VoidCallback? onTap,
    Widget? suffixIcon,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !_isSaving,
        readOnly: onTap != null,
        onTap: onTap,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }

  Widget _editForm(SettingsController settings, UserModel user) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _field(
            controller: _name,
            label: settings.tr('Họ và tên', 'Full name'),
            icon: Icons.person_outline_rounded,
            validator: (String? value) => (value ?? '').trim().isEmpty
                ? settings.tr('Vui lòng nhập họ tên', 'Please enter your name')
                : null,
          ),
          _field(
            controller: _birth,
            label: settings.tr('Ngày sinh', 'Date of birth'),
            icon: Icons.cake_outlined,
            onTap: _pickBirthDate,
            suffixIcon: _birthDate == null
                ? null
                : IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () => setState(() => _setBirthDate(null)),
                  ),
          ),
          _field(
            controller: _phone,
            label: settings.tr('Số điện thoại', 'Phone number'),
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            validator: (String? value) {
              final String phone = (value ?? '').trim();
              if (phone.isEmpty) return null;
              final int digits = phone.replaceAll(RegExp(r'[^0-9]'), '').length;
              return RegExp(r'^\+?[0-9 ]+$').hasMatch(phone) &&
                      digits >= 9 &&
                      digits <= 15
                  ? null
                  : settings.tr(
                      'Số điện thoại không hợp lệ',
                      'Invalid phone number',
                    );
            },
          ),
          _field(
            controller: _job,
            label: settings.tr('Nghề nghiệp', 'Occupation'),
            icon: Icons.work_outline_rounded,
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TextFormField(
              initialValue: user.email,
              enabled: false,
              decoration: InputDecoration(
                labelText: settings.tr('Email (dùng để đăng nhập)', 'Email (login)'),
                prefixIcon: const Icon(Icons.email_outlined),
              ),
            ),
          ),
          FilledButton.icon(
            onPressed: _isSaving ? null : _save,
            icon: const Icon(Icons.save_rounded),
            label: Text(settings.tr('Lưu thay đổi', 'Save changes')),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed:
                _isSaving ? null : () => setState(() => _isEditing = false),
            child: Text(settings.tr('Hủy', 'Cancel')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final UserModel? user = context.watch<AuthController>().currentUser;
    final SettingsController settings = context.watch<SettingsController>();

    if (user == null) {
      return Scaffold(appBar: AppBar());
    }

    final String notSet = settings.tr('Chưa cập nhật', 'Not set');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing
              ? settings.tr('Chỉnh sửa hồ sơ', 'Edit profile')
              : settings.tr('Hồ sơ', 'Profile'),
        ),
        actions: [
          if (!_isEditing)
            IconButton(
              icon: const Icon(Icons.edit_rounded),
              tooltip: settings.tr('Chỉnh sửa', 'Edit'),
              onPressed: () => _startEditing(user),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            _header(user),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                user.fullName,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: _isEditing
                  ? _editForm(settings, user)
                  : Card(
                      child: Column(
                        children: [
                          _infoTile(
                            Icons.cake_outlined,
                            settings.tr('Ngày sinh', 'Date of birth'),
                            _formatDate(user.birthDate, notSet),
                          ),
                          _infoTile(
                            Icons.phone_outlined,
                            settings.tr('Số điện thoại', 'Phone number'),
                            user.phone.isEmpty ? notSet : user.phone,
                          ),
                          _infoTile(
                            Icons.work_outline_rounded,
                            settings.tr('Nghề nghiệp', 'Occupation'),
                            user.job.isEmpty ? notSet : user.job,
                          ),
                          if (user.username.isNotEmpty)
                            _infoTile(
                              Icons.alternate_email_rounded,
                              settings.tr('Tên đăng nhập', 'Username'),
                              user.username,
                            ),
                          _infoTile(Icons.email_outlined, 'Email', user.email),
                          _infoTile(
                            Icons.tag_rounded,
                            settings.tr('Mã người dùng', 'User ID'),
                            user.id?.toString() ?? '-',
                          ),
                          _infoTile(
                            Icons.event_rounded,
                            settings.tr('Ngày tham gia', 'Joined'),
                            _formatDate(user.createdAt, user.createdAt),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
