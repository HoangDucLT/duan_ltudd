import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../controllers/settings_controller.dart';
import '../controllers/stats_budget_controller.dart';
import 'home/home_screen.dart';
import 'settings/settings_screen.dart';
import 'stats/budget_screen.dart';
import 'stats/stats_screen.dart';
import 'transactions/transaction_list_screen.dart';
import 'transactions/transaction_widgets.dart';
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
  StatsBudgetController? _statsController;
  String? _lastAlertSignature;
  bool _alertDialogOpen = false;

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
  void didChangeDependencies() {
    super.didChangeDependencies();
    final StatsBudgetController next = context.read<StatsBudgetController>();
    if (_statsController != next) {
      _statsController?.removeListener(_checkBudgetAlerts);
      _statsController = next;
      _statsController!.addListener(_checkBudgetAlerts);
      _checkBudgetAlerts();
    }
  }

  @override
  void dispose() {
    _statsController?.removeListener(_checkBudgetAlerts);
    super.dispose();
  }

  void _checkBudgetAlerts() {
    final StatsBudgetController? controller = _statsController;
    if (controller == null || controller.isLoading || !mounted) return;

    final List<BudgetStatusItem> exceeded = controller.budgetItems
        .where((BudgetStatusItem b) => b.alertLevel == BudgetAlertLevel.exceeded)
        .toList();

    if (exceeded.isEmpty) {
      _lastAlertSignature = null;
      return;
    }

    final String signature =
        '${controller.selectedMonthYear}|${exceeded.map((BudgetStatusItem e) => '${e.budget.categoryId}:${e.spentAmount.toStringAsFixed(0)}:${e.budget.limitAmount.toStringAsFixed(0)}').join(',')}';

    if (signature == _lastAlertSignature || _alertDialogOpen) return;
    _lastAlertSignature = signature;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _alertDialogOpen) return;
      _showBudgetAlertDialog(exceeded, controller.selectedMonthYear);
    });
  }

  Future<void> _showBudgetAlertDialog(
    List<BudgetStatusItem> exceeded,
    String monthYear,
  ) async {
    _alertDialogOpen = true;
    final NumberFormat money =
        NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0);

    final bool? openBudgets = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final ThemeData theme = Theme.of(dialogContext);
        final ColorScheme colorScheme = theme.colorScheme;
        return AlertDialog(
          icon: Icon(
            Icons.warning_amber_rounded,
            color: colorScheme.error,
            size: 36,
          ),
          title: const Text('Cảnh báo vượt hạn mức!'),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340, maxHeight: 280),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tháng $monthYear có ${exceeded.length} danh mục đã vượt hạn mức ngân sách:',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: exceeded.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (BuildContext _, int index) {
                      final BudgetStatusItem item = exceeded[index];
                      final double over =
                          item.spentAmount - item.budget.limitAmount;
                      return Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colorScheme.errorContainer
                              .withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              iconFromCode(item.iconCode),
                              color: Color(item.colorValue),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.categoryName,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Vượt ${money.format(over)} (${item.usagePercent.toStringAsFixed(0)}%)',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colorScheme.error,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Đã hiểu'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Xem ngân sách'),
            ),
          ],
        );
      },
    );

    _alertDialogOpen = false;
    if (openBudgets == true && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const BudgetScreen()),
      );
      if (mounted) {
        _statsController?.loadAllData();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final SettingsController settings = context.watch<SettingsController>();
    final int exceededCount =
        context.watch<StatsBudgetController>().exceededBudgetCount;

    Widget statsIcon(IconData icon) {
      if (exceededCount <= 0) return Icon(icon);
      return Badge.count(
        count: exceededCount,
        child: Icon(icon),
      );
    }

    return Scaffold(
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
              icon: statsIcon(Icons.pie_chart_outline_rounded),
              selectedIcon: statsIcon(Icons.pie_chart_rounded),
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
