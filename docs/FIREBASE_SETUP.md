# Firebase: cấu hình đăng nhập

Dự án Firebase: `pyincc-thigplx` (số dự án 438305859911). Ứng dụng Android: `app.thibanglx.gplx`.
File `android/app/google-services.json` nằm trong repo; nó chỉ chứa định danh công khai, không có khóa riêng tư.

## Việc của chủ dự án trên Firebase Console

1. **Authentication → Sign-in method:** bật **Email/Password** và **Google**.
   - Google: chọn email hỗ trợ dự án, lưu.
2. **Google Cloud Console → APIs & Services → Credentials:** các khóa API do Firebase tạo đã được giới hạn theo danh sách API (25 API), giữ nguyên.
   - *Application restrictions* (Android apps) cần **cả tên gói `app.thibanglx.gplx` và SHA-1** của khóa ký. APK do CI dựng hiện ký bằng khóa debug đổi theo từng lần build, nên **chưa bật** giới hạn này, kẻo đăng nhập bị từ chối. Bật sau khi có khóa ký phát hành cố định và thêm SHA-1 của nó.
3. **Billing:** đặt cảnh báo ngân sách (chưa cần nâng Blaze cho đăng nhập; cần khi thêm Cloud Functions cho phòng thi online).

## Cách đăng nhập trong app

- Email và mật khẩu: `AuthService.signInWithEmail` / `signUpWithEmail` (đăng ký gửi email xác minh, người dùng vẫn đăng nhập sau khi tạo).
- Google: `AuthService.signInWithGoogle` dùng luồng trình duyệt của Firebase (`signInWithProvider`). Luồng này **không cần SHA-1**, nên chạy được cả với APK do CI dựng bằng khóa debug đổi theo từng lần build.
- Khi có khóa ký phát hành cố định, có thể chuyển sang đăng nhập Google gốc (gói `google_sign_in`): cần thêm SHA-1 vào ứng dụng Android trên Firebase rồi tải lại `google-services.json`.

## Lưu ý

- `minSdk` là 23 (Android 6.0) vì Firebase Authentication yêu cầu.
- Nếu Firebase không khởi động được, app vẫn mở; bài học và ôn luyện chạy offline, chỉ chức năng tài khoản báo chưa sẵn sàng.
- Secret `SUPABASE_URL` và `SUPABASE_ANON_KEY` trên GitHub không còn được dùng; có thể xóa.
