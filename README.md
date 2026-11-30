# 🚗 HocThiLaiXe.app (Version 1)

Nền tảng ôn luyện và thi thử Giấy phép lái xe (GPLX) dành cho 6 hạng xe ô tô: B, C1, C, D1, D2, D.
Dự án được thiết kế chuẩn xác 100% theo quy định pháp luật hiện hành (Thông tư 108/2026/TT-BCA).

## 🌟 Tính năng chính
- **Tab 1 - Bài học:** Lộ trình 6 chương chuẩn CSGT, tích hợp bảng hiệu giao thông (QCVN 41:2024). Hỗ trợ đánh dấu câu hỏi để ôn tập.
- **Tab 2 - Ôn luyện:** Thi thử cá nhân với cấu trúc đề thi chuẩn (B: 50 câu, C1: 60 câu, C: 70 câu, D: 80 câu). Có đếm ngược thời gian và cảnh báo câu điểm liệt.
- **Tab 3 - Lớp Thi Đua (2.5D):** Phòng thi đua trực tuyến nhiều người (tối đa 10). Giao diện 2.5D vui nhộn với linh vật là các biển báo giao thông. Cơ chế giới hạn 5 lượt/ngày và phần thưởng lưu bài vĩnh viễn.
- **Tab 4 - Cá nhân:** Quản lý bộ nhớ 48h (học trên lớp), lưu trữ vĩnh viễn (thắng thi đua), xem lịch sử điểm thi.
- **Admin Ẩn:** Bấm 5 lần vào Version để mở khóa quyền Admin, cho phép cập nhật số câu hỏi/thời gian thi trực tiếp từ xa mà không cần update App.

## 🛡️ Nguyên tắc cốt lõi
1. **Không sửa đáp án chuẩn:** Bộ 600 câu hỏi được giữ nguyên vẹn.
2. **Minh bạch pháp lý:** Kết quả thi thử/thi đua KHÔNG có giá trị thay thế chứng chỉ sát hạch chính thức. App luôn hiển thị Disclaimer cảnh báo.
3. **Bảo mật dữ liệu:** Dữ liệu bài học cá nhân được mã hóa AES-256 và lưu trữ cục bộ (Local) trên thiết bị.

## 🛠 Tech Stack
- **Framework:** Flutter (Dart)
- **Backend:** Supabase (PostgreSQL, Auth, RLS)
- **Local Storage:** SQLite + `flutter_secure_storage`
- **Encryption:** AES-256
- **UI/UX:** Glassmorphism, 2.5D Isometric

## 🚀 Hướng dẫn cài đặt
1. Clone repo này.
2. Copy file `.env.example` thành `.env` và điền thông tin Supabase của bạn.
3. Chạy lệnh: `flutter pub get`
4. Chạy App: `flutter run --dart-define-from-file=.env`

## 📞 Liên hệ
- **Chủ dự án:** Phan Thành Hưng
- **Thiết kế:** Pyincc
- **Website:** [https://bothelper.vn/thiluyenlx](https://bothelper.vn/thiluyenlx)
- **Email:** pyincc@bothelper.vn
