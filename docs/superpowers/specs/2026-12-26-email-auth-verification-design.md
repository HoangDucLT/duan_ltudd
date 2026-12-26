# Thiết kế: Xác thực Email khi Đăng ký & Khôi phục Mật khẩu qua Email

## Mục tiêu & Lý do
- **Quên mật khẩu:** Người dùng chỉ cần nhập email đã đăng ký, hệ thống gửi email chứa mã/liên kết khôi phục về hòm thư; sau khi xác thực mã/liên kết hợp lệ mới được đặt lại mật khẩu.
- **Đăng ký tài khoản:** Khi tạo tài khoản mới có điền email, hệ thống tạo tài khoản ở trạng thái chưa xác thực email và gửi liên kết/mã xác nhận đến hòm thư. Tài khoản chỉ đăng nhập được sau khi xác nhận email (trừ tài khoản demo có sẵn hoặc tài khoản Google Sign-In đã được Google xác thực).

## Phạm vi & Ràng buộc
- **Không làm:** Không thay đổi kiến trúc lưu trữ SQLite hiện tại, không chuyển sang Firebase Auth hay dựng backend riêng.
- **Ràng buộc nền tảng:** Ứng dụng chạy cả Flutter Web và Mobile (`sqflite` / `sqflite_common_ffi_web`), nên việc gửi email qua HTTP API (EmailJS) cần dùng `package:http` để tương thích đa nền tảng.
- **Chế độ dự phòng:** Khi chưa cấu hình thông số EmailJS (`EMAILJS_SERVICE_ID`, `EMAILJS_TEMPLATE_ID`, `EMAILJS_PUBLIC_KEY`), hệ thống tự chuyển sang chế độ mô phỏng cục bộ (hiển thị thông báo mã/liên kết kiểm thử) để vẫn chạy và kiểm thử được toàn bộ luồng.

## Các hướng đã cân nhắc
1. **Cách 1 — HTTP Email API (EmailJS) + giữ nguyên SQLite (Đã chọn):** Giữ toàn bộ dữ liệu người dùng, giao dịch, ngân sách trong SQLite; thêm bảng/cột quản lý trạng thái xác thực & mã token có thời hạn; gửi email qua HTTP API kèm fallback mô phỏng. Ít thay đổi nhất, chạy cả Web & Mobile.
2. **Cách 2 — Chuyển sang Firebase Authentication:** Đòi hỏi cấu hình Firebase đa nền tảng và viết lại luồng tài khoản đang gắn với `user_id` SQLite.
3. **Cách 3 — Mô phỏng cục bộ hoàn toàn:** Không gửi được email thật tới hòm thư ngoài.

## Thiết kế chi tiết
1. **Cơ sở dữ liệu (`DatabaseHelper` & `UserModel`):**
   - Nâng cấp schema bảng `users` (tăng `dbVersion` lên 4): thêm cột `email_verified INTEGER NOT NULL DEFAULT 1` (các tài khoản cũ/demo/Google mặc định đã xác thực; tài khoản đăng ký mới qua form sẽ là `0`).
   - Thêm bảng `email_tokens`: `id`, `email`, `code` (6 chữ số), `purpose` (`'verify_email'` | `'reset_password'`), `expires_at` (hết hạn sau 15 phút), `used` (`0`/`1`), `created_at`.
2. **Dịch vụ gửi Email (`EmailService`):**
   - Gửi yêu cầu POST tới EmailJS REST API khi đủ cấu hình `--dart-define` (hoặc cấu hình trong service).
   - Nội dung gửi gồm mã 6 số và liên kết (trên Web gắn query `?action=verify-email&email=...&code=...` hoặc `?action=reset-password&email=...&code=...`).
   - Nếu chưa cấu hình EmailJS, trả về kết quả `isSimulated: true` kèm mã/liên kết để UI hiển thị hộp thoại kiểm thử.
3. **Luồng Đăng ký (`RegisterScreen` & `AuthController`):**
   - `register()` tạo user với `email_verified = 0`, tạo token `verify_email`, gọi `EmailService` gửi mail, **không** tự động đăng nhập vào trang chính ngay.
   - Chuyển sang màn hình/hộp thoại **Xác nhận email**: hiển thị email vừa đăng ký, nút **"Gửi lại email"**, ô nhập mã 6 số (hoặc tự điền khi mở từ liên kết trên Web), và nút **"Xác nhận"**. Xác nhận thành công thì cập nhật `email_verified = 1` và đăng nhập vào `MainScreen`.
   - Nếu người dùng thoát ra và đăng nhập lại khi chưa xác thực (`email_verified == 0`), `login()` chặn lại và mở lại bước xác nhận email.
4. **Luồng Quên mật khẩu (`LoginScreen` & `AuthController`):**
   - Bước 1: Hộp thoại **Quên mật khẩu** chỉ hiện ô nhập **Email** và nút **"Gửi mã / liên kết khôi phục"**. Kiểm tra email tồn tại trong SQLite (nếu không tồn tại thì báo lỗi rõ ràng), tạo token `reset_password` và gửi email.
   - Bước 2: Chuyển sang bước nhập **Mã khôi phục** (tự điền nếu mở từ liên kết trên Web) + **Mật khẩu mới** + **Xác nhận mật khẩu mới**. Kiểm tra mã hợp lệ, chưa hết hạn, chưa dùng → cập nhật mật khẩu mới và đánh dấu token đã dùng.

## Phần dành cho bước lập kế hoạch & triển khai
- Thêm `http` vào `pubspec.yaml`.
- Cập nhật `translations.dart` cho các chuỗi song ngữ Việt/Anh mới.
- Viết unit test cho tạo/xác thực/hết hạn token, chặn đăng nhập khi chưa xác thực email, và đặt lại mật khẩu qua mã khôi phục.
