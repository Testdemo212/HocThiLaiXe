# thibanglx — Bản iOS (iPhone)

Cập nhật: 2026-12-07. Nhánh: `feature/ios-build`.

## Đã có trong mã nguồn

| Mục | Giá trị | Ghi chú |
|---|---|---|
| Bundle ID | `app.thibanglx.gplx` | Trùng `applicationId` Android, để Firebase và cửa hàng dùng chung một định danh |
| Tên trên màn hình | `thibanglx` | Giống Android |
| iOS tối thiểu | 13.0 | Firebase (firebase_core, cloud_firestore, firebase_auth) yêu cầu iOS 13 trở lên |
| Icon | Chuyển từ icon vector Android | Nền kín màu `#123B5D` vì Apple không nhận icon trong suốt; iOS tự bo góc |
| Ngôn ngữ | `vi` | Hộp thoại hệ thống hiển thị tiếng Việt |
| Mã hóa xuất khẩu | `ITSAppUsesNonExemptEncryption = false` | App chỉ dùng HTTPS chuẩn của hệ điều hành, không phải khai báo mỗi lần tải lên |
| CI | `.github/workflows/build_ios.yml` | Build trên máy macOS của GitHub (miễn phí vì repo public), xuất `iOS-IPA-unsigned` |

### Khác biệt Android ↔ iOS đã xử lý

- **Gỡ app phải xóa dữ liệu.** iOS tự xóa file và cài đặt của app khi gỡ, nhưng **giữ lại Keychain**, nơi Firebase lưu tài khoản đang đăng nhập. Nếu không xử lý, cài lại app trên iPhone sẽ tự đăng nhập lại tài khoản cũ. `lib/main.dart` (`_forgetSignInAfterReinstallOnIOS`) đăng xuất một lần ở lần mở đầu tiên sau khi cài. Android không bị ảnh hưởng.
- **Thiếu file Firebase không làm app sập.** Build phase "Firebase config" (`ios/scripts/firebase_config.sh`) chỉ chép `GoogleService-Info.plist` nếu có. Không có file thì app vẫn mở, học/ôn/thi thử chạy offline, chỉ đăng nhập và phòng online báo chưa sẵn sàng — giống Android khi thiếu `google-services.json`.
- **Đăng nhập Google tự cấu hình.** Script trên đọc `REVERSED_CLIENT_ID` và `GOOGLE_APP_ID` từ file Firebase rồi thêm URL scheme vào app, không phải sửa `Info.plist` bằng tay mỗi lần đổi file.
- **Chụp/quay màn hình:** iOS không chặn mặc định, đúng quyết định "cho phép chụp màn hình" đã chốt cho Android.
- **Làm rối mã:** CI build iOS với `--obfuscate`, giống bản Android.

## Việc chủ dự án cần làm

1. **Đăng ký app iOS trong Firebase (miễn phí).** Firebase Console → project **Pyincc-Thigplx** → Thêm ứng dụng → iOS → Bundle ID `app.thibanglx.gplx` → tải **GoogleService-Info.plist** và gửi cho Claude. File này không phải bí mật (giống `google-services.json` đã có trong repo), Claude sẽ đặt vào `ios/Runner/`.
2. **Tài khoản Apple Developer Program (99 USD/năm) — cần quyết định chi phí.** Không có tài khoản thì file `.ipa` chưa ký **không cài được lên iPhone bình thường**, không lên được TestFlight hay App Store. Bản build hiện tại dùng để kiểm chứng code chạy được trên iOS.
3. **Trước khi nộp App Store: thêm "Đăng nhập bằng Apple".** App có đăng nhập Google, nên theo quy định 4.8 của Apple phải có thêm một cách đăng nhập bảo vệ quyền riêng tư; Sign in with Apple đáp ứng quy định này. Việc này làm sau khi có tài khoản Apple Developer (cần bật capability và cấu hình nhà cung cấp Apple trong Firebase).

## Bước sau (khi có tài khoản Apple Developer)

- Ký số trong CI bằng App Store Connect API key, tạo bản TestFlight tự động từ `main`.
- Tải dSYM lên Crashlytics để đọc báo lỗi iOS.
- Trang chính sách quyền riêng tư và xóa tài khoản (`site/`) dùng chung cho App Store.
