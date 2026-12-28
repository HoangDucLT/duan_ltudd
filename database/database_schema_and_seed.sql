-- ============================================================================
-- CƠ SỞ DỮ LIỆU SQLITE: ỨNG DỤNG QUẢN LÝ CHI TIÊU CÁ NHÂN
-- File tham khảo cấu trúc 4 bảng + dữ liệu mẫu (dùng cho báo cáo hoặc mở bằng
-- DB Browser for SQLite). Khi chạy app Flutter, DatabaseHelper sẽ TỰ ĐỘNG tạo
-- file `quan_ly_chi_tieu.db` và nạp toàn bộ dữ liệu mẫu này trên thiết bị.
-- ============================================================================

PRAGMA foreign_keys = ON;

-- 1. Bảng người dùng (users)
CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  full_name TEXT NOT NULL,
  username TEXT,
  birth_date TEXT NOT NULL DEFAULT '',
  phone TEXT NOT NULL DEFAULT '',
  job TEXT NOT NULL DEFAULT '',
  email TEXT NOT NULL UNIQUE,
  email_verified INTEGER NOT NULL DEFAULT 1,
  password_hash TEXT NOT NULL,
  created_at TEXT NOT NULL
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_users_username_unique
  ON users (username)
  WHERE username IS NOT NULL AND username != '';

-- 1b. Bảng mã xác thực email & khôi phục mật khẩu
CREATE TABLE IF NOT EXISTS email_tokens (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  email TEXT NOT NULL,
  code TEXT NOT NULL,
  purpose TEXT NOT NULL CHECK(purpose IN ('verify_email', 'reset_password')),
  expires_at TEXT NOT NULL,
  used INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL
);

-- 2. Bảng danh mục thu/chi (categories)
CREATE TABLE IF NOT EXISTS categories (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
  icon_code INTEGER NOT NULL,
  color_value INTEGER NOT NULL
);

-- 3. Bảng giao dịch thu/chi (transactions)
CREATE TABLE IF NOT EXISTS transactions (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL,
  category_id INTEGER NOT NULL,
  amount REAL NOT NULL,
  note TEXT,
  date TEXT NOT NULL,
  type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
  FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
  FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE RESTRICT
);

-- 4. Bảng hạn mức ngân sách theo tháng (budgets)
CREATE TABLE IF NOT EXISTS budgets (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL,
  category_id INTEGER NOT NULL,
  limit_amount REAL NOT NULL,
  month_year TEXT NOT NULL,
  UNIQUE(user_id, category_id, month_year),
  FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
  FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE CASCADE
);

-- ============================================================================
-- DỮ LIỆU MẪU
-- ============================================================================

-- 1 tài khoản dùng thử: demo@gmail.com (username: demo) / mật khẩu gốc: 123456
-- (password_hash là mã SHA-256 của chuỗi '123456')
INSERT INTO users (id, full_name, username, email, password_hash, created_at) VALUES
(1, 'Nguyễn Văn An', 'demo', 'demo@gmail.com', '8d969eef6ecad3c29a3a629280e686cf0c3f5d5a86aff3ca12020c923adc6c92', '2026-12-01T08:00:00.000');

-- 8 danh mục mặc định
-- Ghi chú: icon_code thực tế trong app được Dart tự lấy bằng Icons.<tên>.codePoint
INSERT INTO categories (id, name, type, icon_code, color_value) VALUES
(1, 'Ăn uống',   'expense', 0, 4293212469), -- 0xFFE53935
(2, 'Di chuyển', 'expense', 0, 4280191205), -- 0xFF1E88E5
(3, 'Mua sắm',   'expense', 0, 4287505578), -- 0xFF8E24AA
(4, 'Hóa đơn',   'expense', 0, 4294675456), -- 0xFFFB8C00
(5, 'Giải trí',  'expense', 0, 4292352864), -- 0xFFD81B60
(6, 'Lương',     'income',  0, 4282622023), -- 0xFF43A047
(7, 'Thưởng',    'income',  0, 4278234305), -- 0xFF00ACC1
(8, 'Khác',      'expense', 0, 4283723386); -- 0xFF546E7A

-- 12 giao dịch mẫu (9 giao dịch tháng 12/2026 + 3 giao dịch tháng 11/2026)
INSERT INTO transactions (user_id, category_id, amount, note, date, type) VALUES
(1, 6, 8500000, 'Lương thực tập / làm thêm tháng này', '2026-12-01', 'income'),
(1, 7, 1200000, 'Thưởng hoàn thành dự án',             '2026-12-10', 'income'),
(1, 1, 85000,   'Ăn sáng & cà phê',                    '2026-12-26', 'expense'),
(1, 1, 240000,  'Ăn trưa cùng nhóm đồ án',             '2026-12-24', 'expense'),
(1, 2, 150000,  'Đổ xăng xe máy',                      '2026-12-23', 'expense'),
(1, 3, 420000,  'Mua áo sơ mi đi thuyết trình',        '2026-12-21', 'expense'),
(1, 4, 650000,  'Tiền điện, nước và internet',         '2026-12-05', 'expense'),
(1, 5, 180000,  'Xem phim cuối tuần',                  '2026-12-22', 'expense'),
(1, 8, 120000,  'In ấn tài liệu môn học',              '2026-12-25', 'expense'),
(1, 6, 8000000, 'Lương tháng trước',                   '2026-11-01', 'income'),
(1, 1, 1650000, 'Tổng chi ăn uống tháng trước',        '2026-11-15', 'expense'),
(1, 4, 620000,  'Tiền điện nước tháng trước',          '2026-11-05', 'expense');

-- 4 hạn mức ngân sách mẫu cho tháng 2026-12
INSERT INTO budgets (user_id, category_id, limit_amount, month_year) VALUES
(1, 1, 3000000, '2026-12'),
(1, 2, 1000000, '2026-12'),
(1, 3, 1500000, '2026-12'),
(1, 5, 800000,  '2026-12');
