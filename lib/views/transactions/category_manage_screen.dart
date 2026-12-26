import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/transaction_controller.dart';
import '../../models/category_model.dart';
import 'transaction_widgets.dart';

class CategoryManageScreen extends StatelessWidget {
  const CategoryManageScreen({super.key});

  Future<void> _delete(BuildContext context, CategoryModel cat) async {
    final c = context.read<TransactionController>();
    final messenger = ScaffoldMessenger.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Xóa "${cat.name}"?'),
        content: const Text('Hạn mức ngân sách của mục này cũng bị xóa.'),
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
    if (yes != true) return;
    if (!await c.deleteCategory(cat.id!)) {
      messenger.showSnackBar(
          SnackBar(content: Text(c.errorMessage ?? 'Không xóa được')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<TransactionController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Danh mục')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'categoryFab',
        onPressed: () => showDialog(
            context: context, builder: (_) => const _AddCategoryDialog()),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 88),
        children: [
          for (final cat in c.categories)
            ListTile(
              leading: Icon(iconFromCode(cat.iconCode),
                  color: Color(cat.colorValue)),
              title: Text(cat.name),
              subtitle: Text(cat.isIncome ? 'Thu' : 'Chi'),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context, cat),
              ),
            ),
        ],
      ),
    );
  }
}

class _AddCategoryDialog extends StatefulWidget {
  const _AddCategoryDialog();

  @override
  State<_AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<_AddCategoryDialog> {
  final _name = TextEditingController();
  String _type = 'expense';
  IconData _icon = categoryIcons.first;
  Color _color = Colors.primaries.first;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Thêm danh mục'),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            children: [
              TextField(
                controller: _name,
                onChanged: (_) => setState(() {}),
                decoration:
                    const InputDecoration(labelText: 'Tên danh mục'),
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'expense', label: Text('Chi')),
                  ButtonSegment(value: 'income', label: Text('Thu')),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
              Wrap(
                children: [
                  for (final icon in categoryIcons)
                    IconButton(
                      isSelected: _icon == icon,
                      icon: Icon(icon),
                      color: _color,
                      style: _icon == icon
                          ? IconButton.styleFrom(
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .secondaryContainer)
                          : null,
                      onPressed: () => setState(() => _icon = icon),
                    ),
                ],
              ),
              Wrap(
                children: [
                  for (final color in Colors.primaries)
                    IconButton(
                      icon: Icon(
                          _color == color
                              ? Icons.check_circle
                              : Icons.circle,
                          color: color),
                      onPressed: () => setState(() => _color = color),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy')),
        FilledButton(
          onPressed: _name.text.trim().isEmpty
              ? null
              : () {
                  context.read<TransactionController>().addCategory(
                        CategoryModel(
                          name: _name.text.trim(),
                          type: _type,
                          iconCode: _icon.codePoint,
                          colorValue: _color.toARGB32(),
                        ),
                      );
                  Navigator.pop(context);
                },
          child: const Text('Thêm'),
        ),
      ],
    );
  }
}