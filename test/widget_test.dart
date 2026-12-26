import 'package:flutter_test/flutter_test.dart';
import 'package:quan_ly_chi_tieu/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Hiển thị màn hình Đăng nhập khi chưa đăng nhập', (
    WidgetTester tester,
  ) async {
    // Giả lập SharedPreferences rỗng (chưa có phiên đăng nhập)
    SharedPreferences.setMockInitialValues(<String, Object>{});

    // Khởi chạy ứng dụng gốc
    await tester.pumpWidget(const ExpenseTrackerApp());
    // Chờ Future trong loadTheme() và checkLoginStatus() hoàn tất
    await tester.pumpAndSettle();

    // Kiểm tra các thành phần chính trên LoginScreen
    expect(find.text('Chào mừng trở lại!'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('Đăng ký ngay'), findsOneWidget);
  });
}
