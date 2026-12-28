# Ứng dụng Quản lý Chi tiêu Cá nhân (`quan_ly_chi_tieu`)

Ứng dụng quản lý thu chi cá nhân đa nền tảng (Flutter + Dart) theo kiến trúc **MVC + Provider + SQLite**, hỗ trợ cả **Web** và **Mobile (Android/iOS)**.

## Tính năng chính
- **Tài khoản & Bảo mật:**
  - Đăng ký tài khoản mới kèm **xác nhận email** (mã 6 số + liên kết xác nhận qua EmailJS, hết hạn sau 15 phút).
  - Đăng nhập bằng email/mật khẩu (chặn tài khoản chưa xác thực, hỗ trợ **Ghi nhớ đăng nhập**) hoặc **Google Sign-In**.
  - **Quên mật khẩu 2 bước** qua email (nhập email → nhận mã/liên kết khôi phục → đặt mật khẩu mới).
  - Đổi mật khẩu, cập nhật hồ sơ cá nhân.
  - Mã hóa mật khẩu bằng **PBKDF2-HMAC-SHA256** kèm salt riêng.
- **Thu chi & Ngân sách:**
  - Quản lý giao dịch thu/chi và danh mục.
  - Thiết lập hạn mức ngân sách theo tháng và cảnh báo vượt mức.
  - Biểu đồ thống kê thu/chi (`fl_chart`).
  - Xuất báo cáo CSV và chia sẻ (`path_provider`, `share_plus`).
- **Giao diện & Đa ngôn ngữ:**
  - Material 3, hỗ trợ **Light / Dark Mode**.
  - Hỗ trợ 5 ngôn ngữ: Tiếng Việt, Tiếng Anh, Tiếng Trung, Tiếng Nhật, Tiếng Hàn.

## Cấu trúc thư mục
```text
lib/
├── controllers/   # Xử lý logic & trạng thái (Provider / ChangeNotifier)
├── models/        # Các model dữ liệu (User, Transaction, Category, Budget)
├── services/      # SQLite (DatabaseHelper), băm mật khẩu, EmailService, bản dịch
├── views/         # Giao diện (auth, home, transactions, stats, settings)
└── main.dart      # Điểm khởi chạy ứng dụng & cấu hình MultiProvider/Theme
test/              # Unit test & widget test
```

## Tài khoản dùng thử (Demo)
- **Tên đăng nhập:** `demo`
- **Email:** `demo@gmail.com`
- **Mật khẩu:** `123456`

*(Có thể đăng nhập bằng tên đăng nhập hoặc email. Tài khoản demo mặc định đã xác thực email nên đăng nhập thẳng được.)*

## Yêu cầu môi trường
- Flutter SDK (tương thích Dart `>=3.5.0 <4.0.0`)
- Trình duyệt Chrome (nếu chạy Web) hoặc Android Emulator / thiết bị thật

## Cách chạy ứng dụng

1. Cài đặt thư viện:
   ```powershell
   flutter pub get
   ```

2. Chạy trên **Web (Chrome, cổng 5000)**:
   ```powershell
   # Chế độ debug (có hot reload, nhưng chạy chậm hơn)
   flutter run -d chrome --web-port=5000

   # Chạy nhanh hơn khi demo / kiểm tra thực tế
   flutter run -d chrome --web-port=5000 --release
   ```
   *(Hoặc nhấn **F5** trong VS Code — đã cấu hình sẵn cổng 5000 trong `.vscode/launch.json`.)*

3. Chạy trên **Mobile / Emulator**:
   ```powershell
   # Debug
   flutter run

   # Chạy nhanh hơn (mượt như bản phát hành)
   flutter run --profile
   # hoặc
   flutter run --release
   ```

4. Kiểm tra thiết bị đang kết nối (nếu không tự nhận):
   ```powershell
   flutter devices
   ```

5. Build bản phát hành Web / Android:
   ```powershell
   flutter build web --release
   flutter build apk --release
   ```

## Cấu hình EmailJS (xác nhận email & quên mật khẩu)
Ứng dụng sử dụng **EmailJS REST API** thông qua `lib/services/email_service.dart`. Cấu hình mặc định đã được đặt sẵn trong file này; bạn có thể ghi đè khi chạy/build bằng `--dart-define`:

```powershell
flutter run -d chrome --web-port=5000 `
  --dart-define=EMAILJS_SERVICE_ID=your_service_id `
  --dart-define=EMAILJS_TEMPLATE_ID=your_template_id `
  --dart-define=EMAILJS_PUBLIC_KEY=your_public_key
```

Các biến cần có trong EmailJS Template:
- **To Email:** `{{to_email}}`
- **Subject:** `{{subject}}`
- **Nội dung:** `{{to_name}}`, `{{message}}`, `{{code}}`, `{{action_link}}`

*(Nếu truyền giá trị rỗng cho các biến này, dịch vụ sẽ tự chuyển sang chế độ kiểm thử và hiển thị mã 6 số trực tiếp trên hộp thoại.)*

## Kiểm thử & Phân tích mã
```powershell
flutter analyze
flutter test
# Nếu máy ít RAM hoặc gặp lỗi heap khi chạy song song:
flutter test --concurrency=1
```

## Giấy phép
Xem chi tiết tại file [LICENSE](LICENSE).
