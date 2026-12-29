import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'controllers/auth_controller.dart';
import 'controllers/settings_controller.dart';
import 'controllers/stats_budget_controller.dart';
import 'controllers/theme_controller.dart';
import 'controllers/transaction_controller.dart';
import 'views/auth/login_screen.dart';
import 'views/main_screen.dart';
import 'views/onboarding/onboarding_screen.dart';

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

  // Bảng màu Emerald Lagoon × Deep Ocean (UI/UX Pro Max):
  // Deep Teal (#0F766E) + Ocean Blue (#0369A1) + Profit Emerald (#059669)
  static const Color _seedColor = Color(0xFF0F766E);
  static const Color _accentGreen = Color(0xFF059669);

  /// Cấu hình giao diện Sáng (Light Mode) chuẩn Material 3.
  ThemeData _buildLightTheme() {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      primary: const Color(0xFF0F766E),
      onPrimary: Colors.white,
      secondary: const Color(0xFF0369A1),
      onSecondary: Colors.white,
      tertiary: _accentGreen,
      onTertiary: Colors.white,
      error: const Color(0xFFDC2626),
      surface: const Color(0xFFF3FAF8),
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      // Nền xanh ngọc dịu mắt, hài hòa với AppBackground
      scaffoldBackgroundColor: const Color(0xFFECFBF7),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: const Color(0xFF0F2A2E),
        elevation: 0,
        titleTextStyle: const TextStyle(
          color: Color(0xFF0F2A2E),
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white.withValues(alpha: 0.88),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(
            color: Color(0xFFD2E8E3),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.86),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: const Color(0xFFCCFBF1),
        iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: Color(0xFF0F766E), size: 24);
          }
          return IconThemeData(color: colorScheme.onSurfaceVariant, size: 23);
        }),
        labelTextStyle:
            WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: Color(0xFF0F766E),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            );
          }
          return TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: const Color(0xFF0F766E),
        foregroundColor: Colors.white,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white.withValues(alpha: 0.78),
        selectedColor: const Color(0xFFCCFBF1),
        side: const BorderSide(color: Color(0xFFD2E8E3)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.82),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFCCE2DD)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.error, width: 1.8),
        ),
      ),
    );
  }

  /// Cấu hình giao diện Tối (Dark Mode) chuẩn Material 3.
  ThemeData _buildDarkTheme() {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF14B8A6),
      primary: const Color(0xFF2DD4BF),
      onPrimary: const Color(0xFF042F2E),
      secondary: const Color(0xFF38BDF8),
      onSecondary: const Color(0xFF082F49),
      tertiary: const Color(0xFF34D399),
      onTertiary: const Color(0xFF022C22),
      error: const Color(0xFFFB7185),
      surface: const Color(0xFF112233),
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFF071A1D),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        foregroundColor: Color(0xFFECFDF5),
        elevation: 0,
        titleTextStyle: TextStyle(
          color: Color(0xFFECFDF5),
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: const Color(0xFF112233).withValues(alpha: 0.84),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: Colors.white.withValues(alpha: 0.09),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF0B1C28).withValues(alpha: 0.9),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: const Color(0xFF14B8A6).withValues(alpha: 0.24),
        iconTheme: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: Color(0xFF2DD4BF), size: 24);
          }
          return IconThemeData(color: colorScheme.onSurfaceVariant, size: 23);
        }),
        labelTextStyle:
            WidgetStateProperty.resolveWith((Set<WidgetState> states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: Color(0xFF2DD4BF),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            );
          }
          return TextStyle(
            color: colorScheme.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          );
        }),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: const Color(0xFF2DD4BF),
        foregroundColor: const Color(0xFF042F2E),
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFF132638).withValues(alpha: 0.8),
        selectedColor: const Color(0xFF14B8A6).withValues(alpha: 0.26),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF0E1F2E).withValues(alpha: 0.85),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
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
        ChangeNotifierProvider<SettingsController>(
          create: (_) => SettingsController()..loadSettings(),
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
        ChangeNotifierProxyProvider2<AuthController, TransactionController,
            StatsBudgetController>(
          create: (_) => StatsBudgetController(),
          update: (_, auth, transactions, controller) => controller!
            ..updateUser(auth.currentUser?.id)
            ..syncData(transactions.revision),
        ),
      ],
      child: Consumer2<ThemeController, SettingsController>(
        builder: (
          BuildContext context,
          ThemeController themeController,
          SettingsController settings,
          Widget? _,
        ) {
          return MaterialApp(
            title: settings.tr(
              'Quản lý chi tiêu cá nhân',
              'Personal Expense Tracker',
            ),
            builder: (BuildContext context, Widget? child) {
              final MediaQueryData mq = MediaQuery.of(context);
              return MediaQuery(
                data: mq.copyWith(
                  textScaler: TextScaler.linear(
                    mq.textScaler.scale(1.0) * settings.fontScale,
                  ),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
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

/// Widget cổng điều hướng: hiển thị màn hình giới thiệu khi mở app,
/// sau đó chuyển sang MainScreen (nếu đã đăng nhập) hoặc LoginScreen.
class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _introDone = false;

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

        if (!_introDone) {
          return OnboardingScreen(
            onFinish: () => setState(() => _introDone = true),
          );
        }

        // Đã đăng nhập -> vào MainScreen, chưa đăng nhập -> vào LoginScreen
        return auth.isLoggedIn ? const MainScreen() : const LoginScreen();
      },
    );
  }
}
