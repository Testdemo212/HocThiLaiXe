HocThiLaiXe.app — Tài Liệu Nền Tảng Dự Án (Version 1)
​1. Tổng Quan Dự Án & Định Hướng
​Tên dự án / Ứng dụng: HocThiLaiXe.app (nền tảng: Android, iOS, Web — Version 1).
​Chủ xây dựng / Phát triển: Phan Thành Hưng.
​Thiết kế (Design): Pyincc.
​Liên hệ & Website: pyincc@bothelper.vn | https://bothelper.vn/thiluyenlx.
​Phạm vi chuyên môn: Ứng dụng ôn tập và thi thử sát hạch lái xe ô tô 6 hạng (B, C1, C, D1, D2, D) dựa trên bộ 600 câu hỏi lý thuyết sát hạch lái xe cơ giới đường bộ (có câu điểm liệt, quản lý phiên bản cập nhật theo thời gian) và hệ thống tình huống mô phỏng.
​Mô hình vận hành: Xây dựng theo kiến trúc sản phẩm thương mại từ đầu, mở miễn phí (free) ở giai đoạn đầu, cơ chế thu phí/mở khóa tính năng nâng cao tính sau.
​5 khu vực chức năng chính:
​1. Học (6 chương theo hạng, lời giải thích, mẹo tự biên soạn, hình ảnh minh họa).
​2. Ôn (vừa học gần đây, câu làm sai/cần lưu, 60 câu điểm liệt).
​3. Thi lý thuyết (bốc đề chuẩn từng hạng, đếm giờ, chấm Đạt/Không đạt & báo rớt do câu liệt, lưu lịch sử).
​4. Thi mô phỏng (video tình huống thực tế, chấm điểm theo mốc thời gian, media lưu cloud để nhẹ app).
​5. Admin cập nhật tài liệu (quản lý câu hỏi/tình huống, phát hành phiên bản bộ đề mới không cần cài lại app).
​2. Môi Trường Xây Dựng & Lưu Vết
​Làm việc & thao tác chính: Điện thoại qua công cụ/trình duyệt cloud để tránh nặng máy.
​GitHub: Lưu mã nguồn Flutter (mobile_flutter/), thư mục docs/, cấu hình CI/CD (GitHub Actions) và lịch sử commit phục vụ lưu vết xây dựng & quyền tác giả.
​Supabase: Lưu dữ liệu câu hỏi/mô phỏng kèm mã phiên bản cập nhật, tiến độ/lịch sử người dùng, phân quyền Admin và lưu trữ media/video trên cloud.
​Google AI Studio / Cloud: Dựng thử nhanh giao diện/luồng và quản lý biến môi trường/khóa an toàn ở phía server/backend (không nhúng secret key vào client).
​3. Quy Tắc Ghi Chú Nguồn & Chống Tranh Chấp Bản Quyền
​Lớp 1 — Quy định & bộ đề chuẩn tham chiếu: Bộ tài liệu "600 câu hỏi dùng cho sát hạch lái xe cơ giới đường bộ" (Hà Nội - 2025) do Bộ Công an — Cục Cảnh sát giao thông biên soạn và các quy định liên quan; đây là nguồn đối chiếu chuẩn, không coi là phần sáng tạo độc quyền của riêng tác giả.
​Lớp 2 — Nguồn tham khảo web / repo cộng đồng: Chỉ dùng đối chiếu luồng/cấu trúc; không sao chép nguyên văn lời giải thích, mẹo, ảnh/video độc quyền hoặc tên/nhãn hiệu của bên thứ ba.
​Lớp 3 — Phần tự xây dựng & biên soạn: Mã nguồn ứng dụng, giao diện (Pyincc), cấu trúc dữ liệu, lời giải thích/mẹo tự soạn và tài liệu dự án là phần sáng tạo riêng của chủ sở hữu (Phan Thành Hưng); ghi nhận đầy đủ tác giả, ngày tạo và lịch sử commit trên GitHub.
​4. Cây Thư Mục Repo Lưu Trữ (Đúng Trình Tự Chuẩn)
