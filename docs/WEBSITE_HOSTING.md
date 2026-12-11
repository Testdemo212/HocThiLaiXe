# Website: hocthigplx.bothelper.vn (Firebase Hosting, gói Spark miễn phí)

Thư mục `site/` (Điều khoản, Quyền riêng tư, Xóa tài khoản) được đăng lên Firebase Hosting của dự án `pyincc-thigplx` mỗi khi `site/` thay đổi trên nhánh main.

## Làm một lần
1. **Khóa triển khai:** Google Cloud Console → IAM → Service accounts → tạo tài khoản `github-hosting`, vai trò *Firebase Hosting Admin* → Keys → Add key → JSON. Dán toàn bộ nội dung file vào GitHub → Settings → Secrets and variables → Actions → New secret, tên `FIREBASE_SERVICE_ACCOUNT`. Xóa file JSON khỏi máy sau khi dán.
2. Chạy lại workflow "Publish website (Firebase Hosting)" (Actions → Run workflow).
3. **Tên miền:** Firebase Console → Hosting → Add custom domain → `hocthigplx.bothelper.vn`. Firebase hiện các bản ghi DNS (TXT để xác minh, rồi A hoặc CNAME). Thêm đúng các bản ghi đó ở nơi quản lý DNS của `bothelper.vn`, host là `hocHọc Thi GPLX`.
4. Chờ Firebase cấp chứng chỉ HTTPS (thường vài phút đến vài giờ).

Trước khi tên miền chạy, trang vẫn mở được ở `https://pyincc-thigplx.web.app`.

## Khóa FIREBASE_SERVICE_ACCOUNT dùng cho những gì
Tài khoản dịch vụ `github-deploy@pyincc-thigplx.iam.gserviceaccount.com`, vai trò **Firebase Admin**. GitHub dùng khóa này để:
- đăng trang web khi `site/` đổi (hosting.yml);
- đăng luật Firestore sau khi kiểm thử luật đạt trên main (firestore_rules.yml);
- gửi file giải mã lỗi Dart lên Crashlytics và gửi APK lên App Distribution sau mỗi bản build phát hành trên main (build_apk.yml). Nhóm người thử: đặt biến repo `APP_DISTRIBUTION_GROUPS` (ví dụ `testers`).

Khóa dán từ điện thoại bị xuống dòng hay đổi dấu ngoặc vẫn được sửa tự động (`.github/scripts/write_service_account.py`), nội dung khóa không bao giờ in ra log.
