import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/stats_budget_controller.dart';
import '../../controllers/transaction_controller.dart';
import '../stats/budget_screen.dart';
import '../transactions/transaction_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onViewAllTransactions});

  /// Callback chuyển sang tab Giao dịch khi người dùng bấm "Xem tất cả".
  final VoidCallback? onViewAllTransactions;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<TransactionController>();
    final statsController = context.watch<StatsBudgetController>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Trang chủ')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'homeFab',
        onPressed: () => openTransactionForm(context),
        child: const Icon(Icons.add),
      ),
      body: c.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              children: [
                // Thẻ tổng quan số dư, thu, chi
                Card(
                  color: colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tổng số dư',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colorScheme.onPrimaryContainer
                                .withValues(alpha: 0.8),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          formatMoney(c.balance),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _HomeStatPill(
                                icon: Icons.arrow_downward_rounded,
                                label: 'Tổng thu',
                                value: formatMoney(c.totalIncome),
                                iconColor: colorScheme.tertiary,
                                textColor: colorScheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _HomeStatPill(
                                icon: Icons.arrow_upward_rounded,
                                label: 'Tổng chi',
                                value: formatMoney(c.totalExpense),
                                iconColor: colorScheme.error,
                                textColor: colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Cảnh báo ngân sách nếu có danh mục vượt mức hoặc sắp chạm ngưỡng
                if (statsController.exceededBudgetCount > 0 ||
                    statsController.warningBudgetCount > 0) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: statsController.exceededBudgetCount > 0
                        ? colorScheme.errorContainer
                        : colorScheme.secondaryContainer,
                    child: ListTile(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const BudgetScreen(),
                        ),
                      ),
                      leading: Icon(
                        Icons.warning_amber_rounded,
                        color: statsController.exceededBudgetCount > 0
                            ? colorScheme.onErrorContainer
                            : colorScheme.onSecondaryContainer,
                      ),
                      title: Text(
                        statsController.exceededBudgetCount > 0
                            ? 'Có ${statsController.exceededBudgetCount} danh mục vượt ngân sách!'
                            : 'Có ${statsController.warningBudgetCount} danh mục sắp chạm hạn mức',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: statsController.exceededBudgetCount > 0
                              ? colorScheme.onErrorContainer
                              : colorScheme.onSecondaryContainer,
                        ),
                      ),
                      subtitle: Text(
                        'Chạm để xem chi tiết hạn mức tháng ${statsController.selectedMonthYear}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: statsController.exceededBudgetCount > 0
                              ? colorScheme.onErrorContainer
                              : colorScheme.onSecondaryContainer,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Giao dịch gần đây',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (onViewAllTransactions != null &&
                        c.transactions.isNotEmpty)
                      TextButton(
                        onPressed: onViewAllTransactions,
                        child: const Text('Xem tất cả'),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                if (c.recentTransactions.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 40,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Chưa có giao dịch nào',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...c.recentTransactions.map(TransactionTile.new),
              ],
            ),
    );
  }
}

class _HomeStatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;
  final Color textColor;

  const _HomeStatPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: textColor.withValues(alpha: 0.8),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
