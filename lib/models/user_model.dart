/// Model đại diện cho một người dùng trong bảng `users`.
class UserModel {
  /// Khóa chính tự tăng trong SQLite (null khi chưa chèn vào DB).
  final int? id;

  /// Họ và tên hiển thị của người dùng.
  final String fullName;

  final String birthDate;
  final String phone;
  final String job;

  /// Tên đăng nhập (duy nhất nếu không rỗng, có thể dùng thay cho email khi đăng nhập).
  final String username;

  /// Địa chỉ email (duy nhất, dùng để đăng nhập).
  final String email;

  /// Đã xác thực địa chỉ email hay chưa.
  final bool emailVerified;

  /// Mật khẩu đã băm bằng PBKDF2 + salt (KHÔNG lưu mật khẩu gốc).
  final String passwordHash;

  /// Thời điểm tạo tài khoản theo chuẩn ISO-8601 (ví dụ: 2026-12-26T09:45:00.000).
  final String createdAt;

  const UserModel({
    this.id,
    required this.fullName,
    this.username = '',
    this.birthDate = '',
    this.phone = '',
    this.job = '',
    required this.email,
    this.emailVerified = true,
    required this.passwordHash,
    required this.createdAt,
  });

  /// Chuyển đổi đối tượng [UserModel] thành [Map] để ghi vào SQLite.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'full_name': fullName,
      'username': username.isEmpty ? null : username,
      'birth_date': birthDate,
      'phone': phone,
      'job': job,
      'email': email,
      'email_verified': emailVerified ? 1 : 0,
      'password_hash': passwordHash,
      'created_at': createdAt,
    };
  }

  /// Tạo đối tượng [UserModel] từ dữ liệu [Map] đọc ra từ SQLite.
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] as int?,
      fullName: map['full_name'] as String,
      username: map['username'] as String? ?? '',
      birthDate: map['birth_date'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      job: map['job'] as String? ?? '',
      email: map['email'] as String,
      emailVerified: (map['email_verified'] as int? ?? 1) == 1,
      passwordHash: map['password_hash'] as String,
      createdAt: map['created_at'] as String,
    );
  }

  /// Tạo bản sao mới với một số thuộc tính được thay đổi.
  UserModel copyWith({
    int? id,
    String? fullName,
    String? username,
    String? birthDate,
    String? phone,
    String? job,
    String? email,
    bool? emailVerified,
    String? passwordHash,
    String? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      birthDate: birthDate ?? this.birthDate,
      phone: phone ?? this.phone,
      job: job ?? this.job,
      email: email ?? this.email,
      emailVerified: emailVerified ?? this.emailVerified,
      passwordHash: passwordHash ?? this.passwordHash,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'UserModel(id: $id, fullName: $fullName, username: $username, email: $email, createdAt: $createdAt)';
  }
}
