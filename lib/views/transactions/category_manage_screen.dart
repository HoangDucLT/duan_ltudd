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
            context: context, builder: (_) => const _CategoryDialog()),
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
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Sửa',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) => _CategoryDialog(category: cat),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Xóa',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(context, cat),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({this.category});

  final CategoryModel? category;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final TextEditingController _name;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final category = widget.category;
    _name = TextEditingController(text: category?.name ?? '');
    if (category != null) {
      _type = category.type;
      _icon = iconFromCode(category.iconCode);
      _color = Color(category.colorValue);
    }
  }

  String _type = 'expense';
  IconData _icon = categoryIcons.first;
  Color _color = Colors.primaries.first;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final controller = context.read<TransactionController>();
    final category = CategoryModel(
      id: widget.category?.id,
      name: _name.text.trim(),
      type: _type,
      iconCode: _icon.codePoint,
      colorValue: _color.toARGB32(),
    );
    setState(() => _saving = true);
    final success = widget.category == null
        ? await controller.addCategory(category)
        : await controller.updateCategory(category);
    if (!mounted) return;
    if (success) {
      Navigator.pop(context);
    } else {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.errorMessage ?? 'Không lưu được')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.category == null ? 'Thêm danh mục' : 'Sửa danh mục'),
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
                onSelectionChanged: widget.category == null
                    ? (s) => setState(() => _type = s.first)
                    : null,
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
          onPressed: _name.text.trim().isEmpty || _saving
              ? null
              : _save,
          child: Text(widget.category == null ? 'Thêm' : 'Lưu'),
        ),
      ],
    );
  }
}