# Ký bản phát hành Android (cập nhật 08/12/2026)

## Hiện trạng

- Khóa upload thật đã tạo ngày 05/12/2026 (alias `upload`, RSA 2048, hạn 30 năm). Chủ dự án giữ file `.jks` và mật khẩu.
- Vân tay đã thêm vào Firebase (app Android `app.thibanglx.gplx`):
  - SHA-1 `3C:18:82:EA:9C:F8:3F:D5:85:32:68:54:C7:24:6D:6E:77:30:72:F7`
  - SHA-256 `B4:0B:64:2A:51:88:16:F9:7A:05:2C:89:F2:AF:CF:29:4E:18:98:0D:92:EB:FD:8B:B8:7E:33:7E:F9:14:6C:E6`
- GitHub Secrets: `RELEASE_KEYSTORE_BASE64`, `RELEASE_STORE_PASSWORD`, `RELEASE_KEY_ALIAS`.
- `build_apk.yml`: build trên `main` (push hoặc Run workflow) ký bằng khóa thật → artifact `Release-APK-release`,
  `Release-AAB-release`. PR và nhánh khác ký bằng khóa test CI (`Release-APK-ci`), SHA-1 `F7:D8:BE:3C:…:E6:26:17`
  (giữ trong Firebase để bản thử đăng nhập được).
- `versionCode` = số lần chạy CI, luôn tăng. `versionName` lấy từ `pubspec.yaml`.

## Trước khi nộp Google Play

1. Bật Play App Signing (Google giữ khóa ký app, khóa trên là khóa upload; mất khóa upload có thể xin cấp lại).
2. Sau khi Play tạo khóa ký app, **thêm SHA-1/SHA-256 của khóa ký app** (Play Console → Thiết lập → Tính toàn vẹn của ứng dụng)
   vào Firebase, nếu không bản tải từ Play sẽ không đăng nhập Google được.
3. Tải `Release-AAB-release` lên kênh thử nghiệm.
