import 'package:flutter/foundation.dart';

import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../services/export_service.dart';
import '../services/stats_budget_dao.dart';

/// Mức độ cảnh báo của một hạn mức ngân sách.
enum BudgetAlertLevel {
  /// Dưới 80% hạn mức.
  safe,

  /// Từ 80% đến 100% hạn mức.
  warning,

  /// Vượt quá 100% hạn mức.
  exceeded,
}

/// Dữ liệu ngân sách đã tính toán sẵn tỷ lệ sử dụng và mức cảnh báo cho UI.
class BudgetStatusItem {
  final BudgetModel budget;
  final String categoryName;
  final int iconCode;
  final int colorValue;
  final double spentAmount;

  const BudgetStatusItem({
    required this.budget,
    required this.categoryName,
    required this.iconCode,
    required this.colorValue,
    required this.spentAmount,
  });

  /// Tỷ lệ đã chi (`spent / limitAmount`). Trả về 0 nếu limit <= 0.
  double get usageRatio {
    if (budget.limitAmount <= 0) return 0;
    return spentAmount / budget.limitAmount;
  }

  /// Phần trăm đã sử dụng (ví dụ: 85.5%).
  double get usagePercent => usageRatio * 100;

  /// Số tiền còn lại (âm nếu đã vượt mức).
  double get remainingAmount => budget.limitAmount - spentAmount;

  /// Phân loại trạng thái cảnh báo theo ngưỡng 80% và 100%.
  BudgetAlertLevel get alertLevel {
    if (usageRatio > 1.0) return BudgetAlertLevel.exceeded;
    if (usageRatio >= 0.8) return BudgetAlertLevel.warning;
    return BudgetAlertLevel.safe;
  }
}

/// Controller quản lý Thống kê & Hạn mức ngân sách (Thành viên 3).
class StatsBudgetController extends ChangeNotifier {
  final StatsBudgetDao _dao = StatsBudgetDao();
  final ExportService _exportService = ExportService();

  int? _userId;
  int _dataRevision = 0;
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String _pieType = 'expense'; // 'expense' hoặc 'income'

  List<CategoryExpenseStat> _categoryExpenses = [];
  List<MonthlyIncomeExpenseStat> _sixMonthsStats = [];
  List<BudgetStatusItem> _budgetItems = [];
  List<CategoryModel> _expenseCategories = [];

  bool _isLoading = false;
  bool _isExporting = false;
  String? _errorMessage;

  // --- Getters ---
  DateTime get selectedMonth => _selectedMonth;

  /// Chuỗi tháng/năm chuẩn `'YYYY-MM'` để truy vấn SQLite và hiển thị.
  String get selectedMonthYear =>
      '${_selectedMonth.year}-${_selectedMonth.month.toString().padLeft(2, '0')}';

  List<CategoryExpenseStat> get categoryExpenses => _categoryExpenses;
  List<MonthlyIncomeExpenseStat> get sixMonthsStats => _sixMonthsStats;
  List<BudgetStatusItem> get budgetItems => _budgetItems;
  List<CategoryModel> get expenseCategories => _expenseCategories;
  String get pieType => _pieType;

  bool get isLoading => _isLoading;
  bool get isExporting => _isExporting;
  String? get errorMessage => _errorMessage;

  /// Tổng tiền theo loại đang chọn của biểu đồ tròn (chi tiêu hoặc thu nhập).
  double get totalPieAmountInMonth => _categoryExpenses.fold(
        0,
        (double sum, CategoryExpenseStat item) => sum + item.totalAmount,
      );

  /// Tổng thu nhập của tháng đang chọn (lấy từ phần tử cuối cùng của thống kê 6 tháng).
  double get totalIncomeInMonth =>
      _sixMonthsStats.isEmpty ? 0 : _sixMonthsStats.last.totalIncome;

  /// Tổng chi tiêu của tháng đang chọn (lấy từ phần tử cuối cùng của thống kê 6 tháng).
  double get totalExpenseInMonth =>
      _sixMonthsStats.isEmpty ? 0 : _sixMonthsStats.last.totalExpense;

  /// Chênh lệch (Thu - Chi) trong tháng đang chọn.
  double get balanceInMonth => totalIncomeInMonth - totalExpenseInMonth;

  /// Số lượng danh mục đã vượt quá 100% ngân sách.
  int get exceededBudgetCount => _budgetItems
      .where((BudgetStatusItem b) => b.alertLevel == BudgetAlertLevel.exceeded)
      .length;

  /// Số lượng danh mục đang ở mức cảnh báo (80% - 100%).
  int get warningBudgetCount => _budgetItems
      .where((BudgetStatusItem b) => b.alertLevel == BudgetAlertLevel.warning)
      .length;

  /// Cập nhật userId khi đăng nhập / đăng xuất (dùng với `ChangeNotifierProxyProvider`).
  void updateUser(int? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _categoryExpenses = [];
    _sixMonthsStats = [];
    _budgetItems = [];
    _errorMessage = null;

    if (_userId != null) {
      Future.microtask(loadAllData);
    } else {
      notifyListeners();
    }
  }

  /// Tải lại khi giao dịch / danh mục thay đổi (`TransactionController.revision`).
  /// Hoãn bằng microtask vì được gọi từ ProxyProvider trong lúc build.
  void syncData(int revision) {
    if (revision == _dataRevision) return;
    _dataRevision = revision;
    if (_userId != null) Future.microtask(loadAllData);
  }

  /// Tải lại toàn bộ dữ liệu thống kê và ngân sách cho [_selectedMonth].
  Future<void> loadAllData() async {
    final int? uid = _userId;
    if (uid == null) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final String monthYear = selectedMonthYear;

      // Chạy song song các truy vấn độc lập để tăng tốc tải màn hình
      final results = await Future.wait([
        _dao.getCategoryStatsInMonth(
          userId: uid,
          monthYear: monthYear,
          type: _pieType,
        ),
        _dao.getLast6MonthsSummary(userId: uid, endMonth: _selectedMonth),
        _dao.getBudgetsWithSpentInMonth(userId: uid, monthYear: monthYear),
        _dao.getExpenseCategories(),
      ]);

      _categoryExpenses = results[0] as List<CategoryExpenseStat>;
      _sixMonthsStats = results[1] as List<MonthlyIncomeExpenseStat>;

      final List<BudgetWithCategoryData> rawBudgets =
          results[2] as List<BudgetWithCategoryData>;
      _budgetItems = rawBudgets
          .map(
            (BudgetWithCategoryData data) => BudgetStatusItem(
              budget: data.budget,
              categoryName: data.categoryName,
              iconCode: data.iconCode,
              colorValue: data.colorValue,
              spentAmount: data.spentAmount,
            ),
          )
          .toList();

      _expenseCategories = results[3] as List<CategoryModel>;
    } catch (e) {
      debugPrint('Lỗi tải dữ liệu thống kê & ngân sách: $e');
      _errorMessage = 'Không thể tải dữ liệu thống kê. Vui lòng thử lại.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Đổi loại biểu đồ tròn (`'expense'` hoặc `'income'`) và tải lại dữ liệu biểu đồ tròn.
  Future<void> setPieType(String type) async {
    if (type == _pieType) return;
    _pieType = type;
    final int? uid = _userId;
    if (uid == null) {
      notifyListeners();
      return;
    }
    try {
      _categoryExpenses = await _dao.getCategoryStatsInMonth(
        userId: uid,
        monthYear: selectedMonthYear,
        type: _pieType,
      );
    } catch (e) {
      debugPrint('Lỗi đổi loại biểu đồ tròn: $e');
    }
    notifyListeners();
  }

  /// Đổi tháng đang chọn và tải lại dữ liệu.
  Future<void> changeMonth(DateTime month) async {
    final DateTime normalized = DateTime(month.year, month.month);
    if (normalized == _selectedMonth) return;
    _selectedMonth = normalized;
    await loadAllData();
  }

  /// Lùi về tháng trước.
  Future<void> previousMonth() =>
      changeMonth(DateTime(_selectedMonth.year, _selectedMonth.month - 1));

  /// Tiến tới tháng sau.
  Future<void> nextMonth() =>
      changeMonth(DateTime(_selectedMonth.year, _selectedMonth.month + 1));

  /// Thêm mới hoặc cập nhật hạn mức chi tiêu cho một danh mục trong tháng đang chọn.
  Future<bool> saveBudget({
    int? budgetId,
    required int categoryId,
    required double limitAmount,
  }) async {
    final int? uid = _userId;
    if (uid == null) return false;

    try {
      final BudgetModel budget = BudgetModel(
        id: budgetId,
        userId: uid,
        categoryId: categoryId,
        limitAmount: limitAmount,
        monthYear: selectedMonthYear,
      );
      await _dao.upsertBudget(budget);
      await loadAllData();
      return true;
    } catch (e) {
      debugPrint('Lỗi lưu ngân sách: $e');
      _errorMessage = 'Không thể lưu hạn mức ngân sách.';
      notifyListeners();
      return false;
    }
  }

  /// Xóa hạn mức ngân sách theo ID.
  Future<bool> deleteBudget(int budgetId) async {
    final int? uid = _userId;
    if (uid == null) return false;

    try {
      await _dao.deleteBudget(budgetId: budgetId, userId: uid);
      await loadAllData();
      return true;
    } catch (e) {
      debugPrint('Lỗi xóa ngân sách: $e');
      _errorMessage = 'Không thể xóa hạn mức ngân sách.';
      notifyListeners();
      return false;
    }
  }

  /// Xuất giao dịch tháng hiện tại ra file CSV và mở hộp thoại chia sẻ.
  /// Trả về số giao dịch đã xuất (0 nếu tháng không có giao dịch, -1 nếu lỗi).
  Future<int> exportCurrentMonthCsv() async {
    final int? uid = _userId;
    if (uid == null) return -1;

    _isExporting = true;
    notifyListeners();

    try {
      return await _exportService.exportMonthTransactionsToCsv(
        userId: uid,
        monthYear: selectedMonthYear,
      );
    } catch (e) {
      debugPrint('Lỗi xuất CSV: $e');
      return -1;
    } finally {
      _isExporting = false;
      notifyListeners();
    }
  }
}
