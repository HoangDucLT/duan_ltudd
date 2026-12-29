import 'package:flutter/foundation.dart';

import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../services/transaction_dao.dart';

/// Quản lý trạng thái giao dịch và danh mục cho giao diện.
class TransactionController extends ChangeNotifier {
  TransactionController({TransactionDao? dao}) : _dao = dao ?? TransactionDao();

  final TransactionDao _dao;

  int? _userId;
  List<TransactionModel> _transactions = []; // Tất cả giao dịch
  List<TransactionModel> _filtered = []; // Kết quả sau khi lọc
  List<CategoryModel> _categories = [];
  double _totalIncome = 0;
  double _totalExpense = 0;
  bool _isLoading = false;
  String? _errorMessage;
  int _revision = 0;

  /// Tăng sau mỗi lần ghi DB thành công, để thống kê & ngân sách biết mà tải lại.
  int get revision => _revision;

  // Bộ lọc hiện tại
  String _keyword = '';
  String? _typeFilter; // null = tất cả
  int? _categoryFilter;
  DateTime? _from;
  DateTime? _to;
  int _filterRequest = 0; // Bỏ qua kết quả tìm kiếm đã cũ

  List<TransactionModel> get transactions => _transactions;
  List<TransactionModel> get filteredTransactions => _filtered;
  List<TransactionModel> get recentTransactions =>
      _transactions.take(5).toList();
  List<CategoryModel> get categories => _categories;
  double get totalIncome => _totalIncome;
  double get totalExpense => _totalExpense;
  double get balance => _totalIncome - _totalExpense;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get keyword => _keyword;
  String? get typeFilter => _typeFilter;
    int? get categoryFilter => _categoryFilter;
  DateTime? get fromDate => _from;
  DateTime? get toDate => _to;

  List<CategoryModel> categoriesByType(String type) =>
      _categories.where((c) => c.type == type).toList();

  CategoryModel? categoryById(int id) {
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Được gọi mỗi khi đăng nhập / đăng xuất (qua ProxyProvider).
  void updateUser(int? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _transactions = [];
    _filtered = [];
    _totalIncome = 0;
    _totalExpense = 0;
    _keyword = '';
    _typeFilter = null;
    _categoryFilter = null;
    _from = null;
    _to = null;
    // Hoãn lại để không gọi notifyListeners() trong lúc đang build
    Future.microtask(loadData);
  }

  Future<void> loadData() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _refresh();
    } catch (e) {
      debugPrint('Lỗi tải dữ liệu: $e');
      _errorMessage = 'Không tải được dữ liệu.';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _refresh() async {
    final userId = _userId;
    if (userId == null) return;

    // Chạy song song 2 truy vấn độc lập thay vì 5 truy vấn nối tiếp
    final results = await Future.wait([
      _dao.getCategories(),
      _dao.getTransactions(userId),
    ]);
    if (userId != _userId) return; // Đã đổi tài khoản trong lúc chờ

    final categories = results[0] as List<CategoryModel>;
    final all = results[1] as List<TransactionModel>;

    // Tính tổng thu/chi trực tiếp trên RAM từ danh sách đã tải
    double income = 0;
    double expense = 0;
    for (final t in all) {
      if (t.type == 'income') {
        income += t.amount;
      } else if (t.type == 'expense') {
        expense += t.amount;
      }
    }

    _categories = categories;
    _transactions = all;
    _totalIncome = income;
    _totalExpense = expense;
    if (_categoryFilter != null && categoryById(_categoryFilter!) == null) {
      _categoryFilter = null;
    }
    if (!_hasActiveFilter) {
      _filterRequest++;
      _filtered = all;
    } else {
      await _runFilter();
    }
  }

  bool get _hasActiveFilter =>
      _keyword.trim().isNotEmpty ||
      _typeFilter != null ||
      _categoryFilter != null ||
      _from != null ||
      _to != null;

  // ===================== THÊM / SỬA / XÓA =====================

  /// Chạy một thao tác ghi, tải lại dữ liệu. Trả về true nếu thành công.
  Future<bool> _write(Future<void> Function() action) async {
    _errorMessage = null;
    var success = true;
    try {
      await action();
      _revision++;
    } catch (e) {
      debugPrint('Lỗi cơ sở dữ liệu: $e');
      _errorMessage = 'Thao tác thất bại, vui lòng thử lại.';
      success = false;
    }
    await _refresh();
    notifyListeners();
    return success;
  }

  Future<bool> addTransaction({
    required int categoryId,
    required double amount,
    required String note,
    required DateTime date,
    required String type,
  }) async {
    final userId = _userId;
    if (userId == null || amount <= 0) return false;
    return _write(() => _dao.insertTransaction(TransactionModel(
          userId: userId,
          categoryId: categoryId,
          amount: amount,
          note: note.trim(),
          date: TransactionDao.formatDate(date),
          type: type,
        )));
  }

  Future<bool> updateTransaction(TransactionModel t) async {
    if (t.amount <= 0) return false;
    return _write(() => _dao.updateTransaction(t));
  }

  Future<bool> deleteTransaction(int id) async {
    final userId = _userId;
    if (userId == null) return false;
    // Gỡ khỏi danh sách ngay để widget Dismissible không báo lỗi
    _transactions = _transactions.where((t) => t.id != id).toList();
    _filtered = _filtered.where((t) => t.id != id).toList();
    notifyListeners();
    return _write(() => _dao.deleteTransaction(id, userId));
  }

  // ===================== DANH MỤC =====================

   /// Kiểm tra đã có danh mục khác cùng loại, cùng tên chưa.
  bool _isDuplicate(CategoryModel c) {
    final name = c.name.trim().toLowerCase();
    final exists = _categories.any((x) =>
        x.id != c.id && // Bỏ qua chính danh mục đang sửa
        x.type == c.type &&
        x.name.trim().toLowerCase() == name);
    if (exists) _errorMessage = 'Danh mục này đã tồn tại.';
    return exists;
  }

  Future<bool> addCategory(CategoryModel c) async {
    if (_isDuplicate(c)) return false;
    return _write(() => _dao.insertCategory(c));
  }

  Future<bool> updateCategory(CategoryModel c) async {
    if (_isDuplicate(c)) return false;
    return _write(() => _dao.updateCategory(c));
  }

  /// Trả về false nếu không xóa được (xem errorMessage).
  Future<bool> deleteCategory(int id) async {
    var deleted = false;
    final success = await _write(() async {
      deleted = await _dao.deleteCategory(id);
    });
    if (success && !deleted) {
      _errorMessage = 'Danh mục đang có giao dịch, không thể xóa.';
      notifyListeners();
    }
    return deleted;
  }

    // ===================== LỌC & TÌM KIẾM =====================

  Future<void> search(String keyword) {
    _keyword = keyword;
    return _applyFilter();
  }

  Future<void> filterByType(String? type) {
    _typeFilter = type;
    // Bỏ chọn danh mục nếu nó không thuộc loại mới
    if (type != null && categoryById(_categoryFilter ?? -1)?.type != type) {
      _categoryFilter = null;
    }
    return _applyFilter();
  }

  Future<void> filterByCategory(int? categoryId) {
    _categoryFilter = categoryId;
    return _applyFilter();
  }

  Future<void> filterByDate(DateTime? from, DateTime? to) {
    _from = from;
    _to = to;
    return _applyFilter();
  }

  Future<void> _applyFilter() async {
    await _runFilter();
    notifyListeners();
  }

  Future<void> _runFilter() async {
    final userId = _userId;
    if (userId == null) return;
    final request = ++_filterRequest;

    final result = await _dao.getTransactions(
      userId,
      keyword: _keyword,
      type: _typeFilter,
      categoryId: _categoryFilter,
      from: _from,
      to: _to,
    );
    if (request == _filterRequest && userId == _userId) _filtered = result;
  }
}