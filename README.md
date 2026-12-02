# 🚗 HocThiLaiXe.app (Version 1)

Ứng dụng Android ôn luyện lý thuyết Giấy phép lái xe (GPLX) ô tô các hạng **B, C1, C, D1, D2, D**, dùng bộ
**600 câu hỏi sát hạch do Cục Cảnh sát giao thông (Bộ Công an) ban hành năm 2025**
(Công văn 2262/CSGT-P5 ngày 07/05/2025, áp dụng từ 01/06/2025).

> HocThiLaiXe.app là công cụ học tập độc lập, **không phải ứng dụng chính thức** của Cục Cảnh sát giao thông hay
> Bộ Công an. Kết quả thi thử chỉ để tham khảo, không thay thế kết quả sát hạch chính thức.

Tên mã nội bộ của dự án trong tài liệu cũ: *GPLX600* (cùng một sản phẩm).

Ứng dụng **không có thi mô phỏng** (bãi bỏ từ 01/07/2026 theo Thông tư 108/2026/TT-BCA). Phần học và ôn luôn đủ **600 câu**.

## 🌟 Tính năng hiện có

| Tab | Nội dung | Trạng thái |
|---|---|---|
| **Trang chủ** | Chọn hạng, tiến độ, thi thử ngay, học nhanh (theo chương, biển báo, thi theo bộ đề), câu điểm liệt, tiếp tục bài đang học. Chạy offline. | Hoạt động |
| **Ôn luyện** | Chạy **hoàn toàn offline**, chấm điểm tại máy. 8 chế độ: Đề ngẫu nhiên · Thi theo bộ đề · Câu bạn hay sai · Ôn theo chương · Câu điểm liệt · Top 50 cần chú ý · Các biển báo · Câu đã lưu. Có phòng thi đếm giờ, chấm Đạt/Không đạt, ôn lại câu sai, lịch sử điểm thi. | Hoạt động |
| **Cá nhân** | Thi đua một mình (chấm theo luật phòng thi, báo khi dưới 50%), câu đã lưu, câu hay sai, lịch sử điểm thi, hỏi đáp; phòng thi bạn bè online (cần đăng nhập, sắp ra mắt). Đăng nhập chỉ cần khi vào phòng online. | Dùng được; phòng online sắp ra mắt |
| **Tiện ích** | Tra cứu (phạt nguội, hồ sơ và kết quả sát hạch, VNeTraffic, Thông tư 108/2026), tin giao thông, tin sát hạch và đào tạo lái xe (RSS), góp ý và báo lỗi câu hỏi, email hỗ trợ, hỏi đáp và trách nhiệm. Chỉ tin tức cần mạng. | Hoạt động |

Chi tiết Ôn luyện: [`docs/OFFLINE_PRACTICE.md`](docs/OFFLINE_PRACTICE.md). Chi tiết Tiện ích: [`docs/UTILITIES_TAB.md`](docs/UTILITIES_TAB.md).

## 📏 Cấu trúc đề thi (tự chuyển theo ngày)

| Hạng | Đến hết 28/02/2027 | Từ 01/03/2027 (TT 108/2026/TT-BCA) |
|---|---|---|
| B | 30 câu · 20 phút · đạt 27 | 50 câu · 33 phút · đạt 45 |
| C1 | 35 câu · 22 phút · đạt 32 | 60 câu · 40 phút · đạt 54 |
| C | 40 câu · 24 phút · đạt 36 | 70 câu · 47 phút · đạt 63 |
| D1, D2, D | 45 câu · 26 phút · đạt 41 | 80 câu · 53 phút · đạt 72 |

Đây là cấu hình của app (`PracticeExamConfig.forLicenseOn`), không phải ý kiến pháp lý. Người dùng cần đối chiếu
văn bản chính thức. Xem [`docs/LEGAL_COMPLIANCE.md`](docs/LEGAL_COMPLIANCE.md).

## 🛡️ Nguyên tắc cốt lõi
1. **Không sửa nội dung chuẩn:** câu hỏi, thứ tự phương án và đáp án giữ nguyên theo bộ 600 câu. Đáp án lấy từ
   phương án được gạch chân trong PDF nguồn.
2. **Minh bạch pháp lý:** kết quả thi thử không có giá trị thay thế kỳ sát hạch chính thức; app hiển thị miễn trừ
   trách nhiệm.
3. **Dữ liệu cá nhân:** lịch sử ôn luyện lưu cục bộ trên máy bằng `shared_preferences` (chưa mã hóa, chưa đồng bộ
   giữa các máy). Không có khóa bí mật (`service_role`, `sb_secret_…`) trong app.

## 🛠 Công nghệ
- **Flutter 3.29.0 / Dart 3.7** (CI cố định phiên bản này)
- **Supabase:** Auth (Email/Mật khẩu), PostgreSQL + RLS (`supabase_flutter`)
- **Lưu trữ cục bộ:** `shared_preferences`
- **Mạng (chỉ tab Tiện ích):** `http` + `xml` (đọc RSS), `url_launcher` (mở trình duyệt, ứng dụng thư)
- **Dữ liệu offline:** `assets/questions/` (`bank.json` 600 câu, `critical.json`, `index.json`, ảnh WebP)
- **Giao diện:** Glass (GlassColors / GlassCard)

## 🚀 Chạy và kiểm thử
1. Clone repo, chạy `flutter pub get`.
2. Chạy app, truyền cấu hình Supabase lúc biên dịch (chỉ dùng khóa **anon/publishable**):
   ```
   flutter run \
     --dart-define=SUPABASE_URL=https://<project>.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=<publishable-key>
   ```
   Tùy chọn: `--dart-define=SUPPORT_EMAIL=<hộp thư hỗ trợ>` (mặc định là email liên hệ ở cuối trang này).
3. Kiểm tra: `flutter analyze` và `flutter test`.
4. CI: `.github/workflows/build_apk.yml` (secrets `SUPABASE_URL`, `SUPABASE_ANON_KEY`) và
   `android-display-uat.yml` (APK kiểm tra giao diện). APK hiện ký bằng khóa debug, **chưa phải bản phát hành**;
   xem [`docs/RELEASE_SIGNING_CHECKLIST.md`](docs/RELEASE_SIGNING_CHECKLIST.md).

## 📚 Tài liệu
- [`docs/OFFLINE_PRACTICE.md`](docs/OFFLINE_PRACTICE.md): Ôn luyện offline, nguồn dữ liệu, lưu trữ cục bộ
- [`docs/LEGAL_COMPLIANCE.md`](docs/LEGAL_COMPLIANCE.md): văn bản pháp luật và cấu trúc đề
- [`docs/QUESTION_BANK_IMPORT_SPEC.md`](docs/QUESTION_BANK_IMPORT_SPEC.md) và
  [`docs/QUESTION_BANK_VALIDATION_REPORT.md`](docs/QUESTION_BANK_VALIDATION_REPORT.md): nhập và đối chiếu 600 câu
- [`docs/SUPABASE_INTEGRATION_CONTRACT.md`](docs/SUPABASE_INTEGRATION_CONTRACT.md): hợp đồng tích hợp Supabase
- [`docs/UTILITIES_TAB.md`](docs/UTILITIES_TAB.md): tab Tiện ích, nguồn tin, liên kết tra cứu, góp ý, cách thêm hoặc sửa
- [`docs/EXTERNAL_RESEARCH.md`](docs/EXTERNAL_RESEARCH.md): khảo sát ứng dụng cùng loại và nguồn thông tin bên ngoài, kèm giới hạn
- [`docs/ONLINE_EXAM_DESIGN.md`](docs/ONLINE_EXAM_DESIGN.md): thiết kế thi online, tài khoản Google và sao lưu lên Google Drive (chưa lập trình)
- [`docs/PROJECT_HANDOFF_2026-11-30.md`](docs/PROJECT_HANDOFF_2026-11-30.md): bàn giao và nhật ký (có mục cập nhật mới nhất)
- [`docs/PRACTICE_EXAM_IMPLEMENTATION.md`](docs/PRACTICE_EXAM_IMPLEMENTATION.md): ghi chú lịch sử, đã được thay thế

## 📞 Liên hệ
- **Chủ dự án:** Phan Thành Hưng
- **Thiết kế:** Pyincc
- **Website:** [https://bothelper.vn/thiluyenlx](https://bothelper.vn/thiluyenlx)
- **Email:** pyincc@bothelper.vn
