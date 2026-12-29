import 'package:flutter_test/flutter_test.dart';
import 'package:quan_ly_chi_tieu/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Hiển thị màn hình giới thiệu rồi chuyển sang Đăng nhập', (
    WidgetTester tester,
  ) async {
    // Giả lập SharedPreferences rỗng (chưa có phiên đăng nhập)
    SharedPreferences.setMockInitialValues(<String, Object>{});

    // Khởi chạy ứng dụng gốc
    await tester.pumpWidget(const ExpenseTrackerApp());
    // Chờ Future trong loadTheme() và checkLoginStatus() hoàn tất
    await tester.pumpAndSettle();

    // Kiểm tra màn hình giới thiệu hiển thị đầu tiên
    expect(find.text('Quản lý chi tiêu thông minh'), findsOneWidget);
    expect(find.text('Bỏ qua'), findsOneWidget);

    // Chạm Bỏ qua -> chuyển sang màn hình Đăng nhập
    await tester.tap(find.text('Bỏ qua'));
    await tester.pumpAndSettle();

    // Kiểm tra các thành phần chính trên LoginScreen
    expect(find.text('Chào mừng trở lại!'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('Đăng ký ngay'), findsOneWidget);
  });
}
