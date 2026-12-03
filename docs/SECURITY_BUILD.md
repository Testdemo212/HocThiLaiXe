# Bảo vệ khi build APK cài trên máy khách

Không có cách nào giấu hoàn toàn mã trên máy người dùng. Các bước dưới đây làm cho việc đọc ngược khó hơn và ngăn lộ bí mật. Phần quyết định thật sự phải nằm ở máy chủ.

## Đã làm

| Việc | Ở đâu | Tác dụng |
|---|---|---|
| Làm rối mã Dart | `flutter build apk --release --obfuscate --split-debug-info=build/symbols` trong cả hai workflow | Tên lớp, hàm không còn đọc được trong bản dịch |
| R8 thu gọn, đổi tên, bỏ tài nguyên thừa | `android/app/build.gradle` (`minifyEnabled`, `shrinkResources`), `android/app/proguard-rules.pro` | Làm rối phần Java/Kotlin, APK nhỏ hơn |
| Tắt sao lưu | `android:allowBackup="false"` | Không thể lấy dữ liệu ứng dụng qua `adb backup` |
| Chặn HTTP không mã hóa | `android:usesCleartextTraffic="false"` | Chỉ cho phép HTTPS |
| Khóa ký thật | `android/key.properties` (không commit) | Có file thì ký bằng khóa thật, không có thì dùng khóa debug |
| Không để bí mật trong repo | `.gitignore`, test quét `sb_secret_`, `service_role`, khóa riêng | CI báo lỗi nếu lộ |

Test canh giữ: `test/security/build_hardening_test.dart`.

`key.properties` mẫu:

```
storeFile=/đường/dẫn/upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

Tệp ký ứng dụng và file symbols (`build/symbols`) giữ riêng. Không đưa lên repo công khai: symbols dùng để đọc lại stack trace đã làm rối nên không nên phát tán.

## Giới hạn cần biết

- Làm rối chỉ làm khó chứ không ngăn được người quyết tâm. Logic chạy trên máy luôn có thể bị xem.
- Bộ 600 câu và đáp án nằm trong `assets/questions/` ở dạng văn bản và có thể trích ra. Đây là bộ câu hỏi công khai của Bộ Công an nên không coi là bí mật.
- Đăng nhập dùng Firebase. `android/app/google-services.json` và khóa web API trong đó là định danh công khai (không phải bí mật); dữ liệu được bảo vệ bằng luật bảo mật Firestore và logic chấm điểm phía máy chủ. Khóa API đã giới hạn theo danh sách API; khi có khóa ký phát hành cố định, hãy giới hạn thêm theo ứng dụng Android (tên gói `app.thibanglx.gplx` cùng SHA-1) trong Google Cloud Console (xem `docs/FIREBASE_SETUP.md`). Khóa `sb_secret_…` của Supabase đã lộ trước đó vẫn cần được thu hồi ở Supabase.
- Phòng thi online: máy chủ chọn bộ câu hỏi, không gửi đáp án xuống máy và tự chấm điểm. Không chuyển việc chấm điểm xuống ứng dụng.
- `applicationId` là `app.thibanglx.gplx` (đã đổi khỏi `com.example.*`). ID này **không đổi được** sau khi đăng lên Google Play (đổi sau sẽ bị coi là ứng dụng khác). Cần thêm khóa ký phát hành thật trước khi lên Google Play.
