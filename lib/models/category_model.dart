/// Model đại diện cho một danh mục thu/chi trong bảng `categories`.
class CategoryModel {
  /// Khóa chính tự tăng trong SQLite (null khi chưa chèn vào DB).
  final int? id;

  /// Tên danh mục (ví dụ: Ăn uống, Di chuyển, Lương...).
  final String name;

  /// Loại danh mục: chỉ nhận `'income'` (thu nhập) hoặc `'expense'` (chi tiêu).
  final String type;

  /// Mã codePoint của Material Icon (ví dụ: Icons.restaurant_rounded.codePoint).
  final int iconCode;

  /// Mã màu dạng ARGB 32-bit (ví dụ: 0xFFE53935).
  final int colorValue;

  const CategoryModel({
    this.id,
    required this.name,
    required this.type,
    required this.iconCode,
    required this.colorValue,
  });

  /// Kiểm tra nhanh xem đây có phải danh mục thu nhập không.
  bool get isIncome => type == 'income';

  /// Kiểm tra nhanh xem đây có phải danh mục chi tiêu không.
  bool get isExpense => type == 'expense';

  /// Chuyển đổi đối tượng [CategoryModel] thành [Map] để ghi vào SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'type': type,
      'icon_code': iconCode,
      'color_value': colorValue,
    };
  }

  /// Tạo đối tượng [CategoryModel] từ dữ liệu [Map] đọc ra từ SQLite.
  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      id: map['id'] as int?,
      name: map['name'] as String,
      type: map['type'] as String,
      iconCode: map['icon_code'] as int,
      colorValue: map['color_value'] as int,
    );
  }

  /// Tạo bản sao mới với một số thuộc tính được thay đổi.
  CategoryModel copyWith({
    int? id,
    String? name,
    String? type,
    int? iconCode,
    int? colorValue,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      iconCode: iconCode ?? this.iconCode,
      colorValue: colorValue ?? this.colorValue,
    );
  }

  @override
  String toString() {
    return 'CategoryModel(id: $id, name: $name, type: $type, iconCode: $iconCode, colorValue: $colorValue)';
  }
}
