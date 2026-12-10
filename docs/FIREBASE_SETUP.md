# Firebase: cấu hình đăng nhập

Dự án Firebase: tên hiển thị `Pyincc-hocthigplx`, mã dự án `pyincc-thigplx` (Firebase không cho đổi mã), số dự án 438305859911.
Ứng dụng Android và iOS: `pyincc.hocthigplx`. Vân tay chỉ dùng khóa phát hành (SHA-1 `3C:18:82:EA:…:72:F7`, SHA-256 `B4:0B:64:2A:…:6C:E6`); khóa test CI `F7:D8:…` không đăng ký nên bản build thử không đăng nhập Google được.
File `android/app/google-services.json` nằm trong repo; nó chỉ chứa định danh công khai, không có khóa riêng tư.

## Việc của chủ dự án trên Firebase Console

1. **Authentication → Sign-in method:** bật **Email/Password** và **Google**.
   - Google: chọn email hỗ trợ dự án, lưu.
2. **Project Settings → General → Your apps → `pyincc.hocthigplx` → Add fingerprint:** thêm SHA-1 của khóa ký CI (xem mục "SHA-1 và lỗi `invalid-cert-hash`" bên dưới). Đây là bước **bắt buộc** để đăng nhập Google chạy được trên APK do CI dựng, không phải tùy chọn.
3. **Google Cloud Console → APIs & Services → Credentials:** các khóa API do Firebase tạo đã được giới hạn theo danh sách API (25 API), giữ nguyên.
   - *Application restrictions* (Android apps) cần **cả tên gói `pyincc.hocthigplx` và SHA-1** của khóa ký phát hành thật (không phải khóa CI test ở trên). Chưa bật giới hạn này vì chưa có khóa ký phát hành cố định — bật sau khi có.
4. **Billing:** đặt cảnh báo ngân sách (chưa cần nâng Blaze cho đăng nhập; cần khi thêm Cloud Functions cho phòng thi online).

## Cách đăng nhập trong app

- Email và mật khẩu: `AuthService.signInWithEmail` / `signUpWithEmail` (đăng ký gửi email xác minh, người dùng vẫn đăng nhập sau khi tạo).
- Google: `AuthService.signInWithGoogle` dùng luồng trình duyệt của Firebase (`signInWithProvider`). **Luồng này vẫn cần SHA-1** của khóa ký ứng dụng được đăng ký trên Firebase — ban đầu tưởng không cần, nhưng thực tế thiết bị báo lỗi `invalid-cert-hash` vì Google xác minh SHA-1 của APK gọi đăng nhập trước khi cấp token, kể cả qua trình duyệt.
- Khi có khóa ký phát hành cố định, nên chuyển hẳn sang dùng đúng khóa đó cho mọi bản phát hành thật và thêm SHA-1 của nó trên Firebase (có thể giữ song song SHA-1 của khóa CI test cho các bản build thử).

## SHA-1 và lỗi `invalid-cert-hash`

Trước đây CI không có `android/key.properties` nên bản release ký bằng khóa debug mặc định của máy ảo (`android/app/build.gradle`). Máy ảo GitHub Actions không giữ lại gì giữa các lần chạy, nên mỗi lần CI tạo một khóa debug mới hoàn toàn (SHA-1 đổi liên tục) — nên đăng nhập Google luôn báo lỗi `invalid-cert-hash`, vì Firebase không nhận ra SHA-1 lạ mỗi lần.

Đã sửa: workflow `build_apk.yml` (trước đây cả `android-display-uat.yml`, đã gỡ ngày 08/12/2026 vì build trùng) giờ tự tạo một khóa test riêng (`android/app/ci-debug.keystore`, alias `ci-debug-key`) và cache file khóa đó theo khóa cố định `android-ci-debug-keystore-v1`, rồi ghi `android/key.properties` trỏ vào khóa đó trước khi build — nhờ vậy `build.gradle` dùng đúng khóa này làm `signingConfigs.release` thay vì rơi về khóa debug đổi liên tục. Lần đầu cache trống thì tạo khóa mới; mọi lần sau đều lấy lại đúng file đó, nên SHA-1 không đổi. (Tạo khóa mới với cùng alias/mật khẩu mỗi lần KHÔNG cho SHA-1 ổn định — `keytool` sinh cặp khóa RSA ngẫu nhiên bất kể alias/mật khẩu — nên phải giữ nguyên file khóa qua cache, không tạo lại.) Khóa này chỉ dùng để CI build và thử nghiệm, **không phải khóa ký phát hành thật**, không dùng để đăng Google Play.

SHA-1 của khóa CI trên nhánh `main` (cần thêm vào Firebase theo bước 2 ở trên) — đã xác nhận ổn định qua 2 lần build liên tiếp trên `main`, cả hai đều cùng một SHA-1:

```
F7:D8:BE:3C:26:A5:B5:A9:C3:C8:1A:99:12:45:98:14:20:E6:26:17
```

**Lưu ý kỹ thuật:** GitHub Actions tách riêng bộ nhớ cache theo nhánh/PR (một cache tạo ra khi chạy trên PR không dùng chung với cache của `main`). Vì vậy SHA-1 ở trên chỉ đúng cho APK build **từ nhánh `main`** (`build_apk.yml` chạy khi có commit mới vào `main`) — APK build từ một PR đang mở có thể ra SHA-1 khác, không dùng để test đăng nhập Google được. Luôn lấy SHA-1 từ bản build trên `main`.

## Lưu ý

- `minSdk` là 23 (Android 6.0) vì Firebase Authentication yêu cầu.
- Nếu Firebase không khởi động được, app vẫn mở; bài học và ôn luyện chạy offline, chỉ chức năng tài khoản báo chưa sẵn sàng.
- Secret `SUPABASE_URL` và `SUPABASE_ANON_KEY` trên GitHub không còn được dùng; có thể xóa.
- **Cài đè APK:** APK build từ nhánh/PR có khóa CI mới này ký khác với mọi APK CI dựng trước đó (mỗi bản cũ dùng một khóa debug ngẫu nhiên riêng). Android chặn cài đè khi chữ ký khác nhau, nên lần cài APK mới đầu tiên cần gỡ app cũ trước. Từ APK này trở đi, mọi bản CI dựng sau đều dùng chung khóa CI nên cài đè bình thường, không cần gỡ nữa.
