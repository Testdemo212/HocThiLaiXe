# Báo cáo đối chiếu ngân hàng 600 câu (2025_v1) — 2026-12-01

Nguồn: `docs/source/bo-600-cau-hoi-2025.pdf` (186 trang). Công cụ: `tools/extract_questions_from_pdf.py`
(kết quả: `tools/output/questions_extracted.json`). Không có nội dung nào bị viết lại; đáp án chỉ lấy từ
phương án **được gạch chân** trong PDF (theo lời nói đầu của chính tài liệu).

## Kết quả tách PDF
| Kiểm tra | Kết quả |
|---|---|
| Tổng số câu | 600 (không thiếu, không trùng số câu) |
| Số câu theo chương | 180 / 25 / 58 / 37 / 185 / 115 (khớp lời nói đầu) |
| Số phương án | 108 câu 2 phương án, 326 câu 3, 166 câu 4 |
| Câu có đúng 1 đáp án gạch chân | 600/600 |
| Câu có hình minh họa | 318 câu, 319 ảnh (cả chương V: 185/185 câu) |

## Đối chiếu với Supabase (chỉ đọc, không ghi)
- Nội dung câu hỏi (prompt): **khớp 600/600**.
- Số phương án: khớp, trừ câu 302.
- Nội dung phương án: khớp, trừ các câu sau (lỗi khi nhập dữ liệu):
  - **301, 302, 352**: đề có phương án xếp 2–3 cột nên bị cắt sai (ví dụ `"Biển"` / `"3. Biển 1 và biển 3."`).
  - **180, 205, 263, 300, 485**: tiêu đề chương kế tiếp bị dính vào phương án cuối (ví dụ `"... CHƯƠNG III. KỸ THUẬT LÁI XE"`).
- `correct_option`: **NULL ở cả 600 câu** → chưa có đáp án.
- `image_url`: NULL ở cả 600 câu; bảng `traffic_signs`: 0 dòng → chưa có hình biển báo.
- `is_critical`: false ở cả 600 câu. PDF không đánh dấu 60 câu điểm liệt → cần danh sách chính thức từ chủ dự án.

## Cách xử lý
- Ứng dụng: hình minh họa đóng gói sẵn trong `assets/questions/` (đối chiếu theo số câu, `index.json`), phần tiêu đề
  chương dính vào phương án được ẩn khi hiển thị, ô phương án rỗng bị bỏ qua.
- (Lịch sử, đã bỏ ngày 08/12/2026 vì app không còn dùng Supabase; dữ liệu đúng nằm trong `assets/questions/bank.json`.) Dữ liệu: `supabase/fix_question_data.sql` (**chưa chạy**) điền `correct_option` (chữ cái A–D), sửa câu 301/302/352
  và dọn tiêu đề chương. Chạy sau khi chủ dự án xem lại.
- Chưa làm: danh sách câu điểm liệt.
