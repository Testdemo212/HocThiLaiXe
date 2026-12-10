# Học Thi GPLX — Ôn luyện offline — quyết định và phạm vi (2026-12-02)

## Quyết định của chủ dự án (2026-12-02)
- **Chấm điểm tại máy cho Ôn luyện cá nhân**, như các app ôn thi hiện hành: bộ 600 câu **và đáp án** được đóng gói
  trong app (`assets/questions/bank.json`) để chạy không cần mạng.
  Điều này thay thế ghi chú trong `archive/PROJECT_HANDOFF_2026-11-30.md` ("không chấm bằng đáp án lưu ở client") **chỉ cho
  phần Ôn luyện cá nhân**. Lớp Thi Đua (nhiều người) vẫn phải chấm phía server.
- Cấu trúc đề **tự chuyển theo ngày** (xem `PracticeExamConfig.forLicenseOn`):
  - đến hết 28/02/2027: B 30 câu/20 phút/đạt 27; C1 35/22/32; C 40/24/36; D1, D2, D 45/26/41;
  - từ 01/03/2027 (Thông tư 108/2026/TT-BCA): B 50/33/45; C1 60/40/54; C 70/47/63; D1, D2, D 80/53/72.

## Nguồn dữ liệu
- `bank.json` sinh từ `tools/output/questions_extracted.json` (trích từ PDF chính thức bằng
  `tools/extract_questions_from_pdf.py`). Không viết lại câu hỏi/phương án; đáp án là phương án được gạch chân trong PDF.
- Nhãn phương án hiển thị A–D theo thứ tự trong PDF; `a` là chỉ số bắt đầu từ 0.
- Hình minh họa: `assets/questions/index.json` (số câu → file WebP).
- `assets/questions/critical.json` chứa 60 số câu điểm liệt theo Phụ lục III của Công văn 2262/CSGT-P5 ngày 07/05/2025
  (Cục CSGT): 47 câu ở Chương I, 2 câu ở Chương II, 11 câu ở Chương III. Mỗi đề thi có ít nhất 1 câu điểm liệt;
  sai hoặc bỏ trống câu điểm liệt thì KHÔNG ĐẠT, và chế độ "Câu điểm liệt" được mở.

## Chức năng (tab Ôn luyện)
Thanh tiến độ Đúng / Sai / Đang làm / Chưa làm và 8 chế độ:
Đề ngẫu nhiên · Thi theo bộ đề (20 bộ cố định mỗi hạng) · Câu sai · Ôn theo chương · Câu điểm liệt ·
Học biển báo · Đề thi biển báo · Câu đã lưu (giữ 48 giờ). Có phòng thi đếm giờ, nộp bài, chấm Đạt/Không đạt, ôn lại câu sai,
lịch sử điểm thi, tiếp tục phiên đang làm dở.

Định nghĩa thống kê (tính theo lần làm gần nhất của từng câu): Đúng, Sai; "Đang làm" = số câu còn lại trong phiên
ôn đã lưu; "Chưa làm" = còn lại. "Câu sai" = lần làm gần nhất sai (làm đúng là tự rời
danh sách), câu sai nhiều lần xếp trước. Chỉ giữ một mục câu sai (12/2026) vì các mục "hay sai / dễ nhầm" trước đây
trùng nhau.

"Đề thi biển báo" = 25 câu ngẫu nhiên chương V (Báo hiệu đường bộ), 20 phút, đạt từ 22 câu. Đây là đề luyện riêng
của ứng dụng, KHÔNG phải cấu trúc đề sát hạch (văn bản pháp luật không quy định đề riêng phần biển báo); câu ít làm
được ưu tiên. Đạt đề này không mở khóa phòng thi bạn bè.

Tab Cá nhân có "Bài học của tôi": học viên tự đặt tên, viết ghi chú, gom câu (nhập số câu, lấy từ Câu đã lưu /
Câu sai, hoặc nút dấu cộng khi đang học). Bài học giữ tới khi xóa, sao lưu vào `userLessons/{uid}`.

## Lưu trữ trên máy
`StudyStore` (shared_preferences, khóa `study_store_v1`): thống kê từng câu, câu đã lưu, lịch sử thi (tối đa 100),
phiên đang làm, hạng đang chọn. Không gửi lên server. Dữ liệu hỏng sẽ bị bỏ qua và app bắt đầu lại từ trống.
Lưu ý: dữ liệu chưa mã hóa (mã hóa cục bộ là mục tiêu về sau, chưa có trong code) và chưa đồng bộ giữa các máy.

## Chưa làm / giới hạn
- Bài thi đang làm dở không được khôi phục nếu thoát app (chỉ phiên ôn luyện được lưu).
- Đề thi chọn ngẫu nhiên từ cả 600 câu, chưa phân bổ theo chương/hạng vì chưa có quy định phân bổ chính thức.
- "Mẹo ghi nhớ": chưa có nội dung tự biên soạn nên chưa làm; không tự sinh mẹo.
- "Bộ đề" là các bộ do app tạo cố định từ 600 câu, không phải đề chính thức.
- Chưa chạy thử trên thiết bị thật; chưa đồng bộ lịch sử lên Supabase.
