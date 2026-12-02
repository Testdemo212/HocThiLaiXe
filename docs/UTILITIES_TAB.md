# HocThiLaiXe.app (Version 1) — Tab 4 "Tiện ích"

Cập nhật: 2026-12-02. Mã nguồn: `lib/features/utilities/`. Khảo sát nền: [`EXTERNAL_RESEARCH.md`](EXTERNAL_RESEARCH.md).

## 1. Mục đích
Gom các chức năng phụ trợ vào một tab, tách khỏi phần học và thi (vốn chạy hoàn toàn offline, không cần đăng nhập).
Mở tab không gọi mạng; chỉ khi người dùng mở mục Tin tức thì app mới tải RSS.

| Nhóm | Mục | Hành vi |
|---|---|---|
| Tra cứu | Tra cứu phạt nguội | Mở website Cục CSGT trong trình duyệt |
| | Hồ sơ & kết quả sát hạch | Mở Cổng Dịch vụ công quốc gia (xem mục 4 về giới hạn) |
| | Ứng dụng VNeTraffic | Mở trang tìm kiếm Google Play |
| | Thông tư 108/2026/TT-BCA | Mở trang văn bản trên thuvienphapluat.vn |
| Tin tức | Tin giao thông | Màn hình danh sách tiêu đề từ RSS, lọc theo từ khóa giao thông |
| | Tin sát hạch & đào tạo lái xe | Như trên, lọc theo từ khóa giấy phép lái xe, sát hạch, bằng lái |
| Góp ý & hỗ trợ | Gửi góp ý, báo lỗi câu hỏi | Soạn nội dung (Góp ý / Báo lỗi câu hỏi / Cần hỗ trợ) rồi mở ứng dụng thư |
| | Email hỗ trợ | Mở thư mới tới hộp thư hỗ trợ (hoặc sao chép địa chỉ nếu máy không có ứng dụng thư) |
| Thông tin | Câu hỏi thường gặp & Trách nhiệm | Chuyển từ tab Cá nhân sang đây để không trùng lặp |

## 2. Tin tức
- **Nguồn** (`newsSources`): VnExpress (`thoi-su.rss`, `oto-xe-may.rss`), Tuổi Trẻ (`xe.rss`, `phap-luat.rss`), Báo Chính phủ
  (`baochinhphu.vn/rss`). Cả năm địa chỉ trả về HTTP 200 và RSS 2.0 khi kiểm tra ngày 2026-12-02.
- **Cách lọc:** các nguồn là chuyên mục chung, không có chuyên mục riêng về sát hạch. App tải song song, gộp, bỏ trùng theo
  liên kết, lọc theo từ khóa (`matchesTopic`), sắp xếp mới nhất trước, tối đa 30 bài. Một nguồn lỗi không làm mất các nguồn
  khác; chỉ khi tất cả lỗi mới báo "Không tải được tin" kèm nút Thử lại.
- **Hạn chế đã biết:** vì lọc theo từ khóa, mục "Tin sát hạch & đào tạo lái xe" có thể trống trong những ngày không có bài
  nào nhắc tới các từ khóa; app hiển thị thông báo rõ ràng thay vì danh sách rỗng. Mẫu kiểm tra ngày 2026-12-02 chỉ có
  0-4 dòng chứa từ khóa trong mỗi nguồn. Muốn nhiều tin hơn cần thêm nguồn hoặc nguồn chuyên mục riêng.
- **Hiển thị:** tiêu đề, trích đoạn tối đa khoảng 180 ký tự, tên báo, thời gian tương đối. Bấm mở bài gốc trên trình duyệt.
  Không chép toàn văn, không lưu bài. Điều khoản nguồn: xem `LEGAL_COMPLIANCE.md` mục 4b.
- **Ngày giờ:** hai kiểu trong nguồn được hỗ trợ: RFC 822 (`Wed, 02 Dec 2026 14:41:00 +0700`) và `12/2/2026 2:41:00 PM`
  (Báo Chính phủ, hiểu là giờ Việt Nam). Kiểu lạ thì bài không có giờ và xếp cuối.

## 3. Góp ý và hỗ trợ
- App **không tự gửi** gì. Nội dung được dựng thành liên kết `mailto:` (tiêu đề `[HocThiLaiXe.app] <loại>`, thân thư kèm dòng
  "Ứng dụng: HocThiLaiXe.app (Version 1)") và giao cho ứng dụng thư. Không kèm dữ liệu cá nhân hay kết quả học.
- Hộp thư mặc định là email liên hệ đã công bố trong README (`pyincc@bothelper.vn`). Đổi khi build:
  `--dart-define=SUPPORT_EMAIL=<địa chỉ>`. Truyền giá trị rỗng thì app chuyển sang trang góp ý công khai của repo
  (`https://github.com/Testdemo212/HocThiLaiXe/issues/new?...`, cần tài khoản GitHub).
- Có nút "Sao chép nội dung" cho trường hợp máy không có ứng dụng thư.
- Báo lỗi câu hỏi: người dùng ghi số câu và nội dung; việc sửa bộ câu hỏi vẫn theo nguyên tắc bất biến trong
  `LEGAL_COMPLIANCE.md` mục 4 (không tự ý sửa 600 câu chuẩn; đối chiếu với bản PDF chính thức trước).

## 4. Điều chưa xác minh được (đọc trước khi phát hành)
- **Không có trang tra cứu "điểm thi" chính thức đã được xác minh.** Nguồn tìm được chỉ nói người dân có thể tra cứu tiến độ
  hồ sơ trực tuyến và đề xuất đăng ký sát hạch qua cổng dịch vụ công; không có đường dẫn cụ thể tới trang xem điểm lý
  thuyết. Vì vậy mục này mở trang chủ Cổng Dịch vụ công quốc gia và ghi rõ điểm buổi thi do trung tâm sát hạch hoặc cơ sở đào
  tạo công bố. **Chủ dự án cần cung cấp hoặc xác nhận đường dẫn chính thức**, rồi sửa trong `lookupLinks`.
- Hai website `csgt.vn` và `dichvucong.gov.vn` không truy cập được từ môi trường build của tôi, nên **chưa kiểm tra bằng
  mắt** nội dung và đường dẫn trang con. Hiện chỉ dùng trang chủ để tránh liên kết gãy. Cần thử trên điện thoại thật.
- Liên kết Thông tư 108/2026/TT-BCA lấy từ kết quả tìm kiếm của thuvienphapluat.vn; chưa mở thử.
- Các từ khóa lọc tin và danh sách nguồn là lựa chọn của tôi, chưa có người dùng kiểm chứng.

## 5. Cách thêm hoặc sửa
| Việc | Sửa ở đâu |
|---|---|
| Thêm / đổi liên kết tra cứu | `lookupLinks` trong `data/utility_links.dart` (chỉ cần `https`) |
| Thêm / bỏ nguồn RSS | `newsSources` trong `logic/news_feed.dart` (RSS 2.0 có `item/title/link`) |
| Chỉnh từ khóa lọc | `_trafficKeywords`, `_trainingKeywords` cùng file |
| Đổi tên hiển thị, email, trang góp ý | `lib/core/brand.dart` |

## 6. Kiểm thử
`test/features/utilities/`: phân tích RSS và ngày giờ, lọc, bỏ trùng, sắp xếp, nguồn lỗi, mọi nguồn lỗi; soạn `mailto` và
trang issue; màn hình (mọi hàng mở đúng địa chỉ, tin tức, offline, góp ý, bố cục 320x568). `test/main_navigation_test.dart`
kiểm tra 4 tab và tên thương hiệu đầy đủ. Các test dùng bộ mở liên kết và bộ tải tin giả, không gọi mạng thật. Chưa
kiểm thử trên thiết bị thật với `url_launcher` và mạng thật.

## 7. Quyền và phụ thuộc
Android đã có quyền `INTERNET`. Thêm `<queries>` cho `https` và `mailto` để Android 11+ cho phép kiểm tra và mở ứng dụng
xử lý. Phụ thuộc mới: `http`, `xml`, `url_launcher`.
