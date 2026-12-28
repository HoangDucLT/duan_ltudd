import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/stats_budget_controller.dart';
import '../../controllers/transaction_controller.dart';
import '../stats/budget_screen.dart';
import '../transactions/transaction_widgets.dart';
import '../widgets/app_background.dart';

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
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Trang chủ')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'homeFab',
        onPressed: () => openTransactionForm(context),
        child: const Icon(Icons.add),
      ),
      body: c.isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
              children: [
                // Thẻ tổng quan số dư, thu, chi với dải màu Emerald Lagoon
                Container(
                  decoration: BoxDecoration(
                    gradient: AppGradients.hero(context),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.primary.withValues(alpha: 0.28),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Stack(
                      children: [
                        // Ánh sáng trang trí tinh tế trên góc phải thẻ
                        Positioned(
                          right: -36,
                          top: -42,
                          child: Container(
                            width: 148,
                            height: 148,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.12),
                            ),
                          ),
                        ),
                        Positioned(
                          left: -24,
                          bottom: -48,
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(22),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.account_balance_wallet_outlined,
                                    size: 16,
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Tổng số dư',
                                    style:
                                        theme.textTheme.labelLarge?.copyWith(
                                      color:
                                          Colors.white.withValues(alpha: 0.88),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                formatMoney(c.balance),
                                style: theme.textTheme.headlineMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  Expanded(
                                    child: _HomeStatPill(
                                      icon: Icons.arrow_downward_rounded,
                                      label: 'Tổng thu',
                                      value: formatMoney(c.totalIncome),
                                      iconColor: const Color(0xFF6EE7B7),
                                      textColor: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _HomeStatPill(
                                      icon: Icons.arrow_upward_rounded,
                                      label: 'Tổng chi',
                                      value: formatMoney(c.totalExpense),
                                      iconColor: const Color(0xFFFDA4AF),
                                      textColor: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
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
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (int i = 0;
                            i < c.recentTransactions.length;
                            i++) ...[
                          TransactionTile(c.recentTransactions[i]),
                          if (i < c.recentTransactions.length - 1)
                            Divider(
                              height: 1,
                              indent: 72,
                              endIndent: 16,
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.45),
                            ),
                        ],
                      ],
                    ),
                  ),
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
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
        ),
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
