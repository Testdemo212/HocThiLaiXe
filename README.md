# HocThiLaiXe.app

**Tài liệu định hướng sản phẩm và lưu vết phát triển — Version 1**

> Trạng thái: repository mới khởi tạo. README mô tả định hướng dự án, không khẳng định các tính năng, dịch vụ hoặc hạ tầng đã được triển khai.

## 1. Tổng quan

- **Sản phẩm:** HocThiLaiXe.app
- **Định hướng nền tảng:** Android, iOS và Web.
- **Chủ dự án:** Phan Thành Hưng.
- **Thiết kế:** Pyincc.
- **Liên hệ:** [pyincc@bothelper.vn](mailto:pyincc@bothelper.vn)
- **Website dự kiến:** [bothelper.vn/thiluyenlx](https://bothelper.vn/thiluyenlx)
- **Định hướng kinh doanh:** giai đoạn đầu dự kiến cung cấp miễn phí; mô hình thu phí trong tương lai cần được xác định và công bố riêng.

Ứng dụng hướng đến hỗ trợ người học ôn tập và luyện thi lý thuyết, tình huống mô phỏng và kiến thức sát hạch lái xe. Phạm vi dự kiến gồm các hạng B, C1, C, D1, D2, D, BE, C1E, CE, D1E, DE, và các hạng khác nếu có cơ sở cập nhật phù hợp.

## 2. Khu vực chức năng dự kiến

1. **Học:** học theo chủ đề hoặc hạng, xem giải thích và nội dung do dự án biên soạn.
2. **Ôn tập:** xem nội dung gần đây, câu trả lời sai, câu đã đánh dấu và câu điểm liệt theo bộ dữ liệu đã xác minh.
3. **Thi lý thuyết:** tạo đề theo cấu hình đã kiểm chứng, giới hạn thời gian, chấm kết quả và lưu lịch sử khi người dùng chọn.
4. **Thi mô phỏng:** luyện tình huống bằng phương tiện truyền thông có quyền sử dụng hợp lệ; quy tắc chấm điểm phải khớp tài liệu chính thức đang áp dụng.
5. **Quản trị nội dung:** quản lý và phát hành dữ liệu theo phiên bản, phân quyền và lưu vết thay đổi.

Đây là phạm vi mục tiêu, không phải cam kết các chức năng đã sẵn sàng hoặc thay thế tài liệu, đào tạo hoặc kỳ thi chính thức.

## 3. Nguyên tắc nguồn dữ liệu và quyền sử dụng

- **Nguồn chính thức:** ghi rõ cơ quan ban hành hoặc biên soạn, tên tài liệu, phiên bản/ngày phát hành và URL nguồn khi có.
- **Nguồn bên thứ ba:** không sao chép lời giải, mẹo, hình ảnh, video, mã nguồn hoặc nhãn hiệu nếu chưa có căn cứ và quyền sử dụng phù hợp.
- **Nội dung do dự án tạo:** phân biệt mã nguồn, thiết kế, giải thích, mẹo, tài liệu và media do dự án tạo với nội dung tham khảo.
- **Tính chính xác:** câu hỏi, đáp án, câu điểm liệt và quy tắc thi phải được kiểm tra theo nguồn có thẩm quyền và cập nhật theo phiên bản.

Không gán quyền sở hữu dự án đối với tài liệu hoặc thành phần của bên thứ ba. Khi chưa xác minh được quyền phân phối, ưu tiên lưu metadata và liên kết nguồn thay vì sao chép toàn văn.

## 4. Định hướng kỹ thuật

Kiến trúc dự kiến có thể gồm Flutter cho ứng dụng đa nền tảng và Supabase cho dữ liệu, xác thực, phân quyền và lưu trữ media. Đây là lựa chọn định hướng, chưa phải bằng chứng rằng hạ tầng đã được cấu hình.

- Không đưa secret, khóa dịch vụ đặc quyền hoặc thông tin đăng nhập vào mã nguồn hoặc client.
- Thiết kế quyền truy cập theo nguyên tắc tối thiểu; kiểm tra chính sách RLS và phân quyền quản trị trước khi đưa dữ liệu thật vào sử dụng.
- Lập kế hoạch backup, khôi phục, migration, giám sát lỗi và quy trình phát hành trước khi vận hành cho người dùng.
- Chỉ thu thập dữ liệu cá nhân cần thiết; công bố chính sách quyền riêng tư, thời hạn lưu trữ và cách xử lý yêu cầu trước khi mở dữ liệu cá nhân.

## 5. Tình trạng repository và cấu trúc dự kiến

Hiện repository đang ở giai đoạn khởi tạo tài liệu. Các thư mục dưới đây là **cấu trúc dự kiến**, không phải xác nhận rằng chúng đã tồn tại:

```text
HocThiLaiXe/
├── README.md
├── LICENSE                 # Chỉ thêm sau khi xác định chủ thể và điều khoản cấp phép
├── NOTICE                  # Ghi công và thông tin quyền sử dụng
├── docs/
│   ├── 01-scope-and-rules.md
│   ├── 02-data-and-versions.md
│   ├── 03-architecture-and-ui.md
│   ├── 04-changelog-and-ip.md
│   ├── privacy-policy.md
│   └── terms-of-use.md
├── supabase/
│   └── migrations/
└── mobile_flutter/
    ├── lib/
    └── pubspec.yaml
```

Chỉ thêm tài liệu, mã nguồn, migration và dữ liệu khi nội dung đã được rà soát, có người chịu trách nhiệm, không chứa secret và không xâm phạm quyền sử dụng của bên thứ ba.

## 6. Tài liệu và lưu vết phát triển

- `docs/01-scope-and-rules.md`: phạm vi, thuật ngữ, quy tắc nghiệp vụ và giả định cần xác minh.
- `docs/02-data-and-versions.md`: schema, nguồn dữ liệu, phiên bản, lịch sử cập nhật và quy trình kiểm duyệt.
- `docs/03-architecture-and-ui.md`: kiến trúc, luồng giao diện, bảo mật và vận hành.
- `docs/04-changelog-and-ip.md`: mốc phát triển, tác giả, nguồn tham khảo và quyền sử dụng.
- Chính sách quyền riêng tư và điều khoản sử dụng cần được chuẩn bị và rà soát phù hợp trước khi phát hành dịch vụ.

Mỗi thay đổi quan trọng cần có commit mô tả rõ mục đích, phạm vi, người/phân công chịu trách nhiệm hoặc liên kết đến issue/tài liệu liên quan.

## 7. Điều kiện trước khi phát hành thương mại

Trước khi cung cấp dịch vụ công khai, cần hoàn thiện tối thiểu:

- rà soát quyền sử dụng dữ liệu, câu hỏi và media;
- xác minh độ chính xác của bộ câu hỏi và quy tắc thi;
- xác định và kiểm tra kiến trúc, xác thực, phân quyền và bảo vệ dữ liệu;
- soạn chính sách quyền riêng tư và điều khoản sử dụng;
- thiết lập backup, giám sát, quy trình sửa lỗi và bản cập nhật;
- kiểm thử Android, iOS và Web; chạy build và kiểm thử tự động trước khi phát hành;
- xác định license, NOTICE và quy trình ghi nhận tác giả/nguồn.

Tài liệu này là định hướng dự án, không phải tư vấn pháp lý hoặc cam kết về tính tuân thủ. Các vấn đề pháp lý cụ thể cần được xác minh với cơ quan tư vấn phù hợp.

## 8. Nhật ký repository

- Repository được khởi tạo vào ngày 29/11/2026.
- GitHub xác nhận repository đang ở chế độ private với nhánh mặc định `main`.
- README đã được tạo để làm tài liệu định hướng ban đầu.
- Mọi thư mục, workflow, migration, dependency và hạ tầng nêu trong tài liệu cần được xác nhận bằng source và log build thực tế trước khi coi là đã triển khai.
