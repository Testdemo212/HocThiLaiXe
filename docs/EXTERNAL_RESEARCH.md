# HocThiLaiXe.app (Version 1) — Khảo sát bên ngoài

Cập nhật: 2026-12-02. Ghi lại những gì đã tìm, kết luận, và **những gì không tìm được**. Không phải ý kiến pháp lý.

## 1. Phạm vi và giới hạn của khảo sát
- **Đính chính (2026-12-02):** bản trước của tài liệu này ghi "không tìm được repo mã nguồn mở". Điều đó sai: lệnh
  `gh search repos` trả về rỗng do giới hạn của môi trường, nhưng tìm trên web thì thấy nhiều repo công khai (mục 2).
- Tôi chỉ đọc trang mô tả (README) của từng repo, **chưa đọc mã nguồn, chưa chạy thử, chưa kiểm tra giấy phép**. Vì vậy không
  sao chép mã hay dữ liệu từ các repo này; chỉ tham khảo cách tổ chức chức năng.
- Mô tả ứng dụng trên App Store là nội dung quảng cáo của nhà phát hành, tôi chưa cài dùng thử.
- Chưa mở được `csgt.vn` và `dichvucong.gov.vn` từ môi trường làm việc (xem [`UTILITIES_TAB.md`](UTILITIES_TAB.md) mục 4).

## 2. Các repo công khai về ôn thi GPLX (đọc README, 2026-12-02)
| Repo | Nền tảng | Điểm đáng tham khảo | Giới hạn nêu trong README |
|---|---|---|---|
| [David0892/on-thi-gplx](https://github.com/David0892/on-thi-gplx) | Flutter | Thi thử, ôn theo chủ đề, điểm liệt, câu sai, câu đã lưu, thư viện biển báo, tìm kiếm, mẹo, hỏi đáp; không tài khoản, dữ liệu trên máy. PDF chính thức lưu cùng repo, script dựng nội dung **tự kiểm tra chéo và báo lỗi** khi sai. Giải thích tự biên soạn, ghi rõ không chính thức | README không nêu thông số đề từng hạng |
| [yentacute/on-gplx](https://github.com/yentacute/on-gplx) | Expo / React Native | 5 tab: Trang chủ · Ôn tập · Thi thử · Biển báo · Cá nhân. Mỗi câu có `licenseTypes`; thi ngẫu nhiên đúng số câu, thời gian, điểm đạt của hạng | Dữ liệu chưa gắn hạng xe máy nên các hạng đó bị khóa |
| [litequang/GPLX](https://github.com/litequang/GPLX) | PWA (HTML/JS) | Tổng quan tiến độ, mục tiêu 30 câu/ngày, tìm kiếm không dấu, lọc chủ đề, thư viện 340 biển báo, xuất/nhập JSON tiến độ | Nói rõ chỉ sửa câu 1, 2, 600 theo PDF, chưa xác minh hết 600 câu và phạm vi điểm liệt từng hạng |
| [lttkiet/gplx-vietnam](https://github.com/lttkiet/gplx-vietnam) | Web | 600 câu, 6 chương, 60 điểm liệt, 319 ảnh; đáp án lấy từ **gạch chân trong PDF**, không tự thêm giải thích | Hạng B |
| [mythptd/learning-drive](https://github.com/mythptd/learning-drive) | Web tĩnh | 60 đề cố định dùng đủ 60 câu điểm liệt, không đề nào trùng câu liệt, phủ cả 600 câu | Hạng B; dữ liệu lấy từ lttkiet |
| [thichuong/On_THI_GPLX_B](https://github.com/thichuong/On_THI_GPLX_B) | Web | Đề ngẫu nhiên **theo tỉ lệ 6 chương**, hẹn giờ | Hạng B |
| [HoaTran186/Website_THI_LT_ONLINE](https://github.com/HoaTran186/Website_THI_LT_ONLINE) | Web | Lưới câu hỏi kiểu máy thi, xem lại bài so đáp án, tìm theo từ khóa hoặc mã câu | Dùng tên hạng cũ (B1, B2); không khớp bộ 2025 |
| [Duclongka/Onthilaixe](https://github.com/Duclongka/Onthilaixe) | Web full-stack | Ôn theo 6 chương, chuyên đề 60 câu điểm liệt | Chưa đọc kỹ |
| [o0oboao0o/gplx](https://github.com/o0oboao0o/gplx) | Web 1 file | Chạy từ một file HTML | Chưa đọc kỹ |

**Điểm chung đáng học:** (1) mọi repo nghiêm túc đều tách *nội dung chính thức* khỏi *nội dung tự biên soạn* và ghi rõ;
(2) phần lớn lấy đáp án từ gạch chân trong PDF và nói thẳng rằng chưa đối chiếu hết; (3) một số có bước kiểm tra tự động
dữ liệu; (4) tìm kiếm không dấu và mục tiêu học mỗi ngày là tính năng phổ biến, HocThiLaiXe.app chưa có.

## 3. Chức năng các ứng dụng ôn thi 600 câu (App Store và repo ở mục 2)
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
| Tìm kiếm câu hỏi theo nội dung hoặc đáp án, kể cả không dấu | Có | **Chưa có** |
| Mục tiêu học mỗi ngày, xuất/nhập tiến độ | Có (litequang/GPLX) | **Chưa có** (nhập/xuất sẽ gắn với sao lưu Google Drive, xem ONLINE_EXAM_DESIGN) |
| Chỉnh cỡ chữ | Có | **Chưa có** |
| Mẹo trả lời, giải thích đáp án chi tiết, video | Có | **Chưa có** (cần nội dung tự biên soạn, tách khỏi bộ chuẩn) |
| Nhắc nhở, widget, đếm ngược ngày thi | Có | **Chưa có** |
| Tra cứu luật giao thông, nghị định xử phạt | Có | Chỉ liên kết văn bản (Thông tư 108/2026) |
| Sa hình, 120 tình huống mô phỏng | Có (ứng dụng cũ) | Không làm: Nghị định 94/2026/NĐ-CP bãi bỏ sát hạch mô phỏng |
| Phòng thi nhiều người | Không thấy | Có thiết kế, chưa mở ([`ONLINE_EXAM_DESIGN.md`](ONLINE_EXAM_DESIGN.md)) |

**Đề xuất tiếp theo, chưa làm, chờ chủ dự án chọn:** (1) tìm kiếm câu hỏi, (2) chỉnh cỡ chữ, (3) đếm ngược ngày thi và nhắc
học. Cả ba chạy offline, không cần máy chủ.

## 4. Thông tin pháp lý và quy định liên quan tab Tiện ích
- Thông tư 108/2026/TT-BCA ban hành ngày 29/06/2026, có hiệu lực từ 01/07/2026, quy định về sát hạch, cấp giấy phép lái xe.
- Nghị định 94/2026/NĐ-CP ngày 31/3/2026 về đào tạo và sát hạch lái xe, hiệu lực 01/7/2026, bãi bỏ nội dung sát hạch mô
  phỏng các tình huống giao thông.
- Phạt nguội tra được trên website Cục CSGT và ứng dụng VNeTraffic (bài của ViettelStore, tháng 10/2026).
- Cục CSGT Hà Nội cho biết người dân có thể tra cứu tiến độ xử lý hồ sơ trực tuyến; có đề xuất cho đăng ký sát hạch, cấp
  giấy phép lái xe qua cổng dịch vụ công trực tuyến (bản đề xuất tháng 01/2026).
- Dự thảo của Bộ Công an về kiểm tra phục hồi điểm giấy phép lái xe nêu số câu và ngưỡng đạt riêng (ví dụ B1: 60 câu, đạt
  từ 54). Đây là **dự thảo**, không liên quan tới cấu trúc đề sát hạch trong app và không được dùng làm căn cứ.

## 5. Đối chiếu cơ cấu đề với Công văn 2262/CSGT-P5
Đọc trực tiếp bản PDF công văn (Mục II) và so với `ExamBuilder` trong mã nguồn hiện tại.

| Hạng | Tổng | Quy định chung, quy tắc | Điểm liệt | Văn hóa, PCCC | Kỹ thuật lái | Cấu tạo, sửa chữa | Báo hiệu | Sa hình, xử lý tình huống |
|---|---|---|---|---|---|---|---|---|
| B | 30 | 8 | 1 | 1 | 1 | 1 | 9 | 9 |
| C1 | 35 | 10 | 1 | 1 | 2 | 1 | 10 | 10 |
| C | 40 | 10 | 1 | 1 | 2 | 1 | 14 | 11 |
| D1, D2, D (cùng nhóm BE, C1E, CE, D1E, D2E, DE) | 45 | 10 | 1 | 1 | 2 | 1 | 16 | 14 |

Bố cục 600 câu: chương I 1-180, II 181-205, III 206-263, IV 264-300, V 301-485, VI 486-600 (khớp với 6 chương trong app).
Câu điểm liệt: 60 câu, **mỗi đề có một câu**; sai thì không đạt dù các câu khác đúng.

**Chênh lệch giữa app và công văn (chưa sửa, chờ chủ dự án quyết):**
1. `ExamBuilder` rút ngẫu nhiên từ cả 600 câu, **không theo hạn mức từng nhóm** ở bảng trên. Đề thật luôn có đủ các nhóm.
2. App bảo đảm **ít nhất một** câu điểm liệt nhưng không giới hạn số lượng. Vì 60/600 là 10%, đề B 30 câu trung bình có khoảng 3 câu
   điểm liệt, trong khi đề thật có đúng 1. Bài thi thử của app khắt khe hơn thật.
3. Công văn **không nêu điểm đạt**. Với cấu trúc từ 01/03/2027, **ảnh chụp văn bản quy định sát hạch do chủ dự án gửi
   (2026-12-02) xác nhận cả 4 nhóm**: B 50 câu/33 phút/đạt 45, C1 60/40/54, C 70/47/63, D1-D2-D 80/53/72, mỗi câu 1 điểm
   (khớp `PracticeExamConfig.supported`; ảnh không hiện tên văn bản). Mức đạt đến hết 28/02/2027 (27, 32, 36, 41 trong app)
   vẫn **chưa được đối chiếu lại** với văn bản.
4. Chưa tìm thấy bảng **hạn mức theo nhóm cho đề 50/60/70/80 câu** từ 01/03/2027 trong Thông tư 108/2026. Nếu sửa mục 1 cho đề
   cũ mà để đề mới rút tự do thì không nhất quán; cần đọc phụ lục của thông tư trước.
5. Thông tư 108/2026 bỏ bài thi mô phỏng và nêu hướng điều chỉnh nội dung câu hỏi để hạn chế "học mẹo, thi mẹo". App không có
   mô phỏng, nên phù hợp; nhưng không nên thêm "mẹo trả lời" kiểu các app khác mà không có người có chuyên môn duyệt.

## 5b. Gợi ý trình bày tối ưu (từ các repo và văn bản)
- Tên hạng và số câu trên mọi màn hình lấy từ `PracticeExamConfig`, đã đúng. Có thể thêm dòng "Đề thật gồm X câu: 8 quy tắc,
  9 biển báo, 9 sa hình…" ở màn thi để người học thấy đề được chia nhóm (chỉ làm khi mục 1 ở trên được sửa).
- Thêm tìm kiếm không dấu theo từ khóa hoặc số câu (có ở yentacute, litequang, HoaTran186).
- Thêm mục tiêu mỗi ngày (litequang) và đếm ngược ngày thi.
- Ghi rõ trong FAQ nguồn dữ liệu và phần nào đã/chưa đối chiếu với PDF (cách các repo nghiêm túc đang làm).
- Kiểm tra dữ liệu tự động như David0892 (script dựng nội dung fail khi không khớp PDF): phù hợp với kế hoạch đối chiếu đầy đủ
  `bank.json` với PDF đã nêu trong tài liệu bàn giao.

## 6. Nguồn tin RSS
| Nguồn | Địa chỉ | Kiểm tra 2026-12-02 | Ghi chú |
|---|---|---|---|
| VnExpress | `vnexpress.net/rss/thoi-su.rss`, `.../oto-xe-may.rss` | HTTP 200, 60 bài mỗi nguồn | Miễn phí cho cá nhân và tổ chức phi lợi nhuận, phải ghi rõ nguồn; VnExpress có quyền yêu cầu ngừng bất cứ lúc nào |
| Tuổi Trẻ | `tuoitre.vn/rss/xe.rss`, `.../phap-luat.rss` | HTTP 200, 50 bài mỗi nguồn | Chưa tìm thấy điều khoản sử dụng nguồn cấp tin |
| Báo Chính phủ | `baochinhphu.vn/rss` | HTTP 200, 50 bài | Nguồn cấp chỉ có trường bản quyền, không có điều khoản tái sử dụng; chỉ có một nguồn tổng hợp, không có nguồn riêng cho giao thông |
| Thanh Niên | `thanhnien.vn/rss/xe.rss` | HTTP 200 nhưng không có bài khớp từ khóa | **Không dùng** |
| Thanh Niên | `thanhnien.vn/rss/thoi-su/giao-thong.rss` | HTTP 404 | **Không dùng** |

## 7. Nguồn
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
- Repo: [David0892/on-thi-gplx](https://github.com/David0892/on-thi-gplx), [yentacute/on-gplx](https://github.com/yentacute/on-gplx),
  [litequang/GPLX](https://github.com/litequang/GPLX), [lttkiet/gplx-vietnam](https://github.com/lttkiet/gplx-vietnam),
  [mythptd/learning-drive](https://github.com/mythptd/learning-drive), [thichuong/On_THI_GPLX_B](https://github.com/thichuong/On_THI_GPLX_B),
  [HoaTran186/Website_THI_LT_ONLINE](https://github.com/HoaTran186/Website_THI_LT_ONLINE), [Duclongka/Onthilaixe](https://github.com/Duclongka/Onthilaixe),
  [o0oboao0o/gplx](https://github.com/o0oboao0o/gplx)
- [Công văn 2262/CSGT-P5 (PDF)](https://cdn.thuvienphapluat.vn/phap-luat/2022-2/LVPD/nam-2025/cong-van-2262.pdf)
- [Cấu trúc đề từ 01/3/2027 (Thư viện Pháp luật)](https://thuvienphapluat.vn/hoi-dap-phap-luat/tu-132027-thi-ly-thuyet-bang-c1-bao-nhieu-cau-138099572.html)
- [Những điểm mới trong sát hạch lái xe (Báo Lâm Đồng)](https://baolamdong.vn/nhung-diem-moi-trong-sat-hach-lai-xe-451587.html)
- [Luật Trật tự, an toàn giao thông đường bộ 2024, Điều 57 về các hạng giấy phép lái xe](https://hethongphapluat.com/luat-trat-tu-an-toan-giao-thong-duong-bo-2024/khoan-1-dieu-57)
