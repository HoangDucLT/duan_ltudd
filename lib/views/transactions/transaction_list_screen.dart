import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/transaction_controller.dart';
import '../../models/transaction_model.dart';
import 'category_manage_screen.dart';
import 'transaction_widgets.dart';

class TransactionListScreen extends StatelessWidget {
  const TransactionListScreen({super.key});

  String _day(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

  Future<void> _pickRange(
      BuildContext context, TransactionController c) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      initialDateRange: (c.fromDate == null || c.toDate == null)
          ? null
          : DateTimeRange(start: c.fromDate!, end: c.toDate!),
    );
    if (picked != null) c.filterByDate(picked.start, picked.end);
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa giao dịch?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Xóa')),
        ],
      ),
    );
    return yes ?? false;
  }

  Widget _item(
      BuildContext context, TransactionController c, TransactionModel t) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    Widget background(Alignment side) => Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: scheme.errorContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: side,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Icon(Icons.delete, color: scheme.onErrorContainer),
        );

    return Dismissible(
      key: ValueKey(t.id),
      background: background(Alignment.centerLeft),
      secondaryBackground: background(Alignment.centerRight),
      confirmDismiss: (_) => _confirmDelete(context),
      onDismissed: (_) {
        c.deleteTransaction(t.id!);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text('Đã xóa giao dịch.')));
      },
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        color: isDark ? const Color(0xFF132638) : Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFFC2DBD5),
          ),
        ),
        child: Row(
          children: [
            Expanded(child: TransactionTile(t)),
            IconButton(
              tooltip: 'Xóa',
              icon: Icon(
                Icons.delete_outline,
                color: scheme.onSurface.withValues(alpha: 0.72),
              ),
              onPressed: () async {
                if (await _confirmDelete(context)) {
                  await c.deleteTransaction(t.id!);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(content: Text('Đã xóa giao dịch.')),
                      );
                  }
                }
              },
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<TransactionController>();
    final theme = Theme.of(context);
    final categories = c.typeFilter == null
        ? c.categories
        : c.categoriesByType(c.typeFilter!);

    final rows = <Widget>[];
    String? lastDate;
    for (final t in c.filteredTransactions) {
      if (t.date != lastDate) {
        lastDate = t.date;
        rows.add(Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Text(
            _day(DateTime.parse(t.date)),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ));
      }
      rows.add(_item(context, c, t));
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Giao dịch'),
        actions: [
          IconButton(
            tooltip: 'Quản lý danh mục',
            icon: const Icon(Icons.category_outlined),
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const CategoryManageScreen())),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'listFab',
        onPressed: () => openTransactionForm(context),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextFormField(
              initialValue: c.keyword,
              onChanged: c.search,
              decoration: const InputDecoration(
                  hintText: 'Tìm theo ghi chú (không cần dấu)',
                  prefixIcon: Icon(Icons.search)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButton<int?>(
              isExpanded: true,
              value: c.categoryFilter,
              items: [
                const DropdownMenuItem(
                    value: null, child: Text('Tất cả danh mục')),
                for (final cat in categories)
                  DropdownMenuItem(
                    value: cat.id,
                    child: Row(
                      children: [
                        Icon(iconFromCode(cat.iconCode),
                            color: Color(cat.colorValue)),
                        const SizedBox(width: 8),
                        Text(cat.name),
                      ],
                    ),
                  ),
              ],
              onChanged: c.filterByCategory,
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final f in const [
                (null, 'Tất cả'),
                ('income', 'Thu'),
                ('expense', 'Chi')
              ])
                ChoiceChip(
                  label: Text(f.$2),
                  selected: c.typeFilter == f.$1,
                  onSelected: (_) => c.filterByType(f.$1),
                ),
              InputChip(
                avatar: const Icon(Icons.date_range),
                label: Text(c.fromDate == null
                    ? 'Chọn ngày'
                    : '${_day(c.fromDate!)} - ${_day(c.toDate!)}'),
                onPressed: () => _pickRange(context, c),
                onDeleted: c.fromDate == null
                    ? null
                    : () => c.filterByDate(null, null),
              ),
            ],
          ),
          Expanded(
            child: rows.isEmpty
                ? const Center(child: Text('Không có giao dịch'))
                : ListView(
                    padding: const EdgeInsets.only(bottom: 108),
                    children: rows),
          ),
        ],
      ),
    );
  }
}