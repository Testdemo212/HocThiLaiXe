# Website: hocthibanglx.bothelper.vn (Firebase Hosting, gói Spark miễn phí)

Thư mục `site/` (Điều khoản, Quyền riêng tư, Xóa tài khoản) được đăng lên Firebase Hosting của dự án `pyincc-thigplx` mỗi khi `site/` thay đổi trên nhánh main.

## Làm một lần
1. **Khóa triển khai:** Google Cloud Console → IAM → Service accounts → tạo tài khoản `github-hosting`, vai trò *Firebase Hosting Admin* → Keys → Add key → JSON. Dán toàn bộ nội dung file vào GitHub → Settings → Secrets and variables → Actions → New secret, tên `FIREBASE_SERVICE_ACCOUNT`. Xóa file JSON khỏi máy sau khi dán.
2. Chạy lại workflow "Publish website (Firebase Hosting)" (Actions → Run workflow).
3. **Tên miền:** Firebase Console → Hosting → Add custom domain → `hocthibanglx.bothelper.vn`. Firebase hiện các bản ghi DNS (TXT để xác minh, rồi A hoặc CNAME). Thêm đúng các bản ghi đó ở nơi quản lý DNS của `bothelper.vn`, host là `hocthibanglx`.
4. Chờ Firebase cấp chứng chỉ HTTPS (thường vài phút đến vài giờ).

Trước khi tên miền chạy, trang vẫn mở được ở `https://pyincc-thigplx.web.app`.
