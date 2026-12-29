import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/transaction_controller.dart';
import '../../models/transaction_model.dart';
import 'add_edit_transaction_screen.dart';

final _money =
    NumberFormat.currency(locale: 'vi_VN', symbol: '₫', decimalDigits: 0);
String formatMoney(double value) => _money.format(value);

/// Dùng icon hằng để build bản release không lỗi (tree-shake icon).
const List<IconData> categoryIcons = [
  Icons.restaurant_rounded,
  Icons.directions_car_rounded,
  Icons.shopping_bag_rounded,
  Icons.receipt_long_rounded,
  Icons.sports_esports_rounded,
  Icons.payments_rounded,
  Icons.card_giftcard_rounded,
  Icons.category_rounded,
  Icons.home_rounded,
  Icons.school_rounded,
  Icons.favorite_rounded,
  Icons.pets_rounded,
];

IconData iconFromCode(int? code) => categoryIcons.firstWhere(
      (i) => i.codePoint == code,
      orElse: () => Icons.category_rounded,
    );

void openTransactionForm(BuildContext context, [TransactionModel? item]) {
  Navigator.push(
    context,
    MaterialPageRoute(
        builder: (_) => AddEditTransactionScreen(transaction: item)),
  );
}

/// Một dòng giao dịch, chạm vào để sửa.
class TransactionTile extends StatelessWidget {
  const TransactionTile(this.item, {super.key});
  final TransactionModel item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final category =
        context.read<TransactionController>().categoryById(item.categoryId);
    final color = Color(category?.colorValue ?? scheme.primary.toARGB32());

    return ListTile(
      onTap: () => openTransactionForm(context, item),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.16),
        child: Icon(iconFromCode(category?.iconCode), color: color),
      ),
      title: Text(
        category?.name ?? 'Không rõ',
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      subtitle: item.note.isEmpty
          ? null
          : Text(
              item.note,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurface.withValues(alpha: 0.78),
              ),
            ),
      trailing: Text(
        '${item.isIncome ? '+' : '-'}${formatMoney(item.amount)}',
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: item.isIncome ? scheme.tertiary : scheme.error,
        ),
      ),
    );
  }
}