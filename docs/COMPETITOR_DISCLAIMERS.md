# FAQ và miễn trừ trách nhiệm của 3 app ôn thi GPLX (đọc ngày 2026-12-02)

Phạm vi: chỉ đọc **trang Google Play** của 3 app trong ảnh chụp màn hình do chủ dự án gửi. **Chưa cài và chưa mở app**,
nên không biết bên trong app có FAQ hay miễn trừ nào khác. Trang Google Play có thể đã cũ so với bản đang chạy.

| | Ôn thi lý thuyết GPLX 2026 (DaoTao GPLX) | Ôn thi GPLX 600 Câu 2026 (Works Nicely Ventures) | Mô Phỏng Giao Thông 2026 (DaoTao GPLX) |
|---|---|---|---|
| Gói | `com.daotaogplx.vn_driving_theory` | `com.waterfall.trafficlaws2` | `com.mpgt.traffic_hazard` |
| FAQ trên trang | Không có | Không có | Không có (người dùng hỏi gián tiếp trong đánh giá: lưu offline ở đâu, đáp án chưa đủ, chấm điểm sai) |
| Miễn trừ rõ ràng | Không thấy | **Có**: "sản phẩm độc lập, KHÔNG đại diện cho Cục CSGT" | Không có; chỉ ghi "ứng dụng tham khảo hỗ trợ ôn tập" |
| Nguồn nêu tên | Cục CSGT; "thông tư, nghị định của Cục CSGT và Cục Đường bộ" | Cục CSGT, Bộ Công an; dẫn `csgt.bocongan.gov.vn`, `csgt.vn` | "Quy định đào tạo của Cục Đường bộ Việt Nam (Bộ Xây dựng)" |
| **Có nêu số công văn/thông tư cụ thể?** | **Không** | **Không** | **Không** |
| Ngày hiệu lực dữ liệu | "áp dụng từ 01/06/2025" | "hiệu lực từ 01/06/2025" | Ghi điểm đạt 35/50 (định dạng cũ) |
| Mẹo trả lời | Có | Có, gắn nhãn "để tham khảo" | Không áp dụng |
| Chính sách riêng tư | Có (trang riêng) | Có + điều khoản sử dụng | Có |
| Khai báo dữ liệu (Data safety) | Không thu thập, không chia sẻ | **Tự mâu thuẫn**: vừa "có thể chia sẻ ID thiết bị/hiệu năng" vừa "không thu thập" | "Không thu thập" nhưng trang ghi có quảng cáo, cần kiểm tra |
| Điểm lệch cần chú ý | Tiêu đề "2026", nội dung "từ 01/06/2025" | Tiêu đề "2026", mô tả "tháng 7/2025" | Dẫn cơ quan khác với hai app kia |

## Rút ra
1. **Không app nào dẫn số công văn hay thông tư.** Chỉ nêu tên cơ quan. HocThiLaiXe.app dẫn đúng số văn bản (Công văn 2262/CSGT-P5,
   Thông tư 108/2026/TT-BCA, Luật 36/2024/QH15) kèm liên kết đến bản gốc và ngày rà soát, nên rõ ràng hơn.
2. Chỉ app của Works Nicely viết câu miễn trừ "không đại diện cơ quan nhà nước" ngay trên trang cửa hàng. Nên đưa câu
   tương tự lên mô tả Google Play của HocThiLaiXe.app khi phát hành (hiện chưa có trang Play).
3. Trang cửa hàng của cả ba không có FAQ. FAQ trong app là lợi thế; nên trả lời những thắc mắc người dùng hay hỏi trong
   đánh giá: dữ liệu lưu ở đâu, chấm điểm theo quy tắc nào, bộ câu hỏi bản nào.
4. Khai báo dữ liệu phải khớp thực tế (một app tự mâu thuẫn). Trước khi phát hành, điền Data safety của HocThiLaiXe.app theo
   đúng những gì app làm: học và thi thử chạy trên máy; mạng chỉ dùng cho Tin tức và liên kết ngoài; đăng nhập chỉ cho phòng
   thi bạn bè (chưa mở). Cần có trang chính sách riêng tư (việc chủ dự án còn nợ, xem LEGAL_COMPLIANCE).
5. Ghi rõ ngày hiệu lực của dữ liệu, tránh kiểu tiêu đề "2026" nhưng nội dung "2025".

## Đã làm trong app (màn FAQ & Trách nhiệm)
- Mục mới **Căn cứ pháp lý** (`lib/core/legal_sources.dart`): 4 văn bản/trang, mỗi dòng có phạm vi sử dụng và liên kết mở bản gốc;
  dòng ghi ngày rà soát `legalReviewedOn` (02/12/2026). Mỗi lần rà lại quy định phải sửa hằng số này.
- FAQ thêm: căn cứ pháp lý; đề thi thử có giống đề thật không; có mô phỏng/thực hành không; mẹo và giải thích; dữ liệu lưu ở đâu.
- Sửa câu "mỗi đề có ít nhất một câu điểm liệt" thành quy định đúng: **đúng một câu** (Công văn 2262/CSGT-P5), kèm lưu ý đề
  thi thử của app có thể có nhiều hơn một.
- Miễn trừ: thêm điểm về nguồn câu hỏi (không sửa nội dung, bản chính thức được ưu tiên) và ngày rà soát.

## Điểm đạt (ảnh chủ dự án gửi 2026-12-02)
Ảnh chụp một văn bản quy định sát hạch (không thấy tên văn bản trong ảnh), mục 3.1 và III.1:

| | C1 | C | D1, D2, D |
|---|---|---|---|
| Số câu | 60 | 70 | 80 |
| Thời gian (phút) | 40 | 47 | 53 |
| Điểm đạt tối thiểu | 54 | 63 | 72 |

Khớp với `PracticeExamConfig.supported`. Mỗi câu 1 điểm. Đây là xác nhận trực tiếp cho điểm đạt C1, C, D từ 01/03/2027
(trước đó chỉ có nguồn báo cho hạng B). Mức đạt đến hết 28/02/2027 (C1 32, C 36, D 41) đã đối chiếu ngày 04/12/2026 với Phụ lục IV mục A Thông tư 12/2025/TT-BCA (bản PDF trên cổng cơ quan nhà nước). Ứng dụng không có hạng B.
