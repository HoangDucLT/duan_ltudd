/// Model đại diện cho hạn mức ngân sách theo tháng trong bảng `budgets`.
class BudgetModel {
  /// Khóa chính tự tăng trong SQLite (null khi chưa chèn vào DB).
  final int? id;

  /// Khóa ngoại tham chiếu tới `users.id`.
  final int userId;

  /// Khóa ngoại tham chiếu tới `categories.id`.
  final int categoryId;

  /// Số tiền hạn mức tối đa được phép chi trong tháng.
  final double limitAmount;

  /// Chuỗi tháng/năm áp dụng ngân sách theo định dạng `MM-YYYY` hoặc `YYYY-MM`
  /// (khuyến nghị nhóm thống nhất dùng `YYYY-MM`, ví dụ: `2026-12` để dễ sắp xếp).
  final String monthYear;

  const BudgetModel({
    this.id,
    required this.userId,
    required this.categoryId,
    required this.limitAmount,
    required this.monthYear,
  });

  /// Chuyển đổi đối tượng [BudgetModel] thành [Map] để ghi vào SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'category_id': categoryId,
      'limit_amount': limitAmount,
      'month_year': monthYear,
    };
  }

  /// Tạo đối tượng [BudgetModel] từ dữ liệu [Map] đọc ra từ SQLite.
  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    return BudgetModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      categoryId: map['category_id'] as int,
      // Ép kiểu qua `num` để tránh lỗi nếu SQLite trả về int thay vì double
      limitAmount: (map['limit_amount'] as num).toDouble(),
      monthYear: map['month_year'] as String,
    );
  }

  /// Tạo bản sao mới với một số thuộc tính được thay đổi.
  BudgetModel copyWith({
    int? id,
    int? userId,
    int? categoryId,
    double? limitAmount,
    String? monthYear,
  }) {
    return BudgetModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      categoryId: categoryId ?? this.categoryId,
      limitAmount: limitAmount ?? this.limitAmount,
      monthYear: monthYear ?? this.monthYear,
    );
  }

  @override
  String toString() {
    return 'BudgetModel(id: $id, userId: $userId, categoryId: $categoryId, limitAmount: $limitAmount, monthYear: $monthYear)';
  }
}
