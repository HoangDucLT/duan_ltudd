import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/transaction_controller.dart';
import '../../models/transaction_model.dart';
import 'transaction_widgets.dart';

class AddEditTransactionScreen extends StatefulWidget {
  const AddEditTransactionScreen({super.key, this.transaction});
  final TransactionModel? transaction; // null = thêm mới

  @override
  State<AddEditTransactionScreen> createState() => _FormState();
}

class _FormState extends State<AddEditTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _amount = TextEditingController(
      text: widget.transaction?.amount.toStringAsFixed(0));
  late final _note = TextEditingController(text: widget.transaction?.note);
  late String _type = widget.transaction?.type ?? 'expense';
  late int? _categoryId = widget.transaction?.categoryId;
  late DateTime _date = widget.transaction == null
      ? DateTime.now()
      : DateTime.parse(widget.transaction!.date);
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  void _message(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_categoryId == null) return _message('Vui lòng chọn danh mục');

    final c = context.read<TransactionController>();
    final amount = double.parse(_amount.text);
    final old = widget.transaction;
    setState(() => _saving = true);

    final ok = old == null
        ? await c.addTransaction(
            categoryId: _categoryId!,
            amount: amount,
            note: _note.text,
            date: _date,
            type: _type)
        : await c.updateTransaction(old.copyWith(
            categoryId: _categoryId,
            amount: amount,
            note: _note.text.trim(),
            date: DateFormat('yyyy-MM-dd').format(_date),
            type: _type));

    if (!mounted) return;
    if (ok) return Navigator.pop(context);
    setState(() => _saving = false);
    _message(c.errorMessage ?? 'Không lưu được');
  }

  Future<void> _delete() async {
    final old = widget.transaction;
    if (old?.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa giao dịch?'),
        content: const Text('Bạn có chắc muốn xóa giao dịch này không?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final c = context.read<TransactionController>();
    await c.deleteTransaction(old!.id!);
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories =
        context.watch<TransactionController>().categoriesByType(_type);
    // Tự chọn danh mục đầu tiên khi thêm mới để giảm thao tác cho người dùng
    if (widget.transaction == null &&
        _categoryId == null &&
        categories.isNotEmpty) {
      _categoryId = categories.first.id;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.transaction == null
            ? 'Thêm giao dịch'
            : 'Sửa giao dịch'),
        actions: [
          if (widget.transaction != null)
            IconButton(
              tooltip: 'Xóa giao dịch',
              icon: Icon(
                Icons.delete_outline,
                color: Theme.of(context).colorScheme.error,
              ),
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'expense', label: Text('Chi')),
                ButtonSegment(value: 'income', label: Text('Thu')),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() {
                _type = s.first;
                _categoryId = null;
              }),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _amount,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                  labelText: 'Số tiền', suffixText: '₫'),
              validator: (v) => (double.tryParse(v ?? '') ?? 0) > 0
                  ? null
                  : 'Số tiền phải lớn hơn 0',
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final cat in categories)
                  ChoiceChip(
                    avatar: Icon(iconFromCode(cat.iconCode),
                        color: Color(cat.colorValue)),
                    showCheckmark: false,
                    label: Text(cat.name),
                    selected: _categoryId == cat.id,
                    onSelected: (_) => setState(() => _categoryId = cat.id),
                  ),
              ],
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today),
              title: Text(DateFormat('dd/MM/yyyy').format(_date)),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null && mounted) {
                  setState(() => _date = picked);
                }
              },
            ),
            TextFormField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Ghi chú'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }
}