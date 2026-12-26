/// Model đại diện cho một giao dịch thu/chi trong bảng `transactions`.
class TransactionModel {
  /// Khóa chính tự tăng trong SQLite (null khi chưa chèn vào DB).
  final int? id;

  /// Khóa ngoại tham chiếu tới `users.id`.
  final int userId;

  /// Khóa ngoại tham chiếu tới `categories.id`.
  final int categoryId;

  /// Số tiền giao dịch (luôn là số dương; phân biệt thu/chi bằng [type]).
  final double amount;

  /// Ghi chú ngắn mô tả giao dịch (có thể để trống).
  final String note;

  /// Ngày thực hiện giao dịch theo định dạng ISO-8601 (ví dụ: 2026-12-26).
  final String date;

  /// Loại giao dịch: `'income'` (thu nhập) hoặc `'expense'` (chi tiêu).
  final String type;

  const TransactionModel({
    this.id,
    required this.userId,
    required this.categoryId,
    required this.amount,
    required this.note,
    required this.date,
    required this.type,
  });

  /// Kiểm tra nhanh đây là giao dịch thu nhập hay không.
  bool get isIncome => type == 'income';

  /// Kiểm tra nhanh đây là giao dịch chi tiêu hay không.
  bool get isExpense => type == 'expense';

  /// Chuyển đổi đối tượng [TransactionModel] thành [Map] để ghi vào SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'category_id': categoryId,
      'amount': amount,
      'note': note,
      'date': date,
      'type': type,
    };
  }

  /// Tạo đối tượng [TransactionModel] từ dữ liệu [Map] đọc ra từ SQLite.
  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      categoryId: map['category_id'] as int,
      // Ép kiểu qua `num` để tránh lỗi nếu SQLite trả về int thay vì double
      amount: (map['amount'] as num).toDouble(),
      note: (map['note'] as String?) ?? '',
      date: map['date'] as String,
      type: map['type'] as String,
    );
  }

  /// Tạo bản sao mới với một số thuộc tính được thay đổi.
  TransactionModel copyWith({
    int? id,
    int? userId,
    int? categoryId,
    double? amount,
    String? note,
    String? date,
    String? type,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      categoryId: categoryId ?? this.categoryId,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      date: date ?? this.date,
      type: type ?? this.type,
    );
  }

  @override
  String toString() {
    return 'TransactionModel(id: $id, userId: $userId, categoryId: $categoryId, amount: $amount, date: $date, type: $type)';
  }
}
