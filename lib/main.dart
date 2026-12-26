import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'controllers/auth_controller.dart';
import 'controllers/stats_budget_controller.dart';
import 'controllers/theme_controller.dart';
import 'controllers/transaction_controller.dart';
import 'views/auth/login_screen.dart';
import 'views/main_screen.dart';

void main() {
  // Bắt buộc gọi trước khi sử dụng SharedPreferences / SQLite trong async
  WidgetsFlutterBinding.ensureInitialized();

  // Cấu hình SQLite chạy trên nền Web (Chrome/Edge) bằng IndexedDB + WebAssembly
  // Trên Android/iOS vẫn dùng sqflite gốc bình thường
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }

  runApp(const ExpenseTrackerApp());
}

/// Widget gốc của ứng dụng: khởi tạo MultiProvider, Theme và điều hướng tự động.
class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({super.key});

  // Màu chủ đạo xanh ngọc (Teal) tạo cảm giác tin cậy cho ứng dụng tài chính
  static const Color _seedColor = Color(0xFF00897B);

  /// Cấu hình giao diện Sáng (Light Mode) chuẩn Material 3.
  ThemeData _buildLightTheme() {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surfaceContainerLowest,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: colorScheme.surfaceContainerLowest,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error, width: 1.8),
        ),
      ),
    );
  }

  /// Cấu hình giao diện Tối (Dark Mode) chuẩn Material 3.
  ThemeData _buildDarkTheme() {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error, width: 1.8),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Khởi tạo các Controller dùng chung cho toàn ứng dụng
    // (Thành viên 2 & 3 sẽ thêm TransactionController, BudgetController... tại đây)
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeController>(
          create: (_) => ThemeController()..loadTheme(),
        ),
        ChangeNotifierProvider<AuthController>(
          create: (_) => AuthController()..checkLoginStatus(),
        ),
        ChangeNotifierProxyProvider<AuthController, TransactionController>(
          create: (_) => TransactionController(),
          // Tự tải lại dữ liệu khi đăng nhập / đăng xuất
          update: (_, auth, controller) =>
              controller!..updateUser(auth.currentUser?.id),
        ),
        ChangeNotifierProxyProvider<AuthController, StatsBudgetController>(
          create: (_) => StatsBudgetController(),
          update: (_, auth, controller) =>
              controller!..updateUser(auth.currentUser?.id),
        ),
      ],
      child: Consumer<ThemeController>(
        builder: (
          BuildContext context,
          ThemeController themeController,
          Widget? _,
        ) {
          return MaterialApp(
            title: 'Quản lý chi tiêu cá nhân',
            debugShowCheckedModeBanner: false,
            themeMode: themeController.themeMode,
            theme: _buildLightTheme(),
            darkTheme: _buildDarkTheme(),
            // Điều hướng tự động theo trạng thái đăng nhập (auto-login)
            home: const _AuthGate(),
          );
        },
      ),
    );
  }
}

/// Widget cổng điều hướng: chờ kiểm tra phiên đăng nhập xong rồi chuyển màn hình.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthController>(
      builder: (
        BuildContext context,
        AuthController auth,
        Widget? _,
      ) {
        // Trong lúc đang đọc SharedPreferences & SQLite -> hiển thị màn hình chờ
        if (!auth.isInitialized) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // Đã đăng nhập -> vào MainScreen, chưa đăng nhập -> vào LoginScreen
        return auth.isLoggedIn ? const MainScreen() : const LoginScreen();
      },
    );
  }
}
