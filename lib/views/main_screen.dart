import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/settings_controller.dart';
import 'home/home_screen.dart';
import 'settings/settings_screen.dart';
import 'stats/stats_screen.dart';
import 'transactions/transaction_list_screen.dart';
import 'widgets/app_background.dart';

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
  late final List<Widget> _pages = [
    HomeScreen(
      onViewAllTransactions: () => setState(() => _currentIndex = 1),
    ),
    const TransactionListScreen(),
    const StatsScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final SettingsController settings = context.watch<SettingsController>();

    return Scaffold(
      extendBody: true,
      body: AppBackground(
        child: IndexedStack(
          index: _currentIndex,
          children: _pages,
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.white.withValues(alpha: 0.08)
                  : const Color(0xFFD2E8E3),
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (int index) {
            if (_currentIndex == index) return;
            setState(() {
              _currentIndex = index;
            });
          },
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: settings.tr('Trang chủ', 'Home'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.receipt_long_outlined),
              selectedIcon: const Icon(Icons.receipt_long_rounded),
              label: settings.tr('Giao dịch', 'Transactions'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.pie_chart_outline_rounded),
              selectedIcon: const Icon(Icons.pie_chart_rounded),
              label: settings.tr('Thống kê', 'Statistics'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.settings_outlined),
              selectedIcon: const Icon(Icons.settings_rounded),
              label: settings.tr('Cài đặt', 'Settings'),
            ),
          ],
        ),
      ),
    );
  }
}
