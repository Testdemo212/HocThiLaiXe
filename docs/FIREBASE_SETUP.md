# Firebase: cấu hình đăng nhập

Dự án Firebase: `pyincc-thigplx` (số dự án 438305859911). Ứng dụng Android: `app.thibanglx.gplx`.
File `android/app/google-services.json` nằm trong repo; nó chỉ chứa định danh công khai, không có khóa riêng tư.

## Việc của chủ dự án trên Firebase Console

1. **Authentication → Sign-in method:** bật **Email/Password** và **Google**.
   - Google: chọn email hỗ trợ dự án, lưu.
2. **Google Cloud Console → APIs & Services → Credentials:** mở khóa API của ứng dụng Android (`Android key (auto created by Firebase)`), chọn **Restrict key**:
   - *Application restrictions:* Android apps, thêm tên gói `app.thibanglx.gplx` (thêm SHA-1 khi đã có khóa ký cố định).
   - *API restrictions:* giữ các API Firebase đang dùng.
3. **Billing:** đặt cảnh báo ngân sách (chưa cần nâng Blaze cho đăng nhập; cần khi thêm Cloud Functions cho phòng thi online).

## Cách đăng nhập trong app

- Email và mật khẩu: `AuthService.signInWithEmail` / `signUpWithEmail` (đăng ký gửi email xác minh, người dùng vẫn đăng nhập sau khi tạo).
- Google: `AuthService.signInWithGoogle` dùng luồng trình duyệt của Firebase (`signInWithProvider`). Luồng này **không cần SHA-1**, nên chạy được cả với APK do CI dựng bằng khóa debug đổi theo từng lần build.
- Khi có khóa ký phát hành cố định, có thể chuyển sang đăng nhập Google gốc (gói `google_sign_in`): cần thêm SHA-1 vào ứng dụng Android trên Firebase rồi tải lại `google-services.json`.

## Lưu ý

- `minSdk` là 23 (Android 6.0) vì Firebase Authentication yêu cầu.
- Nếu Firebase không khởi động được, app vẫn mở; bài học và ôn luyện chạy offline, chỉ chức năng tài khoản báo chưa sẵn sàng.
- Secret `SUPABASE_URL` và `SUPABASE_ANON_KEY` trên GitHub không còn được dùng; có thể xóa.
