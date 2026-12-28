import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../models/user_model.dart';
import '../utils/auth_identifier.dart';
import 'password_hasher.dart';

/// Dịch vụ quản lý cơ sở dữ liệu SQLite cục bộ theo mẫu thiết kế Singleton.
///
/// Đảm bảo toàn bộ ứng dụng chỉ mở DUY NHẤT một kết nối tới database.
class DatabaseHelper {
  // --- Singleton Pattern ---
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  /// Cho phép gọi `DatabaseHelper()` vẫn trả về đúng instance duy nhất.
  factory DatabaseHelper() => instance;

  static const String _databaseName = 'quan_ly_chi_tieu.db';
  // Tăng version để các máy đã chạy bản cũ tự động được nâng cấp schema qua _onUpgrade
  static const int _databaseVersion = 6;

  // Tài khoản dùng thử (seed tự động để nhóm kiểm thử và demo đồ án)
  static const String demoEmail = 'demo@gmail.com';
  static const String demoUsername = 'demo';
  static const String demoPassword = '123456';

  // Tên các bảng (dùng hằng số để tránh gõ sai chính tả)
  static const String tableUsers = 'users';
  static const String tableCategories = 'categories';
  static const String tableTransactions = 'transactions';
  static const String tableBudgets = 'budgets';
  static const String tableEmailTokens = 'email_tokens';

  Database? _database;
  Future<Database>? _openingDatabase;

  /// Lấy đối tượng [Database], tự khởi tạo nếu chưa mở (an toàn khi gọi đồng thời).
  Future<Database> get database async {
    if (_database != null) return _database!;
    _openingDatabase ??= _initDatabase();
    try {
      _database = await _openingDatabase!;
      return _database!;
    } catch (_) {
      // Nếu mở DB lỗi thì xóa future lỗi để lần sau thử mở lại được
      _openingDatabase = null;
      rethrow;
    }
  }

  /// Mở hoặc tạo file SQLite (Android/iOS dùng thư mục thiết bị, Web dùng IndexedDB).
  Future<Database> _initDatabase() async {
    final String fullPath = kIsWeb
        ? _databaseName
        : join(await getDatabasesPath(), _databaseName);

    return openDatabase(
      fullPath,
      version: _databaseVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Bật ràng buộc khóa ngoại (SQLite mặc định tắt foreign_keys).
  Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  /// Khởi tạo 4 bảng và chèn sẵn dữ liệu mặc định khi DB được tạo lần đầu.
  Future<void> _onCreate(Database db, int version) async {
    await _createTables(db);
    await _createUsernameIndex(db);
    await _createPerformanceIndexes(db);
    await _seedDefaultCategories(db);
    await _seedDemoData(db);
  }

  /// Nâng cấp schema / nạp bổ sung dữ liệu mẫu khi người dùng cập nhật từ phiên bản cũ.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Đảm bảo luôn đủ 4 bảng phòng trường hợp DB cũ bị thiếu bảng
    await _createTables(db);
    if (oldVersion < 3) {
      await _addProfileColumns(db);
    }
    if (oldVersion < 4) {
      await _addEmailVerificationColumn(db);
    }
    if (oldVersion < 5) {
      await _addUsernameColumn(db);
    }
    if (oldVersion < 6) {
      await _createPerformanceIndexes(db);
    }
    if (oldVersion < 2) {
      await _seedDemoData(db);
    }
  }

  Future<void> _createPerformanceIndexes(Database db) async {
    final Batch batch = db.batch();
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_tx_user_date ON $tableTransactions (user_id, date DESC, id DESC)',
    );
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_tx_user_type_date ON $tableTransactions (user_id, type, date)',
    );
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_tx_category ON $tableTransactions (category_id)',
    );
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_budgets_user_month ON $tableBudgets (user_id, month_year)',
    );
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_email_tokens_lookup ON $tableEmailTokens (email, purpose, used)',
    );
    await batch.commit(noResult: true);
  }

  Future<void> _addUsernameColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info($tableUsers)');
    final names = columns.map((column) => column['name']).toSet();
    if (!names.contains('username')) {
      await db.execute('ALTER TABLE $tableUsers ADD COLUMN username TEXT');
    }
    await _createUsernameIndex(db);
    // Gán username mặc định cho tài khoản demo cũ nếu chưa có
    await db.update(
      tableUsers,
      {'username': demoUsername},
      where: "email = ? AND (username IS NULL OR username = '')",
      whereArgs: [demoEmail],
    );
  }

  Future<void> _addEmailVerificationColumn(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info($tableUsers)');
    final names = columns.map((column) => column['name']).toSet();
    if (!names.contains('email_verified')) {
      await db.execute(
        'ALTER TABLE $tableUsers ADD COLUMN email_verified INTEGER NOT NULL DEFAULT 1',
      );
    }
  }

  Future<void> _addProfileColumns(Database db) async {
    final columns = await db.rawQuery('PRAGMA table_info($tableUsers)');
    final names = columns.map((column) => column['name']).toSet();
    for (final column in ['birth_date', 'phone', 'job']) {
      if (!names.contains(column)) {
        await db.execute("ALTER TABLE $tableUsers ADD COLUMN $column TEXT NOT NULL DEFAULT ''");
      }
    }
  }

  /// Tạo 4 bảng với `IF NOT EXISTS` để an toàn cho cả tạo mới và nâng cấp.
  Future<void> _createTables(Database db) async {
    // 1. Bảng người dùng (users)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableUsers (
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
      )
    ''');

    // 1b. Bảng mã xác thực email & khôi phục mật khẩu
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableEmailTokens (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT NOT NULL,
        code TEXT NOT NULL,
        purpose TEXT NOT NULL CHECK(purpose IN ('verify_email', 'reset_password')),
        expires_at TEXT NOT NULL,
        used INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    // 2. Bảng danh mục thu/chi (categories)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableCategories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        icon_code INTEGER NOT NULL,
        color_value INTEGER NOT NULL
      )
    ''');

    // 3. Bảng giao dịch thu/chi (transactions)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableTransactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        category_id INTEGER NOT NULL,
        amount REAL NOT NULL,
        note TEXT,
        date TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        FOREIGN KEY (user_id) REFERENCES $tableUsers (id) ON DELETE CASCADE,
        FOREIGN KEY (category_id) REFERENCES $tableCategories (id) ON DELETE RESTRICT
      )
    ''');

    // 4. Bảng hạn mức ngân sách theo tháng (budgets)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableBudgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        category_id INTEGER NOT NULL,
        limit_amount REAL NOT NULL,
        month_year TEXT NOT NULL,
        UNIQUE(user_id, category_id, month_year),
        FOREIGN KEY (user_id) REFERENCES $tableUsers (id) ON DELETE CASCADE,
        FOREIGN KEY (category_id) REFERENCES $tableCategories (id) ON DELETE CASCADE
      )
    ''');
  }

  /// Chỉ gọi khi cột `username` chắc chắn đã tồn tại (tạo mới hoặc sau ALTER TABLE).
  /// Partial unique index: tài khoản cũ / Google chưa có username (NULL) không bị xung đột.
  Future<void> _createUsernameIndex(Database db) async {
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_users_username_unique
      ON $tableUsers (username)
      WHERE username IS NOT NULL AND username != ''
    ''');
  }

  /// Chèn 8 danh mục mặc định bằng [Batch] để thực thi nhanh và an toàn.
  Future<void> _seedDefaultCategories(Database db) async {
    final List<CategoryModel> defaultCategories = [
      CategoryModel(
        name: 'Ăn uống',
        type: 'expense',
        iconCode: Icons.restaurant_rounded.codePoint,
        colorValue: 0xFFE53935,
      ),
      CategoryModel(
        name: 'Di chuyển',
        type: 'expense',
        iconCode: Icons.directions_car_rounded.codePoint,
        colorValue: 0xFF1E88E5,
      ),
      CategoryModel(
        name: 'Mua sắm',
        type: 'expense',
        iconCode: Icons.shopping_bag_rounded.codePoint,
        colorValue: 0xFF8E24AA,
      ),
      CategoryModel(
        name: 'Hóa đơn',
        type: 'expense',
        iconCode: Icons.receipt_long_rounded.codePoint,
        colorValue: 0xFFFB8C00,
      ),
      CategoryModel(
        name: 'Giải trí',
        type: 'expense',
        iconCode: Icons.sports_esports_rounded.codePoint,
        colorValue: 0xFFD81B60,
      ),
      CategoryModel(
        name: 'Lương',
        type: 'income',
        iconCode: Icons.payments_rounded.codePoint,
        colorValue: 0xFF43A047,
      ),
      CategoryModel(
        name: 'Thưởng',
        type: 'income',
        iconCode: Icons.card_giftcard_rounded.codePoint,
        colorValue: 0xFF00ACC1,
      ),
      CategoryModel(
        name: 'Khác',
        type: 'expense',
        iconCode: Icons.category_rounded.codePoint,
        colorValue: 0xFF546E7A,
      ),
    ];

    final Batch batch = db.batch();
    for (final category in defaultCategories) {
      batch.insert(tableCategories, category.toMap());
    }
    await batch.commit(noResult: true);
  }

  /// Chèn dữ liệu mẫu (idempotent - kiểm tra trước khi chèn để không bao giờ bị trùng).
  ///
  /// Bao gồm:
  /// - 1 tài khoản demo: `demo@gmail.com` / mật khẩu `123456`
  /// - 12 giao dịch thu/chi mẫu (tháng hiện tại & tháng trước)
  /// - 4 hạn mức ngân sách mẫu cho tháng hiện tại
  Future<void> _seedDemoData(Database db) async {
    // 1. Lấy map tên danh mục -> id thực tế trong DB (tránh hard-code id)
    List<Map<String, dynamic>> categoryRows =
        await db.query(tableCategories);
    if (categoryRows.isEmpty) {
      await _seedDefaultCategories(db);
      categoryRows = await db.query(tableCategories);
    }
    final Map<String, int> categoryIds = {
      for (final row in categoryRows) row['name'] as String: row['id'] as int,
    };

    // 2. Tạo hoặc lấy tài khoản demo `demo@gmail.com` / username `demo`
    final List<Map<String, dynamic>> existingUsers = await db.query(
      tableUsers,
      columns: ['id', 'username'],
      where: 'email = ?',
      whereArgs: [demoEmail],
      limit: 1,
    );

    final int demoUserId;
    if (existingUsers.isNotEmpty) {
      demoUserId = existingUsers.first['id'] as int;
      final String? existingUsername = existingUsers.first['username'] as String?;
      if (existingUsername == null || existingUsername.isEmpty) {
        await db.update(
          tableUsers,
          {'username': demoUsername},
          where: 'id = ?',
          whereArgs: [demoUserId],
        );
      }
    } else {
      final UserModel demoUser = UserModel(
        fullName: 'Nguyễn Văn An',
        username: demoUsername,
        email: demoEmail,
        passwordHash: await PasswordHasher.hashAsync(demoPassword),
        createdAt: DateTime.now().toIso8601String(),
      );
      demoUserId = await db.insert(tableUsers, demoUser.toMap());
    }

    final DateTime now = DateTime.now();
    final DateTime prevMonth = DateTime(now.year, now.month - 1, 15);
    final String currentMonthYear = _formatYearMonth(now);

    // 3. Chèn 12 giao dịch mẫu nếu tài khoản demo chưa có giao dịch nào
    final List<Map<String, dynamic>> existingTransactions = await db.query(
      tableTransactions,
      columns: ['id'],
      where: 'user_id = ?',
      whereArgs: [demoUserId],
      limit: 1,
    );

    if (existingTransactions.isEmpty) {
      final List<TransactionModel> sampleTransactions = [
        // --- Tháng hiện tại (Thu nhập) ---
        TransactionModel(
          userId: demoUserId,
          categoryId: categoryIds['Lương']!,
          amount: 8500000,
          note: 'Lương thực tập / làm thêm tháng này',
          date: _formatIsoDate(DateTime(now.year, now.month, 1)),
          type: 'income',
        ),
        TransactionModel(
          userId: demoUserId,
          categoryId: categoryIds['Thưởng']!,
          amount: 1200000,
          note: 'Thưởng hoàn thành dự án',
          date: _formatIsoDate(DateTime(now.year, now.month, 10)),
          type: 'income',
        ),
        // --- Tháng hiện tại (Chi tiêu) ---
        TransactionModel(
          userId: demoUserId,
          categoryId: categoryIds['Ăn uống']!,
          amount: 85000,
          note: 'Ăn sáng & cà phê',
          date: _formatIsoDate(now),
          type: 'expense',
        ),
        TransactionModel(
          userId: demoUserId,
          categoryId: categoryIds['Ăn uống']!,
          amount: 240000,
          note: 'Ăn trưa cùng nhóm đồ án',
          date: _formatIsoDate(now.subtract(const Duration(days: 2))),
          type: 'expense',
        ),
        TransactionModel(
          userId: demoUserId,
          categoryId: categoryIds['Di chuyển']!,
          amount: 150000,
          note: 'Đổ xăng xe máy',
          date: _formatIsoDate(now.subtract(const Duration(days: 3))),
          type: 'expense',
        ),
        TransactionModel(
          userId: demoUserId,
          categoryId: categoryIds['Mua sắm']!,
          amount: 420000,
          note: 'Mua áo sơ mi đi thuyết trình',
          date: _formatIsoDate(now.subtract(const Duration(days: 5))),
          type: 'expense',
        ),
        TransactionModel(
          userId: demoUserId,
          categoryId: categoryIds['Hóa đơn']!,
          amount: 650000,
          note: 'Tiền điện, nước và internet',
          date: _formatIsoDate(DateTime(now.year, now.month, 5)),
          type: 'expense',
        ),
        TransactionModel(
          userId: demoUserId,
          categoryId: categoryIds['Giải trí']!,
          amount: 180000,
          note: 'Xem phim cuối tuần',
          date: _formatIsoDate(now.subtract(const Duration(days: 4))),
          type: 'expense',
        ),
        TransactionModel(
          userId: demoUserId,
          categoryId: categoryIds['Khác']!,
          amount: 120000,
          note: 'In ấn tài liệu môn học',
          date: _formatIsoDate(now.subtract(const Duration(days: 1))),
          type: 'expense',
        ),
        // --- Tháng trước (giúp Thành viên 3 vẽ biểu đồ so sánh giữa các tháng) ---
        TransactionModel(
          userId: demoUserId,
          categoryId: categoryIds['Lương']!,
          amount: 8000000,
          note: 'Lương tháng trước',
          date: _formatIsoDate(DateTime(prevMonth.year, prevMonth.month, 1)),
          type: 'income',
        ),
        TransactionModel(
          userId: demoUserId,
          categoryId: categoryIds['Ăn uống']!,
          amount: 1650000,
          note: 'Tổng chi ăn uống tháng trước',
          date: _formatIsoDate(prevMonth),
          type: 'expense',
        ),
        TransactionModel(
          userId: demoUserId,
          categoryId: categoryIds['Hóa đơn']!,
          amount: 620000,
          note: 'Tiền điện nước tháng trước',
          date: _formatIsoDate(DateTime(prevMonth.year, prevMonth.month, 5)),
          type: 'expense',
        ),
      ];

      final Batch batch = db.batch();
      for (final tx in sampleTransactions) {
        batch.insert(tableTransactions, tx.toMap());
      }
      await batch.commit(noResult: true);
    }

    // 4. Chèn 4 hạn mức ngân sách mẫu cho tháng hiện tại nếu chưa có
    final List<Map<String, dynamic>> existingBudgets = await db.query(
      tableBudgets,
      columns: ['id'],
      where: 'user_id = ?',
      whereArgs: [demoUserId],
      limit: 1,
    );

    if (existingBudgets.isEmpty) {
      final List<BudgetModel> sampleBudgets = [
        BudgetModel(
          userId: demoUserId,
          categoryId: categoryIds['Ăn uống']!,
          limitAmount: 3000000,
          monthYear: currentMonthYear,
        ),
        BudgetModel(
          userId: demoUserId,
          categoryId: categoryIds['Di chuyển']!,
          limitAmount: 1000000,
          monthYear: currentMonthYear,
        ),
        BudgetModel(
          userId: demoUserId,
          categoryId: categoryIds['Mua sắm']!,
          limitAmount: 1500000,
          monthYear: currentMonthYear,
        ),
        BudgetModel(
          userId: demoUserId,
          categoryId: categoryIds['Giải trí']!,
          limitAmount: 800000,
          monthYear: currentMonthYear,
        ),
      ];

      final Batch batch = db.batch();
      for (final budget in sampleBudgets) {
        batch.insert(
          tableBudgets,
          budget.toMap(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }
      await batch.commit(noResult: true);
    }
  }

  /// Định dạng ngày thành `YYYY-MM-DD` để lưu vào SQLite và dễ sắp xếp.
  static String _formatIsoDate(DateTime date) {
    final String year = date.year.toString().padLeft(4, '0');
    final String month = date.month.toString().padLeft(2, '0');
    final String day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Định dạng tháng/năm thành `YYYY-MM` cho bảng `budgets`.
  static String _formatYearMonth(DateTime date) {
    final String year = date.year.toString().padLeft(4, '0');
    final String month = date.month.toString().padLeft(2, '0');
    return '$year-$month';
  }

  // ===========================================================================
  // TIỆN ÍCH CHUẨN HÓA EMAIL (băm mật khẩu: xem password_hasher.dart)
  // ===========================================================================

  /// Chuẩn hóa email (xóa khoảng trắng hai đầu, chuyển chữ thường).
  static String normalizeEmail(String email) {
    return email.trim().toLowerCase();
  }

  /// Chuẩn hóa tên đăng nhập (xóa khoảng trắng hai đầu, chuyển chữ thường).
  static String normalizeUsername(String username) {
    return AuthIdentifier.normalizeUsername(username);
  }

  // ===========================================================================
  // CÁC HÀM CRUD CHO BẢNG `users` (Thành viên 1)
  // ===========================================================================

  /// Kiểm tra xem [email] đã tồn tại trong hệ thống hay chưa.
  Future<bool> isEmailExists(String email) async {
    final Database db = await database;
    final String normalizedEmail = normalizeEmail(email);

    final List<Map<String, dynamic>> result = await db.query(
      tableUsers,
      columns: ['id'],
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );
    return result.isNotEmpty;
  }

  /// Kiểm tra xem [username] đã tồn tại trong hệ thống hay chưa.
  Future<bool> isUsernameExists(String username) async {
    final String normalized = normalizeUsername(username);
    if (normalized.isEmpty) return false;
    final Database db = await database;

    final List<Map<String, dynamic>> result = await db.query(
      tableUsers,
      columns: ['id'],
      where: 'username = ?',
      whereArgs: [normalized],
      limit: 1,
    );
    return result.isNotEmpty;
  }

  /// Đăng ký tài khoản người dùng mới.
  ///
  /// Ném [StateError] nếu email hoặc tên đăng nhập đã tồn tại. Trả về [UserModel] đã có `id`.
  Future<UserModel> registerUser({
    required String fullName,
    String username = '',
    required String email,
    required String password,
    bool emailVerified = false,
  }) async {
    final Database db = await database;
    final String normalizedEmail = normalizeEmail(email);
    final String normalizedUsername = normalizeUsername(username);

    // Bước 1: Kiểm tra email & username trùng trước khi chèn
    if (await isEmailExists(normalizedEmail)) {
      throw StateError('Email này đã được đăng ký. Vui lòng dùng email khác.');
    }
    if (normalizedUsername.isNotEmpty) {
      final UsernameIssue? issue = AuthIdentifier.validateUsername(username);
      if (issue != null) {
        throw StateError(issue.vi);
      }
      if (await isUsernameExists(normalizedUsername)) {
        throw StateError(
          'Tên đăng nhập này đã được sử dụng. Vui lòng chọn tên khác.',
        );
      }
    }

    // Bước 2: Băm mật khẩu (PBKDF2 + salt) và tạo UserModel
    final UserModel newUser = UserModel(
      fullName: fullName.trim(),
      username: normalizedUsername,
      email: normalizedEmail,
      emailVerified: emailVerified,
      passwordHash: await PasswordHasher.hashAsync(password),
      createdAt: DateTime.now().toIso8601String(),
    );

    // Bước 3: Chèn vào bảng `users`
    final int insertedId = await db.insert(
      tableUsers,
      newUser.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );

    return newUser.copyWith(id: insertedId);
  }

  /// Kiểm tra đăng nhập bằng [email] (hoặc tên đăng nhập) và [password] gốc.
  ///
  /// Trả về [UserModel] nếu hợp lệ, ngược lại trả về `null`.
  Future<UserModel?> loginUser({
    required String email,
    required String password,
  }) async {
    final Database db = await database;
    final UserModel? user = await getUserByIdentifier(email);
    if (user == null) return null;

    if (!await PasswordHasher.verifyAsync(password, user.passwordHash)) {
      return null;
    }
    if (!PasswordHasher.needsRehash(user.passwordHash)) return user;

    // Cập nhật hash cũ (SHA-256 hoặc PBKDF2 số vòng quá cao) về mức hiện tại
    final String upgraded = await PasswordHasher.hashAsync(password);
    await db.update(
      tableUsers,
      {'password_hash': upgraded},
      where: 'id = ?',
      whereArgs: [user.id],
    );
    return user.copyWith(passwordHash: upgraded);
  }

  /// Lấy thông tin người dùng theo [id] (dùng cho tự động đăng nhập / auto-login).
  Future<UserModel?> getUserById(int id) async {
    final Database db = await database;
    final List<Map<String, dynamic>> result = await db.query(
      tableUsers,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return UserModel.fromMap(result.first);
  }

  /// Lấy thông tin người dùng theo [email].
  Future<UserModel?> getUserByEmail(String email) async {
    final Database db = await database;
    final String normalized = normalizeEmail(email);
    final List<Map<String, dynamic>> result = await db.query(
      tableUsers,
      where: 'email = ?',
      whereArgs: [normalized],
      limit: 1,
    );
    if (result.isEmpty) return null;
    return UserModel.fromMap(result.first);
  }

  /// Lấy thông tin người dùng theo [username].
  Future<UserModel?> getUserByUsername(String username) async {
    final String normalized = normalizeUsername(username);
    if (normalized.isEmpty) return null;
    final Database db = await database;
    final List<Map<String, dynamic>> result = await db.query(
      tableUsers,
      where: 'username = ?',
      whereArgs: [normalized],
      limit: 1,
    );
    if (result.isEmpty) return null;
    return UserModel.fromMap(result.first);
  }

  /// Lấy người dùng theo email hoặc tên đăng nhập.
  ///
  /// Có `@` thì chỉ tìm email (username cũ dạng email chỉ được xét khi không
  /// có tài khoản email trùng). Không có `@` thì chỉ tìm username, không ghép
  /// với phần trước @ của email người khác.
  Future<UserModel?> getUserByIdentifier(String identifier) async {
    final String normalized = normalizeEmail(identifier);
    if (normalized.isEmpty || AuthIdentifier.hasHiddenChars(identifier)) {
      return null;
    }
    if (normalized.contains('@')) {
      final UserModel? byEmail = await getUserByEmail(normalized);
      if (byEmail != null) return byEmail;
      return getUserByUsername(normalized);
    }
    return getUserByUsername(normalized);
  }

  /// Đánh dấu email đã được xác thực (`email_verified = 1`).
  Future<bool> markEmailVerified(String email) async {
    final Database db = await database;
    final String normalized = normalizeEmail(email);
    final int count = await db.update(
      tableUsers,
      {'email_verified': 1},
      where: 'email = ?',
      whereArgs: [normalized],
    );
    return count > 0;
  }

  /// Tạo mã xác thực 6 chữ số cho [email] và [purpose] (`verify_email` hoặc `reset_password`).
  /// Các mã cũ chưa dùng của cùng email & mục đích sẽ bị vô hiệu hóa.
  Future<String> createEmailToken({
    required String email,
    required String purpose,
    Duration ttl = const Duration(minutes: 15),
  }) async {
    final Database db = await database;
    final String normalized = normalizeEmail(email);
    final DateTime now = DateTime.now();
    final String code =
        (100000 + Random.secure().nextInt(900000)).toString();

    await db.update(
      tableEmailTokens,
      {'used': 1},
      where: 'email = ? AND purpose = ? AND used = 0',
      whereArgs: [normalized, purpose],
    );

    await db.insert(tableEmailTokens, {
      'email': normalized,
      'code': code,
      'purpose': purpose,
      'expires_at': now.add(ttl).toIso8601String(),
      'used': 0,
      'created_at': now.toIso8601String(),
    });
    return code;
  }

  /// Kiểm tra và tiêu thụ mã xác thực (chỉ dùng 1 lần, chưa hết hạn).
  Future<bool> verifyAndConsumeEmailToken({
    required String email,
    required String code,
    required String purpose,
    DateTime? now,
  }) async {
    final Database db = await database;
    final String normalized = normalizeEmail(email);
    final String trimmedCode = code.trim();
    if (trimmedCode.isEmpty) return false;

    final List<Map<String, dynamic>> rows = await db.query(
      tableEmailTokens,
      where: 'email = ? AND purpose = ? AND code = ? AND used = 0',
      whereArgs: [normalized, purpose, trimmedCode],
      orderBy: 'id DESC',
      limit: 1,
    );
    if (rows.isEmpty) return false;

    final Map<String, dynamic> token = rows.first;
    final DateTime expiresAt = DateTime.parse(token['expires_at'] as String);
    final DateTime current = now ?? DateTime.now();
    if (current.isAfter(expiresAt)) {
      return false;
    }

    final int updated = await db.update(
      tableEmailTokens,
      {'used': 1},
      where: 'id = ? AND used = 0',
      whereArgs: [token['id']],
    );
    return updated > 0;
  }

  /// Đặt lại mật khẩu theo [email] (dùng cho luồng Quên mật khẩu cục bộ).
  /// Trả về `true` nếu tìm thấy email và cập nhật thành công, `false` nếu không tìm thấy.
  Future<bool> resetPasswordByEmail(String email, String newPassword) async {
    final Database db = await database;
    final String normalized = normalizeEmail(email);
    final int count = await db.update(
      tableUsers,
      {'password_hash': await PasswordHasher.hashAsync(newPassword)},
      where: 'email = ?',
      whereArgs: [normalized],
    );
    return count > 0;
  }

  /// Đăng nhập hoặc tự tạo tài khoản cục bộ từ thông tin xác thực Google thật.
  Future<UserModel> loginOrRegisterWithGoogle({
    required String email,
    required String fullName,
  }) async {
    final Database db = await database;
    final String normalized = normalizeEmail(email);

    final List<Map<String, dynamic>> existing = await db.query(
      tableUsers,
      where: 'email = ?',
      whereArgs: [normalized],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      final UserModel existingUser = UserModel.fromMap(existing.first);
      if (!existingUser.emailVerified) {
        await markEmailVerified(normalized);
        return existingUser.copyWith(emailVerified: true);
      }
      return existingUser;
    }

    final String safeName =
        fullName.trim().isEmpty ? normalized.split('@').first : fullName.trim();
    final Random random = Random.secure();
    final String unusablePassword = base64Encode(
      List<int>.generate(32, (_) => random.nextInt(256)),
    );
    final UserModel newUser = UserModel(
      fullName: safeName,
      email: normalized,
      // Mật khẩu ngẫu nhiên không dùng trực tiếp; người dùng vẫn có thể đặt lại qua Quên mật khẩu
      passwordHash: await PasswordHasher.hashAsync(unusablePassword),
      createdAt: DateTime.now().toIso8601String(),
    );

    final int newId = await db.insert(tableUsers, newUser.toMap());
    return newUser.copyWith(id: newId);
  }

  /// Đổi mật khẩu. Trả về `false` nếu mật khẩu hiện tại không đúng.
  Future<bool> changePassword(
    int userId,
    String currentPassword,
    String newPassword,
  ) async {
    final UserModel? user = await getUserById(userId);
    if (user == null ||
        !await PasswordHasher.verifyAsync(
          currentPassword,
          user.passwordHash,
        )) {
      return false;
    }
    final Database db = await database;
    final int count = await db.update(
      tableUsers,
      {'password_hash': await PasswordHasher.hashAsync(newPassword)},
      where: 'id = ?',
      whereArgs: [userId],
    );
    return count == 1;
  }

  Future<int> updateProfile(int userId, {
    required String fullName,
    required String birthDate,
    required String phone,
    required String job,
  }) async {
    final db = await database;
    return db.update(tableUsers, {
      'full_name': fullName,
      'birth_date': birthDate,
      'phone': phone,
      'job': job,
    }, where: 'id = ?', whereArgs: [userId]);
  }

  Future<int> updateDisplayName(int userId, String name) async {
    final db = await database;
    return db.update(tableUsers, {'full_name': name},
        where: 'id = ?', whereArgs: [userId]);
  }

  /// Cập nhật thông tin người dùng (yêu cầu `user.id != null`).
  Future<int> updateUser(UserModel user) async {
    if (user.id == null) {
      throw ArgumentError('Không thể cập nhật người dùng chưa có id.');
    }
    final Database db = await database;
    return db.update(
      tableUsers,
      user.copyWith(email: normalizeEmail(user.email)).toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  /// Xóa người dùng theo [id] (giao dịch và ngân sách liên quan tự xóa theo CASCADE).
  Future<int> deleteUser(int id) async {
    final Database db = await database;
    return db.delete(
      tableUsers,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ===========================================================================
  // TIỆN ÍCH ĐỌC DANH MỤC (Hỗ trợ nhanh cho Thành viên 2 & 3)
  // ===========================================================================

  /// Lấy danh sách tất cả danh mục, có thể lọc theo [type] (`'income'` / `'expense'`).
  Future<List<CategoryModel>> getCategories({String? type}) async {
    final Database db = await database;
    final List<Map<String, dynamic>> result = await db.query(
      tableCategories,
      where: type != null ? 'type = ?' : null,
      whereArgs: type != null ? [type] : null,
      orderBy: 'id ASC',
    );
    return result.map(CategoryModel.fromMap).toList();
  }

  /// Lấy danh sách giao dịch của một người dùng (mới nhất lên đầu).
  Future<List<TransactionModel>> getTransactionsByUser(int userId) async {
    final Database db = await database;
    final List<Map<String, dynamic>> result = await db.query(
      tableTransactions,
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'date DESC, id DESC',
    );
    return result.map(TransactionModel.fromMap).toList();
  }

  /// Lấy danh sách hạn mức ngân sách của một người dùng (có thể lọc theo `YYYY-MM`).
  Future<List<BudgetModel>> getBudgetsByUser(
    int userId, {
    String? monthYear,
  }) async {
    final Database db = await database;
    final List<Map<String, dynamic>> result = await db.query(
      tableBudgets,
      where: monthYear != null ? 'user_id = ? AND month_year = ?' : 'user_id = ?',
      whereArgs: monthYear != null ? [userId, monthYear] : [userId],
      orderBy: 'id ASC',
    );
    return result.map(BudgetModel.fromMap).toList();
  }

  /// Đóng kết nối database (thường chỉ dùng khi cần reset hoặc kiểm thử).
  Future<void> closeDatabase() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
      _openingDatabase = null;
    }
  }
}
