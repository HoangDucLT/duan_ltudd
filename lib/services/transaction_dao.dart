import 'package:sqflite/sqflite.dart';

import '../models/category_model.dart';
import '../models/transaction_model.dart';
import 'database_helper.dart';

/// Truy vấn SQLite cho giao dịch và danh mục (phần của Thành viên 2).
class TransactionDao {
  static const String _tx = DatabaseHelper.tableTransactions;
  static const String _cat = DatabaseHelper.tableCategories;

  Future<Database> get _db => DatabaseHelper.instance.database;

  // ===================== GIAO DỊCH =====================

  Future<int> insertTransaction(TransactionModel t) async {
    final db = await _db;
    return db.insert(_tx, t.toMap());
  }

    /// Lấy giao dịch của một người dùng, mới nhất lên đầu.
  Future<List<TransactionModel>> getTransactions(
    int userId, {
    String? keyword,
    String? type,
    int? categoryId,
    DateTime? from,
    DateTime? to,
  }) async {
    final db = await _db;
    final where = <String>['user_id = ?'];
    final args = <Object>[userId];

    if (type != null) {
      where.add('type = ?');
      args.add(type);
    }
    if (categoryId != null) {
      where.add('category_id = ?');
      args.add(categoryId);
    }
    if (from != null) {
      where.add('date >= ?');
      args.add(formatDate(from));
    }
    if (to != null) {
      where.add('date <= ?');
      args.add(formatDate(to));
    }

    final rows = await db.query(
      _tx,
      where: where.join(' AND '),
      whereArgs: args,
      orderBy: 'date DESC, id DESC',
    );
    var list = rows.map(TransactionModel.fromMap).toList();

        // Tìm không dấu trong cả ghi chú và tên danh mục
    final key = removeDiacritics(keyword?.trim() ?? '');
    if (key.isNotEmpty) {
      // Lấy id các danh mục có tên khớp từ khóa
      final matchedIds = (await getCategories())
          .where((c) => removeDiacritics(c.name).contains(key))
          .map((c) => c.id)
          .toSet();
      list = list
          .where((t) =>
              matchedIds.contains(t.categoryId) ||
              removeDiacritics(t.note).contains(key))
          .toList();
    }
    return list;
  }

  /// Chuyển chuỗi về chữ thường và bỏ dấu tiếng Việt.
  static String removeDiacritics(String text) {
    const groups = {
      'a': 'àáạảãâầấậẩẫăằắặẳẵ',
      'e': 'èéẹẻẽêềếệểễ',
      'i': 'ìíịỉĩ',
      'o': 'òóọỏõôồốộổỗơờớợởỡ',
      'u': 'ùúụủũưừứựửữ',
      'y': 'ỳýỵỷỹ',
      'd': 'đ',
    };
    var result = text.toLowerCase();
    groups.forEach((plain, marked) {
      result = result.replaceAll(RegExp('[$marked]'), plain);
    });
    // Bỏ dấu rời (một số bộ gõ tạo ra)
    return result.replaceAll(RegExp(r'[\u0300-\u036f]'), '');
  }
    Future<int> updateTransaction(TransactionModel t) async {
    final db = await _db;
    return db.update(
      _tx,
      t.toMap(),
      where: 'id = ? AND user_id = ?',
      whereArgs: [t.id, t.userId],
    );
  }

  Future<int> deleteTransaction(int id, int userId) async {
    final db = await _db;
    return db.delete(
      _tx,
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }
  // ===================== TỔNG KẾT =====================

  Future<double> _sumByType(int userId, String type) async {
    final db = await _db;
    final rows = await db.rawQuery(
      'SELECT SUM(amount) AS total FROM $_tx WHERE user_id = ? AND type = ?',
      [userId, type],
    );
    // SUM trả về null khi chưa có giao dịch nào
    return (rows.first['total'] as num?)?.toDouble() ?? 0;
  }

  Future<double> getTotalIncome(int userId) => _sumByType(userId, 'income');

  Future<double> getTotalExpense(int userId) => _sumByType(userId, 'expense');

  Future<double> getBalance(int userId) async =>
      await getTotalIncome(userId) - await getTotalExpense(userId);

  // ===================== DANH MỤC =====================
  // Lưu ý: bảng categories không có user_id nên danh mục dùng chung.

  Future<List<CategoryModel>> getCategories({String? type}) =>
      DatabaseHelper.instance.getCategories(type: type);

  Future<int> insertCategory(CategoryModel c) async {
    final db = await _db;
    return db.insert(_cat, c.toMap());
  }

  Future<int> updateCategory(CategoryModel c) async {
    final db = await _db;
    return db.update(_cat, c.toMap(), where: 'id = ?', whereArgs: [c.id]);
  }

  /// Trả về false nếu danh mục đang có giao dịch nên không được xóa.
  Future<bool> deleteCategory(int id) async {
    final db = await _db;
    final used = await db.query(
      _tx,
      columns: ['id'],
      where: 'category_id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (used.isNotEmpty) return false;

    await db.delete(_cat, where: 'id = ?', whereArgs: [id]);
    return true;
  }

  /// Định dạng ngày thành YYYY-MM-DD, giống cách DatabaseHelper đang lưu.
  static String formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
} 