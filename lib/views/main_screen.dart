import 'package:flutter/material.dart';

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

  // Giữ danh sách các màn hình con cố định để dùng với IndexedStack
  // (giúp giữ nguyên trạng thái cuộn/lọc khi người dùng chuyển qua lại các tab).
  late final List<Widget> _pages = const [
    _PlaceholderTab(
      title: 'Trang chủ',
      owner: 'Thành viên 2',
      description: 'Hiển thị tổng số dư, thu/chi trong tháng và giao dịch gần đây.',
      icon: Icons.home_rounded,
    ),
    _PlaceholderTab(
      title: 'Giao dịch',
      owner: 'Thành viên 2',
      description: 'Quản lý danh sách giao dịch, thêm/sửa/xóa và lọc theo danh mục.',
      icon: Icons.receipt_long_rounded,
    ),
    _PlaceholderTab(
      title: 'Thống kê',
      owner: 'Thành viên 3',
      description: 'Biểu đồ tròn/cột (fl_chart), hạn mức ngân sách và xuất CSV.',
      icon: Icons.pie_chart_rounded,
    ),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: colorScheme.primary,
        unselectedItemColor: colorScheme.onSurfaceVariant,
        onTap: (int index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home_rounded),
            label: 'Trang chủ',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long_rounded),
            label: 'Giao dịch',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.pie_chart_outline_rounded),
            activeIcon: Icon(Icons.pie_chart_rounded),
            label: 'Thống kê',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings_rounded),
            label: 'Cài đặt',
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

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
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
                    'Tab $title',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Chip(
                    avatar: const Icon(Icons.person_outline, size: 18),
                    label: Text('Phụ trách: $owner'),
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
