# HocThiLaiXe.app — Tài liệu tuân thủ pháp lý (Legal Compliance)

Cập nhật 2026-12-02. Đây là tài liệu kỹ thuật ghi lại căn cứ mà app đang dùng, **không phải ý kiến pháp lý**.
Cần luật sư tư vấn trước khi phát hành thương mại.

## 1. Văn bản và nguồn dữ liệu
- **Bộ 600 câu hỏi dùng cho sát hạch lái xe cơ giới đường bộ** do Cục Cảnh sát giao thông (Bộ Công an) ban hành năm 2025,
  theo Công văn 2262/CSGT-P5 ngày 07/05/2025, áp dụng từ 01/06/2025. Phụ lục III của công văn liệt kê 60 câu điểm liệt.
  (Bộ 600 câu cũ của Tổng cục ĐBVN, QĐ 193/QĐ-TCĐBVN ngày 22/01/2020, là bộ khác và **không** phải nguồn của app.)
- Luật Trật tự, an toàn giao thông đường bộ 2024.
- Nghị định 94/2026/NĐ-CP (hiệu lực 01/7/2026).
- Thông tư 108/2026/TT-BCA (ký 29/06/2026, hiệu lực 01/7/2026; cấu trúc đề lý thuyết mới từ 01/03/2027).
- Văn bản hợp nhất 27/VBHN-BXD (đào tạo lái xe).
- QCVN 41:2024/BGTVT (báo hiệu đường bộ).
- Dữ liệu cá nhân: Luật Bảo vệ dữ liệu cá nhân 2025 và Nghị định 356/2025/NĐ-CP (hiệu lực 01/01/2026).

## 2. Thay đổi quan trọng đã phản ánh trong app
- **Bãi bỏ thi mô phỏng:** theo TT 108/2026, phần thi mô phỏng bị loại bỏ. App không có tính năng mô phỏng và không còn
  bảng `simulation_scenarios`.
- **Cấu trúc đề tự chuyển theo ngày** (`PracticeExamConfig.forLicenseOn`):

| Hạng | Đến hết 28/02/2027 | Từ 01/03/2027 |
|---|---|---|
| B | 30 câu / 20 phút / đạt 27 | 50 câu / 33 phút / đạt 45 |
| C1 | 35 / 22 / 32 | 60 / 40 / 54 |
| C | 40 / 24 / 36 | 70 / 47 / 63 |
| D1, D2, D | 45 / 26 / 41 | 80 / 53 / 72 |

## 3. Điểm còn chưa chắc chắn
- **Quy tắc câu điểm liệt từ 01/03/2027:** các nguồn đang mâu thuẫn về việc TT 108/2026 có giữ nguyên quy tắc "sai câu
  điểm liệt là không đạt" hay không. App hiện luôn áp dụng quy tắc này. Cần đối chiếu văn bản chính thức rồi mới cập nhật.
- **Đề thật chia theo nhóm câu hỏi** (Công văn 2262/CSGT-P5 Mục II, ví dụ hạng B 30 câu = 8 quy tắc + 1 điểm liệt + 1 văn hóa
  + 1 kỹ thuật + 1 cấu tạo + 9 báo hiệu + 9 sa hình) và có **đúng một** câu điểm liệt. Đề ngẫu nhiên của app hiện rút tự do từ
  600 câu và có thể có nhiều hơn một câu điểm liệt. Chi tiết và đề xuất: [`EXTERNAL_RESEARCH.md`](EXTERNAL_RESEARCH.md) mục 5.
- Công văn 2262 không nêu điểm đạt. Điểm đạt từ 01/03/2027 (45/54/63/72) đã khớp ảnh văn bản quy định do chủ dự án cung cấp; điểm đạt đến hết 28/02/2027 (27/32/36/41) cần đối chiếu lại với thông tư tương ứng.

## 4. Nguyên tắc bất biến
- Không tự ý sửa nội dung 600 câu hỏi chuẩn (câu hỏi, thứ tự phương án, đáp án).
- Nội dung tự biên soạn (giải thích, mẹo) tách biệt rõ ràng khỏi bộ câu hỏi chuẩn.
- Thi đua và Thi thử gắn nhãn: *"Không có giá trị pháp lý thay thế kỳ sát hạch chính thức"*.
- App ghi rõ không phải ứng dụng chính thức của Cục CSGT / Bộ Công an.

## 4b. Nội dung và liên kết của bên thứ ba (tab Tiện ích)
- **Tin tức:** app đọc RSS công khai của VnExpress, Tuổi Trẻ và Báo Chính phủ, chỉ hiển thị tiêu đề, trích đoạn tối đa
  khoảng 180 ký tự, tên báo và thời gian; bấm vào mở bài gốc trên trình duyệt. Không lưu hay chép toàn văn. VnExpress ghi
  rõ nguồn cấp tin miễn phí cho cá nhân và tổ chức phi lợi nhuận, yêu cầu nêu đầy đủ nguồn, và có quyền yêu cầu ngừng
  bất cứ lúc nào. Nếu phát hành thương mại, cần xin phép hoặc bỏ nguồn đó. Danh sách nguồn nằm ở `newsSources`
  (`lib/features/utilities/logic/news_feed.dart`).
- **Liên kết tra cứu:** chỉ mở trang của cơ quan hoặc bên thứ ba, app không thu thập hay truyền biển số, số hồ sơ, số
  giấy phép lái xe. Danh sách nằm ở `lookupLinks`; xem giới hạn xác minh trong [`UTILITIES_TAB.md`](UTILITIES_TAB.md).
- **Góp ý:** app không tự gửi gì. Nội dung được chuyển cho ứng dụng thư (hoặc trang góp ý công khai) để người dùng tự
  xem và bấm gửi; chỉ kèm tên phiên bản app, không kèm dữ liệu cá nhân.
- Mạng chỉ được dùng khi người dùng mở mục Tin tức; mọi chức năng học và thi vẫn offline.

## 5. Việc cần làm trước khi phát hành công khai
- Trang chính sách quyền riêng tư (cần cả trong app lẫn trên trang Google Play).
- Hồ sơ chuyển dữ liệu cá nhân ra nước ngoài (Supabase đặt máy chủ ngoài Việt Nam) theo NĐ 356/2025: cần tư vấn pháp lý.
- Tên nhà phát hành hiển thị trong mục "Nguồn dữ liệu"/miễn trừ trách nhiệm (cá nhân hay công ty): chủ dự án quyết định.
