import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/stats_budget_controller.dart';
import '../../models/category_model.dart';
import '../transactions/transaction_widgets.dart';

/// Màn hình Quản lý Hạn mức ngân sách theo tháng (Thành viên 3).
class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  final NumberFormat _currencyFormat =
      NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0);

  /// Mở hộp thoại Thêm hoặc Sửa hạn mức cho một danh mục chi tiêu.
  Future<void> _openBudgetDialog(
    BuildContext context,
    StatsBudgetController controller, {
    BudgetStatusItem? existingItem,
  }) async {
    final List<CategoryModel> categories = controller.expenseCategories;
    if (categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Chưa có danh mục chi tiêu nào.')),
      );
      return;
    }

    int selectedCategoryId =
        existingItem?.budget.categoryId ?? categories.first.id!;
    final TextEditingController amountController = TextEditingController(
      text: existingItem != null
          ? existingItem.budget.limitAmount.toStringAsFixed(0)
          : '',
    );
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setDialogState) {
            return AlertDialog(
              title: Text(
                existingItem == null
                    ? 'Thêm hạn mức ngân sách'
                    : 'Cập nhật hạn mức',
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: selectedCategoryId,
                      decoration: const InputDecoration(
                        labelText: 'Danh mục chi tiêu',
                      ),
                      items: categories.map((CategoryModel cat) {
                        final bool hasExistingBudget = existingItem == null &&
                            controller.budgetItems.any(
                              (b) => b.budget.categoryId == cat.id,
                            );
                        return DropdownMenuItem<int>(
                          value: cat.id,
                          child: Row(
                            children: [
                              Icon(
                                iconFromCode(cat.iconCode),
                                size: 18,
                                color: Color(cat.colorValue),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                hasExistingBudget
                                    ? '${cat.name} (Đã có hạn mức)'
                                    : cat.name,
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: existingItem != null
                          ? null // Khi sửa không đổi danh mục
                          : (int? value) {
                              if (value != null) {
                                setDialogState(
                                    () => selectedCategoryId = value);
                              }
                            },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: amountController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Hạn mức tối đa (VNĐ)',
                        hintText: 'Ví dụ: 3000000',
                        suffixText: '₫',
                      ),
                      validator: (String? value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Vui lòng nhập số tiền hạn mức';
                        }
                        final String normalized =
                            value.replaceAll(RegExp(r'[^0-9]'), '');
                        final double? parsed = double.tryParse(normalized);
                        if (parsed == null || parsed <= 0) {
                          return 'Hạn mức phải lớn hơn 0';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: const Text('Hủy'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final String normalized =
                        amountController.text.replaceAll(RegExp(r'[^0-9]'), '');
                    final double limitAmount = double.parse(normalized);

                    final bool ok = await controller.saveBudget(
                      budgetId: existingItem?.budget.id,
                      categoryId: selectedCategoryId,
                      limitAmount: limitAmount,
                    );
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop(ok);
                    }
                  },
                  child: const Text('Lưu'),
                ),
              ],
            );
          },
        );
      },
    );

    amountController.dispose();

    if (saved == true && mounted) {
      ScaffoldMessenger.of(this.context).showSnackBar(
        const SnackBar(content: Text('Đã lưu hạn mức ngân sách.')),
      );
    }
  }

  /// Xác nhận xóa một hạn mức ngân sách.
  Future<void> _confirmDelete(
    BuildContext context,
    StatsBudgetController controller,
    BudgetStatusItem item,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Text('Xóa hạn mức'),
        content: Text(
          'Bạn có chắc muốn xóa hạn mức cho "${item.categoryName}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );

    if (confirmed == true && item.budget.id != null) {
      await controller.deleteBudget(item.budget.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final StatsBudgetController controller =
        context.watch<StatsBudgetController>();
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('Ngân sách (${controller.selectedMonthYear})'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openBudgetDialog(context, controller),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm hạn mức'),
      ),
      body: controller.isLoading
          ? const Center(child: CircularProgressIndicator())
          : controller.budgetItems.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 56,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Chưa có hạn mức nào trong tháng ${controller.selectedMonthYear}',
                          style: theme.textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Bấm "Thêm hạn mức" để kiểm soát chi tiêu theo từng danh mục.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  itemCount: controller.budgetItems.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (BuildContext context, int index) {
                    final BudgetStatusItem item = controller.budgetItems[index];
                    return _buildBudgetCard(context, controller, item);
                  },
                ),
    );
  }

  /// Thẻ hiển thị từng hạn mức với LinearProgressIndicator đổi màu theo ngưỡng.
  Widget _buildBudgetCard(
    BuildContext context,
    StatsBudgetController controller,
    BudgetStatusItem item,
  ) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;

    // Chọn màu theo 3 mức cảnh báo dựa trên ColorScheme (Light & Dark Mode)
    final Color statusColor;
    final String statusLabel;

    switch (item.alertLevel) {
      case BudgetAlertLevel.safe:
        statusColor = colorScheme.tertiary;
        statusLabel = 'An toàn';
      case BudgetAlertLevel.warning:
        statusColor =
            isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
        statusLabel = 'Cảnh báo';
      case BudgetAlertLevel.exceeded:
        statusColor = colorScheme.error;
        statusLabel = 'Vượt mức';
    }

    final double clampedProgress = item.usageRatio.clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      Color(item.colorValue).withValues(alpha: 0.16),
                  child: Icon(
                    iconFromCode(item.iconCode),
                    color: Color(item.colorValue),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.categoryName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '$statusLabel • ${item.usagePercent.toStringAsFixed(0)}%',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Sửa hạn mức',
                  onPressed: () => _openBudgetDialog(
                    context,
                    controller,
                    existingItem: item,
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
                IconButton(
                  tooltip: 'Xóa hạn mức',
                  onPressed: () => _confirmDelete(context, controller, item),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: colorScheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: clampedProgress,
                minHeight: 10,
                backgroundColor: colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(statusColor),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Đã chi: ${_currencyFormat.format(item.spentAmount)}',
                  style: theme.textTheme.bodySmall,
                ),
                Text(
                  'Hạn mức: ${_currencyFormat.format(item.budget.limitAmount)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            // Hiện thông báo cảnh báo nổi bật nếu vượt hạn mức (> 100%)
            if (item.alertLevel == BudgetAlertLevel.exceeded) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Đã vượt hạn mức ${_currencyFormat.format(item.spentAmount - item.budget.limitAmount)}!',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
