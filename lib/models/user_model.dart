/// Model đại diện cho một người dùng trong bảng `users`.
class UserModel {
  /// Khóa chính tự tăng trong SQLite (null khi chưa chèn vào DB).
  final int? id;

  /// Họ và tên hiển thị của người dùng.
  final String fullName;

  /// Địa chỉ email (duy nhất, dùng để đăng nhập).
  final String email;

  /// Mật khẩu đã được mã hóa SHA-256 (KHÔNG lưu mật khẩu gốc).
  final String passwordHash;

  /// Thời điểm tạo tài khoản theo chuẩn ISO-8601 (ví dụ: 2026-12-26T09:45:00.000).
  final String createdAt;

  /// Ngày sinh dạng `yyyy-MM-dd` (chuỗi rỗng nếu chưa cập nhật).
  final String birthDate;

  /// Số điện thoại (chuỗi rỗng nếu chưa cập nhật).
  final String phone;

  /// Nghề nghiệp (chuỗi rỗng nếu chưa cập nhật).
  final String job;

  const UserModel({
    this.id,
    required this.fullName,
    required this.email,
    required this.passwordHash,
    required this.createdAt,
    this.birthDate = '',
    this.phone = '',
    this.job = '',
  });

  /// Chuyển đổi đối tượng [UserModel] thành [Map] để ghi vào SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'password_hash': passwordHash,
      'created_at': createdAt,
      'birth_date': birthDate,
      'phone': phone,
      'job': job,
    };
  }

  /// Tạo đối tượng [UserModel] từ dữ liệu [Map] đọc ra từ SQLite.
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as int?,
      fullName: map['full_name'] as String,
      email: map['email'] as String,
      passwordHash: map['password_hash'] as String,
      createdAt: map['created_at'] as String,
      birthDate: map['birth_date'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      job: map['job'] as String? ?? '',
    );
  }

  /// Tạo bản sao mới với một số thuộc tính được thay đổi.
  UserModel copyWith({
    int? id,
    String? fullName,
    String? email,
    String? passwordHash,
    String? createdAt,
    String? birthDate,
    String? phone,
    String? job,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      passwordHash: passwordHash ?? this.passwordHash,
      createdAt: createdAt ?? this.createdAt,
      birthDate: birthDate ?? this.birthDate,
      phone: phone ?? this.phone,
      job: job ?? this.job,
    );
  }

  @override
  String toString() {
    return 'UserModel(id: $id, fullName: $fullName, email: $email, createdAt: $createdAt)';
  }
}
