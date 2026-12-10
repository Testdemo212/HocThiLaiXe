# Học Thi GPLX — Ôn thi lý thuyết GPLX ô tô

Ứng dụng Android và iOS (Flutter) ôn luyện lý thuyết Giấy phép lái xe các hạng **B, C1, C, D1, D2, D**, dùng bộ
**600 câu hỏi sát hạch do Cục Cảnh sát giao thông (Bộ Công an) ban hành năm 2025**
(Công văn 2262/CSGT-P5 ngày 07/05/2025, áp dụng từ 01/06/2025). Gói ứng dụng: `pyincc.hocthigplx`.

> Học Thi GPLX là công cụ học tập độc lập, **không phải ứng dụng chính thức** của Cục Cảnh sát giao thông hay
> Bộ Công an. Kết quả thi thử chỉ để tham khảo, không thay thế kết quả sát hạch chính thức.

Ứng dụng **không có thi mô phỏng** (bỏ với ô tô từ 01/07/2026 theo Thông tư 108/2026/TT-BCA). Phần học luôn đủ **600 câu**,
gồm cả câu sa hình và tình huống (chương VI).

## Tính năng

| Tab | Nội dung | Trạng thái |
|---|---|---|
| **Trang chủ** | Logo, nút đổi hạng (bảng 6 hạng), tiến độ, thi thử ngay, câu điểm liệt, học nhanh, tiếp tục bài đang học. | Hoạt động, offline |
| **Ôn luyện** | Chấm tại máy. 8 chế độ: Đề ngẫu nhiên · Thi theo bộ đề (20 bộ) · Câu sai · Ôn theo chương · Câu điểm liệt · Học biển báo · Đề thi biển báo (25 câu · 20 phút, đề luyện riêng của app) · Câu đã lưu (giữ 48 giờ). Phòng thi đếm giờ, hết giờ tự nộp, ôn lại câu sai và câu bỏ qua, lịch sử điểm. | Hoạt động, offline |
| **Cá nhân** | Đăng nhập ở đầu trang (email hoặc Google), phòng thi bạn bè online (mã 6 ký tự, 2–10 người, 5 phòng/ngày, bảng xếp hạng), thi đua một mình, Bài học của tôi (tự đặt tên, ghi chú, gom câu), lịch sử điểm, sao lưu tiến độ và bài học, xóa tài khoản, xóa dữ liệu trên máy. | Hoạt động (cần xuất bản lại `firestore.rules`) |
| **Tiện ích** | Tin trực tiếp có ảnh từ 6 báo (giao thông; sát hạch và đào tạo lái xe), hỏi đáp nhanh, tra cứu phạt nguội (csgt.vn), VNeTraffic, Thông tư 108/2026, góp ý và email hỗ trợ. Trang web mở ngay trong app. | Hoạt động, cần mạng cho tin |

Đề ngẫu nhiên bốc đúng cơ cấu nhóm của CV 2262, đúng 1 câu điểm liệt, không lặp câu cho tới khi hết câu của nhóm,
rồi trộn lại theo số lần đã gặp. Chi tiết: [`docs/OFFLINE_PRACTICE.md`](docs/OFFLINE_PRACTICE.md),
[`docs/UTILITIES_TAB.md`](docs/UTILITIES_TAB.md).

## Cấu trúc đề thi (tự chuyển theo ngày)

| Hạng | Đến hết 28/02/2027 (TT 12/2025, PL IV mục A) | Từ 01/03/2027 (TT 108/2026, PL III) |
|---|---|---|
| B | 30 câu · 20 phút · đạt 27 | 50 câu · 33 phút · đạt 45 |
| C1 | 35 câu · 22 phút · đạt 32 | 60 câu · 40 phút · đạt 54 |
| C | 40 câu · 24 phút · đạt 36 | 70 câu · 47 phút · đạt 63 |
| D1, D2, D | 45 câu · 26 phút · đạt 41 | 80 câu · 53 phút · đạt 72 |

Cơ cấu nhóm câu và danh sách 60 câu điểm liệt cho cấu trúc từ 01/03/2027: **chưa có văn bản**, app giữ theo CV 2262
cho tới khi có. Đây là cấu hình của app (`PracticeExamConfig.forLicenseOn`), không phải ý kiến pháp lý; xem
[`docs/LEGAL_COMPLIANCE.md`](docs/LEGAL_COMPLIANCE.md) và [`docs/EXAM_RULES.md`](docs/EXAM_RULES.md).

## Nguyên tắc dữ liệu câu hỏi

1. **Không sửa nội dung chuẩn.** Đề bài, thứ tự phương án và đáp án lấy nguyên từ PDF chính thức
   ([`docs/source/bo-600-cau-hoi-2025.pdf`](docs/source/bo-600-cau-hoi-2025.pdf)); đáp án là phương án gạch chân.
2. **Kiểm tra tự động mỗi lần build** (`test/data/question_bank_integrity_test.dart`): 600 câu khớp bản trích từ PDF
   (`tools/output/questions_extracted.json`), đúng chương, 60 câu điểm liệt đúng Phụ lục III CV 2262, 115 câu sa hình đủ hình.
3. Căn cứ pháp lý chỉ lấy từ văn bản nhà nước; repo cộng đồng chỉ để tham khảo cấu trúc code.

## Dữ liệu người dùng

- Không đăng nhập: tiến độ, câu đã lưu, lịch sử thi chỉ nằm trên máy (`shared_preferences`).
- Đăng nhập: tiến độ từng câu, câu đã lưu và hạng đang ôn được sao lưu vào Cloud Firestore (`users/{uid}`); lịch sử điểm
  vẫn chỉ trên máy. Xóa tài khoản trong app xóa cả bản sao lưu.
- Báo lỗi crash qua Firebase Crashlytics (chỉ bản phát hành, không chứa câu trả lời).
- Chính sách quyền riêng tư và xóa tài khoản: [`site/`](site/) (đăng bằng GitHub Pages).

## Công nghệ

- Flutter 3.29.0 / Dart 3.7 (CI cố định phiên bản)
- Firebase (project `pyincc-tighplx`, gói Spark miễn phí): Authentication, Cloud Firestore, Crashlytics.
  Luật bảo mật: [`firestore.rules`](firestore.rules), kiểm thử bằng emulator ([`docs/FIRESTORE_RULES.md`](docs/FIRESTORE_RULES.md)).
- Dữ liệu offline: `assets/questions/` (`bank.json`, `critical.json`, `index.json`, ảnh WebP)
- Mạng (tab Tiện ích): `http` + `xml` (RSS), `url_launcher` (Custom Tab)

## Build và kiểm thử

```
flutter pub get
flutter analyze
flutter test
flutter run
```

CI (GitHub Actions):

| Workflow | Việc |
|---|---|
| `build_apk.yml` | Phân tích, chạy test, build APK + AAB. Trên `main` có secrets `RELEASE_KEYSTORE_BASE64`, `RELEASE_STORE_PASSWORD`, `RELEASE_KEY_ALIAS` thì ký bằng khóa upload thật (artifact `Release-APK-release`, `Release-AAB-release`); PR dùng khóa test (`…-ci`). |
| `build_ios.yml` | Build iOS chưa ký (cần Apple Developer để cài lên máy), xem [`docs/IOS_BUILD.md`](docs/IOS_BUILD.md). |
| `firestore_rules.yml` | Chạy test luật Firestore trên emulator. |
| `pages.yml` | Đăng thư mục `site/` lên GitHub Pages (cần bật Pages: Settings → Pages → Source: GitHub Actions). |

Ký bản phát hành: [`docs/RELEASE_SIGNING_CHECKLIST.md`](docs/RELEASE_SIGNING_CHECKLIST.md). Bảo vệ mã:
[`docs/SECURITY_BUILD.md`](docs/SECURITY_BUILD.md).

## Tài liệu

- [`docs/LEGAL_COMPLIANCE.md`](docs/LEGAL_COMPLIANCE.md), [`docs/EXAM_RULES.md`](docs/EXAM_RULES.md): văn bản pháp luật, cấu trúc đề
- [`docs/QUESTION_BANK_IMPORT_SPEC.md`](docs/QUESTION_BANK_IMPORT_SPEC.md), [`docs/QUESTION_BANK_VALIDATION_REPORT.md`](docs/QUESTION_BANK_VALIDATION_REPORT.md): trích và đối chiếu 600 câu
- [`docs/OFFLINE_PRACTICE.md`](docs/OFFLINE_PRACTICE.md): ôn luyện offline, bốc đề, lưu trữ
- [`docs/UTILITIES_TAB.md`](docs/UTILITIES_TAB.md): tab Tiện ích
- [`docs/ONLINE_BACKEND_DECISION.md`](docs/ONLINE_BACKEND_DECISION.md), [`docs/FIREBASE_SETUP.md`](docs/FIREBASE_SETUP.md), [`docs/FIRESTORE_RULES.md`](docs/FIRESTORE_RULES.md): Firebase, phòng thi online
- [`docs/IOS_BUILD.md`](docs/IOS_BUILD.md): bản iPhone
- [`docs/COMPETITOR_DISCLAIMERS.md`](docs/COMPETITOR_DISCLAIMERS.md), [`docs/EXTERNAL_RESEARCH.md`](docs/EXTERNAL_RESEARCH.md): khảo sát ứng dụng cùng loại
- [`docs/archive/`](docs/archive/): tài liệu cũ đã hết hiệu lực (Supabase, bàn giao 30/11)

## Liên hệ

- **Chủ dự án:** Phan Thành Hưng
- **Thiết kế:** Pyincc
- **Website:** [https://bothelper.vn/thiluyenlx](https://bothelper.vn/thiluyenlx)
- **Email:** pyincc@bothelper.vn
