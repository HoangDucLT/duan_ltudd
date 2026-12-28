/// Quy tắc tên đăng nhập và cách phân biệt email / username lúc đăng nhập.
class AuthIdentifier {
  static final RegExp _hiddenChars = RegExp(
    r'[\u200B\u200C\u200D\uFEFF\u2060]',
  );
  static final RegExp _allowed = RegExp(r'^[a-z0-9._]+$');
  static final RegExp _badSeparators = RegExp(r'^[._]|[._]$|[._]{2}');

  static const int minLength = 3;
  static const int maxLength = 20;

  /// Có ký tự zero-width (dán từ web, Word...) hay không.
  static bool hasHiddenChars(String value) => _hiddenChars.hasMatch(value);

  /// Cắt hai đầu và chuyển thường. Không xóa khoảng trắng ở giữa hay ký tự ẩn.
  static String normalizeUsername(String value) => value.trim().toLowerCase();

  /// `null` nếu hợp lệ. Kiểm tra trên bản đã cắt hai đầu và chuyển thường.
  static UsernameIssue? validateUsername(String raw) {
    if (hasHiddenChars(raw)) return UsernameIssue.charset;
    final String value = normalizeUsername(raw);
    if (value.isEmpty) return UsernameIssue.empty;
    if (value.contains('@')) return UsernameIssue.atSign;
    if (!_allowed.hasMatch(value)) return UsernameIssue.charset;
    if (value.length < minLength || value.length > maxLength) {
      return UsernameIssue.length;
    }
    if (_badSeparators.hasMatch(value)) return UsernameIssue.separators;
    return null;
  }
}

enum UsernameIssue {
  empty,
  length,
  charset,
  separators,
  atSign,
}

extension UsernameIssueCopy on UsernameIssue {
  String get vi => switch (this) {
        UsernameIssue.empty => 'Nhập tên đăng nhập.',
        UsernameIssue.length => 'Tên đăng nhập cần từ 3 đến 20 ký tự.',
        UsernameIssue.charset =>
          'Chỉ dùng chữ không dấu, số, dấu chấm hoặc gạch dưới.',
        UsernameIssue.separators =>
          'Không bắt đầu hoặc kết thúc bằng dấu chấm hoặc gạch dưới.',
        UsernameIssue.atSign => 'Tên đăng nhập không được chứa @.',
      };

  String get en => switch (this) {
        UsernameIssue.empty => 'Enter a username.',
        UsernameIssue.length => 'Use 3 to 20 characters.',
        UsernameIssue.charset =>
          'Use only letters, numbers, dots, or underscores.',
        UsernameIssue.separators =>
          "Don't start or end with a dot or underscore.",
        UsernameIssue.atSign => "Usernames can't include @.",
      };
}
