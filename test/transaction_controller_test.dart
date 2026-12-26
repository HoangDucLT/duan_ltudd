import 'package:flutter_test/flutter_test.dart';
import 'package:quan_ly_chi_tieu/controllers/transaction_controller.dart';
import 'package:quan_ly_chi_tieu/models/category_model.dart';
import 'package:quan_ly_chi_tieu/services/transaction_dao.dart';

class _CategoryDao implements TransactionDao {
  CategoryModel? updated;
  bool fail = false;
  @override
  Future<int> updateCategory(CategoryModel category) async {
    if (fail) throw StateError('write failed');
    updated = category;
    return 1;
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const category = CategoryModel(id: 2, name: 'Ăn uống', type: 'expense',
      iconCode: 1, colorValue: 0xff123456);
  test('updates a category through the DAO', () async {
    final dao = _CategoryDao();
    final controller = TransactionController(dao: dao);
    expect(await controller.updateCategory(category), isTrue);
    expect(dao.updated, same(category));
    expect(controller.revision, 1); // thống kê dựa vào số này để tải lại
    controller.dispose();
  });

  test('reports a failed category update', () async {
    final dao = _CategoryDao()..fail = true;
    final controller = TransactionController(dao: dao);
    expect(await controller.updateCategory(category), isFalse);
    expect(controller.errorMessage, isNotNull);
    expect(controller.revision, 0);
    controller.dispose();
  });

  test('rejects nonpositive transaction amounts without a user', () async {
    final controller = TransactionController(dao: _CategoryDao());
    expect(await controller.addTransaction(categoryId: 2, amount: 0,
      note: '', date: DateTime(2026), type: 'expense'), isFalse);
    controller.dispose();
  });
}
