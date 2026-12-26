import 'package:sqflite/sqflite.dart';

import '../models/budget_model.dart';
import '../models/category_model.dart';
import 'database_helper.dart';

/// Dữ liệu tổng chi tiêu theo từng danh mục trong một tháng (dùng cho PieChart).
class CategoryExpenseStat {
  final int categoryId;
  final String categoryName;
  final int iconCode;
  final int colorValue;
  final double totalAmount;

  const CategoryExpenseStat({
    required this.categoryId,
    required this.categoryName,
    required this.iconCode,
    required this.colorValue,
    required this.totalAmount,
  });
}

/// Dữ liệu tổng Thu và tổng Chi của một tháng (dùng cho BarChart 6 tháng).
class MonthlyIncomeExpenseStat {
  /// Định dạng 'YYYY-MM', ví dụ: '2026-12'.
  final String monthYear;
  final double totalIncome;
  final double totalExpense;

  const MonthlyIncomeExpenseStat({
    required this.monthYear,
    required this.totalIncome,
    required this.totalExpense,
  });
}

/// Dữ liệu một dòng giao dịch kèm tên danh mục để phục vụ xuất file CSV.
class TransactionExportRow {
  final String date;
  final String type;
  final String categoryName;
  final double amount;
  final String note;

  const TransactionExportRow({
    required this.date,
    required this.type,
    required this.categoryName,
    required this.amount,
    required this.note,
  });
}

/// Dữ liệu ngân sách kèm thông tin danh mục và số tiền đã chi thực tế trong tháng.
class BudgetWithCategoryData {
  final BudgetModel budget;
  final String categoryName;
  final int iconCode;
  final int colorValue;
  final double spentAmount;

  const BudgetWithCategoryData({
    required this.budget,
    required this.categoryName,
    required this.iconCode,
    required this.colorValue,
    required this.spentAmount,
  });
}

/// DAO phụ trách truy vấn Thống kê và Ngân sách (Thành viên 3).
class StatsBudgetDao {
  static const String _txTable = DatabaseHelper.tableTransactions;
  static const String _catTable = DatabaseHelper.tableCategories;
  static const String _budgetTable = DatabaseHelper.tableBudgets;

  Future<Database> get _db => DatabaseHelper.instance.database;

  // =========================================================================
  // 1. THỐNG KÊ THEO DANH MỤC (PIECHART: CHI TIÊU / THU NHẬP)
  // =========================================================================

  /// Truy vấn tổng tiền theo từng danh mục trong một tháng (`YYYY-MM`).
  /// [type] nhận `'expense'` (chi tiêu) hoặc `'income'` (thu nhập).
  /// Sắp xếp giảm dần theo số tiền để biểu đồ tròn và chú thích dễ đọc.
  Future<List<CategoryExpenseStat>> getCategoryStatsInMonth({
    required int userId,
    required String monthYear,
    String type = 'expense',
  }) async {
    final Database db = await _db;

    final List<Map<String, dynamic>> rows = await db.rawQuery(
      '''
      SELECT
        c.id AS category_id,
        c.name AS category_name,
        c.icon_code AS icon_code,
        c.color_value AS color_value,
        COALESCE(SUM(t.amount), 0) AS total_amount
      FROM $_txTable t
      INNER JOIN $_catTable c ON t.category_id = c.id
      WHERE t.user_id = ?
        AND t.type = ?
        AND substr(t.date, 1, 7) = ?
      GROUP BY c.id, c.name, c.icon_code, c.color_value
      HAVING total_amount > 0
      ORDER BY total_amount DESC
      ''',
      [userId, type, monthYear],
    );

    return rows.map((Map<String, dynamic> row) {
      return CategoryExpenseStat(
        categoryId: row['category_id'] as int,
        categoryName: row['category_name'] as String,
        iconCode: row['icon_code'] as int,
        colorValue: row['color_value'] as int,
        totalAmount: (row['total_amount'] as num).toDouble(),
      );
    }).toList();
  }

  // =========================================================================
  // 2. THỐNG KÊ THU / CHI 6 THÁNG GẦN NHẤT (BARCHART)
  // =========================================================================

  /// Truy vấn tổng Thu và tổng Chi của 6 tháng liên tiếp tính đến [endMonth].
  /// Luôn trả về đủ 6 phần tử theo thứ tự thời gian tăng dần (tháng nào chưa có
  /// giao dịch sẽ có giá trị 0).
  Future<List<MonthlyIncomeExpenseStat>> getLast6MonthsSummary({
    required int userId,
    required DateTime endMonth,
  }) async {
    final Database db = await _db;

    // Tạo danh sách 6 tháng theo định dạng 'YYYY-MM' từ cũ đến mới
    final List<String> months = List.generate(6, (int index) {
      final DateTime m = DateTime(endMonth.year, endMonth.month - (5 - index));
      return '${m.year}-${m.month.toString().padLeft(2, '0')}';
    });

    final String placeholders = List.filled(months.length, '?').join(', ');

    final List<Map<String, dynamic>> rows = await db.rawQuery(
      '''
      SELECT
        substr(date, 1, 7) AS month_year,
        type,
        COALESCE(SUM(amount), 0) AS total_amount
      FROM $_txTable
      WHERE user_id = ?
        AND substr(date, 1, 7) IN ($placeholders)
      GROUP BY substr(date, 1, 7), type
      ''',
      [userId, ...months],
    );

    // Gom kết quả theo monthYear -> {income, expense}
    final Map<String, double> incomeMap = {};
    final Map<String, double> expenseMap = {};

    for (final Map<String, dynamic> row in rows) {
      final String monthKey = row['month_year'] as String;
      final String type = row['type'] as String;
      final double amount = (row['total_amount'] as num).toDouble();

      if (type == 'income') {
        incomeMap[monthKey] = amount;
      } else if (type == 'expense') {
        expenseMap[monthKey] = amount;
      }
    }

    return months.map((String monthKey) {
      return MonthlyIncomeExpenseStat(
        monthYear: monthKey,
        totalIncome: incomeMap[monthKey] ?? 0,
        totalExpense: expenseMap[monthKey] ?? 0,
      );
    }).toList();
  }

  // =========================================================================
  // 3. TRUY VẤN GIAO DỊCH ĐỂ XUẤT CSV
  // =========================================================================

  /// Lấy toàn bộ giao dịch trong tháng [monthYear] kèm tên danh mục để xuất CSV.
  Future<List<TransactionExportRow>> getTransactionsForExport({
    required int userId,
    required String monthYear,
  }) async {
    final Database db = await _db;

    final List<Map<String, dynamic>> rows = await db.rawQuery(
      '''
      SELECT
        t.date AS date,
        t.type AS type,
        c.name AS category_name,
        t.amount AS amount,
        COALESCE(t.note, '') AS note
      FROM $_txTable t
      INNER JOIN $_catTable c ON t.category_id = c.id
      WHERE t.user_id = ?
        AND substr(t.date, 1, 7) = ?
      ORDER BY t.date DESC, t.id DESC
      ''',
      [userId, monthYear],
    );

    return rows.map((Map<String, dynamic> row) {
      return TransactionExportRow(
        date: row['date'] as String,
        type: row['type'] as String,
        categoryName: row['category_name'] as String,
        amount: (row['amount'] as num).toDouble(),
        note: row['note'] as String,
      );
    }).toList();
  }

  // =========================================================================
  // 4. CRUD BẢNG BUDGETS (HẠN MỨC NGÂN SÁCH)
  // =========================================================================

  /// Lấy danh sách danh mục chi tiêu (`type = 'expense'`) để chọn khi tạo ngân sách.
  Future<List<CategoryModel>> getExpenseCategories() async {
    final Database db = await _db;
    final List<Map<String, dynamic>> rows = await db.query(
      _catTable,
      where: 'type = ?',
      whereArgs: ['expense'],
      orderBy: 'id ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  /// Lấy danh sách ngân sách của người dùng trong tháng [monthYear],
  /// kèm thông tin danh mục và tổng số tiền đã chi thực tế trong tháng đó.
  Future<List<BudgetWithCategoryData>> getBudgetsWithSpentInMonth({
    required int userId,
    required String monthYear,
  }) async {
    final Database db = await _db;

    final List<Map<String, dynamic>> rows = await db.rawQuery(
      '''
      SELECT
        b.id,
        b.user_id,
        b.category_id,
        b.limit_amount,
        b.month_year,
        c.name AS category_name,
        c.icon_code,
        c.color_value,
        COALESCE(
          (
            SELECT SUM(t.amount)
            FROM $_txTable t
            WHERE t.user_id = b.user_id
              AND t.category_id = b.category_id
              AND t.type = 'expense'
              AND substr(t.date, 1, 7) = b.month_year
          ),
          0
        ) AS spent_amount
      FROM $_budgetTable b
      INNER JOIN $_catTable c ON b.category_id = c.id
      WHERE b.user_id = ?
        AND b.month_year = ?
      ORDER BY (spent_amount / b.limit_amount) DESC, c.name ASC
      ''',
      [userId, monthYear],
    );

    return rows.map((Map<String, dynamic> row) {
      return BudgetWithCategoryData(
        budget: BudgetModel.fromMap(row),
        categoryName: row['category_name'] as String,
        iconCode: row['icon_code'] as int,
        colorValue: row['color_value'] as int,
        spentAmount: (row['spent_amount'] as num).toDouble(),
      );
    }).toList();
  }

  /// Thêm mới hoặc cập nhật hạn mức ngân sách.
  /// Nếu đã có ngân sách cho cặp `(user_id, category_id, month_year)` thì cập nhật `limit_amount`.
  Future<int> upsertBudget(BudgetModel budget) async {
    final Database db = await _db;

    if (budget.id != null) {
      return db.update(
        _budgetTable,
        budget.toMap(),
        where: 'id = ? AND user_id = ?',
        whereArgs: [budget.id, budget.userId],
      );
    }

    // Kiểm tra trùng cặp (user_id, category_id, month_year) do bảng có ràng buộc UNIQUE
    final List<Map<String, dynamic>> existing = await db.query(
      _budgetTable,
      columns: ['id'],
      where: 'user_id = ? AND category_id = ? AND month_year = ?',
      whereArgs: [budget.userId, budget.categoryId, budget.monthYear],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      final int existingId = existing.first['id'] as int;
      return db.update(
        _budgetTable,
        {'limit_amount': budget.limitAmount},
        where: 'id = ?',
        whereArgs: [existingId],
      );
    }

    final Map<String, dynamic> data = budget.toMap()..remove('id');
    return db.insert(_budgetTable, data);
  }

  /// Xóa một hạn mức ngân sách theo [budgetId] và [userId].
  Future<int> deleteBudget({
    required int budgetId,
    required int userId,
  }) async {
    final Database db = await _db;
    return db.delete(
      _budgetTable,
      where: 'id = ? AND user_id = ?',
      whereArgs: [budgetId, userId],
    );
  }
}
