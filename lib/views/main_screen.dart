import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/settings_controller.dart';
import 'settings/settings_screen.dart';

/// Màn hình chính sau khi đăng nhập, chứa `BottomNavigationBar` 4 tab:
/// 1. Trang chủ (Thành viên 2)
/// 2. Giao dịch (Thành viên 2)
/// 3. Thống kê (Thành viên 3)
/// 4. Cài đặt (Thành viên 1)
class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final SettingsController settings = context.watch<SettingsController>();

    final List<Widget> pages = [
      _PlaceholderTab(
        title: settings.tr('Trang chủ', 'Home'),
        owner: settings.tr('Thành viên 2', 'Member 2'),
        description: settings.tr(
          'Hiển thị tổng số dư, thu/chi trong tháng và giao dịch gần đây.',
          'Shows total balance, monthly income/expense, and recent transactions.',
        ),
        icon: Icons.home_rounded,
      ),
      _PlaceholderTab(
        title: settings.tr('Giao dịch', 'Transactions'),
        owner: settings.tr('Thành viên 2', 'Member 2'),
        description: settings.tr(
          'Quản lý danh sách giao dịch, thêm/sửa/xóa và lọc theo danh mục.',
          'Manage transactions: add, edit, delete, and filter by category.',
        ),
        icon: Icons.receipt_long_rounded,
      ),
      _PlaceholderTab(
        title: settings.tr('Thống kê', 'Statistics'),
        owner: settings.tr('Thành viên 3', 'Member 3'),
        description: settings.tr(
          'Biểu đồ tròn/cột (fl_chart), hạn mức ngân sách và xuất CSV.',
          'Pie/bar charts (fl_chart), budget limits, and CSV export.',
        ),
        icon: Icons.pie_chart_rounded,
      ),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: colorScheme.primary,
        unselectedItemColor: colorScheme.onSurfaceVariant,
        onTap: (int index) => setState(() => _currentIndex = index),
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_outlined),
            activeIcon: const Icon(Icons.home_rounded),
            label: settings.tr('Trang chủ', 'Home'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.receipt_long_outlined),
            activeIcon: const Icon(Icons.receipt_long_rounded),
            label: settings.tr('Giao dịch', 'Transactions'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.pie_chart_outline_rounded),
            activeIcon: const Icon(Icons.pie_chart_rounded),
            label: settings.tr('Thống kê', 'Statistics'),
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.settings_outlined),
            activeIcon: const Icon(Icons.settings_rounded),
            label: settings.tr('Cài đặt', 'Settings'),
          ),
        ],
      ),
    );
  }
}

/// Widget tạm (placeholder) cho các tab của Thành viên 2 và Thành viên 3.
class _PlaceholderTab extends StatelessWidget {
  final String title;
  final String owner;
  final String description;
  final IconData icon;

  const _PlaceholderTab({
    required this.title,
    required this.owner,
    required this.description,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final SettingsController settings = context.watch<SettingsController>();

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      size: 40,
                      color: colorScheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    settings.tr('Tab {0}', '{0} Tab').replaceAll('{0}', title),
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Chip(
                    avatar: const Icon(Icons.person_outline, size: 18),
                    label: Text('${settings.tr('Phụ trách', 'Owner')}: $owner'),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    description,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
