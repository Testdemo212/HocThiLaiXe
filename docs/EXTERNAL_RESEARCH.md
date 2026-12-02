# HocThiLaiXe.app (Version 1) — Khảo sát bên ngoài

Cập nhật: 2026-12-02. Ghi lại những gì đã tìm, kết luận, và **những gì không tìm được**. Không phải ý kiến pháp lý.

## 1. Phạm vi và giới hạn của khảo sát
- **Không tìm được kho mã nguồn mở nào** để tham khảo. Tìm trên web và tìm repo bằng `gh search repos` (hai cụm từ "gplx 600
  cau hoi" và "on thi bang lai xe flutter") đều không trả về kết quả; có thể do giới hạn của môi trường chứ không chắc là
  không có repo. Vì vậy phần "repo ngoài" thực tế là khảo sát **mô tả của các ứng dụng cùng loại trên App Store**.
  Đây là nội dung quảng cáo của nhà phát hành, tôi chưa cài hay dùng thử các ứng dụng này.
- Chưa mở được `csgt.vn` và `dichvucong.gov.vn` từ môi trường làm việc (xem [`UTILITIES_TAB.md`](UTILITIES_TAB.md) mục 4).

## 2. Chức năng các ứng dụng ôn thi 600 câu trên App Store
Tổng hợp từ mô tả của các ứng dụng (nguồn ở mục 5):

| Chức năng | Có ở ứng dụng khác | Trạng thái ở HocThiLaiXe.app |
|---|---|---|
| Học offline, không cần mạng | Có | Có |
| 600 câu, 60 câu điểm liệt, chia theo chủ đề / chương | Có | Có |
| Thi thử theo cấu trúc đề, có tính giờ, chấm tức thì | Có | Có |
| Danh sách câu làm sai, câu hay sai, đánh dấu câu khó | Có | Có |
| Thống kê tiến độ, lịch sử kết quả | Có | Có |
| Danh sách biển báo | Có | Có (Các biển báo) |
| Tra cứu phạt nguội | Có (một số ứng dụng) | Có, qua liên kết trong Tiện ích |
| Góp ý, email hỗ trợ trong ứng dụng | Có (một số ứng dụng) | Có, tab Tiện ích |
| Tìm kiếm câu hỏi theo nội dung hoặc đáp án | Có | **Chưa có** |
| Chỉnh cỡ chữ | Có | **Chưa có** |
| Mẹo trả lời, giải thích đáp án chi tiết, video | Có | **Chưa có** (cần nội dung tự biên soạn, tách khỏi bộ chuẩn) |
| Nhắc nhở, widget, đếm ngược ngày thi | Có | **Chưa có** |
| Tra cứu luật giao thông, nghị định xử phạt | Có | Chỉ liên kết văn bản (Thông tư 108/2026) |
| Sa hình, 120 tình huống mô phỏng | Có (ứng dụng cũ) | Không làm: Nghị định 94/2026/NĐ-CP bãi bỏ sát hạch mô phỏng |
| Phòng thi nhiều người | Không thấy | Có thiết kế, chưa mở ([`ONLINE_EXAM_DESIGN.md`](ONLINE_EXAM_DESIGN.md)) |

**Đề xuất tiếp theo, chưa làm, chờ chủ dự án chọn:** (1) tìm kiếm câu hỏi, (2) chỉnh cỡ chữ, (3) đếm ngược ngày thi và nhắc
học. Cả ba chạy offline, không cần máy chủ.

## 3. Thông tin pháp lý và quy định liên quan tab Tiện ích
- Thông tư 108/2026/TT-BCA ban hành ngày 29/06/2026, có hiệu lực từ 01/07/2026, quy định về sát hạch, cấp giấy phép lái xe.
- Nghị định 94/2026/NĐ-CP ngày 31/3/2026 về đào tạo và sát hạch lái xe, hiệu lực 01/7/2026, bãi bỏ nội dung sát hạch mô
  phỏng các tình huống giao thông.
- Phạt nguội tra được trên website Cục CSGT và ứng dụng VNeTraffic (bài của ViettelStore, tháng 10/2026).
- Cục CSGT Hà Nội cho biết người dân có thể tra cứu tiến độ xử lý hồ sơ trực tuyến; có đề xuất cho đăng ký sát hạch, cấp
  giấy phép lái xe qua cổng dịch vụ công trực tuyến (bản đề xuất tháng 01/2026).
- Dự thảo của Bộ Công an về kiểm tra phục hồi điểm giấy phép lái xe nêu số câu và ngưỡng đạt riêng (ví dụ B1: 60 câu, đạt
  từ 54). Đây là **dự thảo**, không liên quan tới cấu trúc đề sát hạch trong app và không được dùng làm căn cứ.

## 4. Nguồn tin RSS
| Nguồn | Địa chỉ | Kiểm tra 2026-12-02 | Ghi chú |
|---|---|---|---|
| VnExpress | `vnexpress.net/rss/thoi-su.rss`, `.../oto-xe-may.rss` | HTTP 200, 60 bài mỗi nguồn | Miễn phí cho cá nhân và tổ chức phi lợi nhuận, phải ghi rõ nguồn; VnExpress có quyền yêu cầu ngừng bất cứ lúc nào |
| Tuổi Trẻ | `tuoitre.vn/rss/xe.rss`, `.../phap-luat.rss` | HTTP 200, 50 bài mỗi nguồn | Chưa tìm thấy điều khoản sử dụng nguồn cấp tin |
| Báo Chính phủ | `baochinhphu.vn/rss` | HTTP 200, 50 bài | Nguồn cấp chỉ có trường bản quyền, không có điều khoản tái sử dụng; chỉ có một nguồn tổng hợp, không có nguồn riêng cho giao thông |
| Thanh Niên | `thanhnien.vn/rss/xe.rss` | HTTP 200 nhưng không có bài khớp từ khóa | **Không dùng** |
| Thanh Niên | `thanhnien.vn/rss/thoi-su/giao-thong.rss` | HTTP 404 | **Không dùng** |

## 5. Nguồn
- Mô tả ứng dụng trên App Store: [Ôn Thi GPLX - Bộ đề chính thức](https://apps.apple.com/kn/app/%C3%B4n-thi-gplx-b%E1%BB%99-%C4%91%E1%BB%81-ch%C3%ADnh-th%E1%BB%A9c/id1555260879),
  [600 - Câu Hỏi Giấy Phép Lái Xe](https://apps.apple.com/vn/app/id1520672917),
  [Ôn Thi GPLX 600 Câu - GoTest](https://apps.apple.com/us/app/id6458978199),
  [Ôn Thi GPLX 600 Câu (2025)](https://apps.apple.com/app/id6746728774),
  [Ôn Thi GPLX - 600 Câu Hỏi Mới](https://apps.apple.com/vn/app/%C3%B4n-thi-gplx-600-c%C3%A2u-h%E1%BB%8Fi-m%E1%BB%9Bi/id1254929986)
- [Thông tư 108/2026/TT-BCA](https://thuvienphapluat.vn/documents/law.aspx?id=k%3DpBME56Y3Tn)
- [Dự thảo kiểm tra phục hồi điểm GPLX, Bộ Công an](https://bocongan.gov.vn/media/bca-media/library-20260515162111-ca147c59-dfcb-40bb-9e72-824e00c49cc7-mau-02.docx)
- [CSGT Hà Nội: tra cứu tiến độ hồ sơ trực tuyến](https://daibieunhandan.vn/moi-ngay-5-6-ky-sat-hach-csgt-ha-noi-giai-quyet-nhu-cau-thi-lai-xe-tang-cao-10408983.html)
- [Đề xuất đăng ký sát hạch qua cổng dịch vụ công](https://lsvn.vn/de-xuat-dang-ky-sat-hach-cap-giay-phep-lai-xe-qua-cong-dich-vu-cong-truc-tuyen-a168490.html)
- [Tra cứu phạt nguội, ViettelStore](https://viettelstore.vn/tin-tuc/tra-cuu-phat-nguoi)
- [Điều khoản RSS của VnExpress](https://e.vnespress.mid.vncdn.vn/rss)
