# HocThiLaiXe.app

**Tài liệu định hướng sản phẩm và lưu vết phát triển — Version 1**

> Trạng thái: khởi tạo tài liệu dự án. Nội dung mô tả định hướng và kế hoạch, không khẳng định các tính năng hay hạ tầng đã được triển khai.

## 1. Tổng quan

- **Sản phẩm:** HocThiLaiXe.app
- **Định hướng nền tảng:** Android, iOS và Web.
- **Chủ dự án:** Phan Thành Hưng.
- **Thiết kế:** Pyincc.
- **Liên hệ:** [pyincc@bothelper.vn](mailto:pyincc@bothelper.vn)
- **Website dự kiến:** [bothelper.vn/thiluyenlx](https://bothelper.vn/thiluyenlx)
- **Định hướng kinh doanh:** giai đoạn đầu dự kiến cung cấp miễn phí; các tính năng hoặc mô hình thu phí trong tương lai sẽ được xác định riêng và công bố minh bạch.

Ứng dụng hướng đến hỗ trợ người học ôn tập và luyện thi lý thuyết, tình huống mô phỏng sát hạch lái xe. Phạm vi dự kiến gồm các hạng B, C1, C, D1, D2 và D; nội dung, cách phân loại và quy tắc thi cần được đối chiếu với quy định chính thức đang có hiệu lực trước mỗi bản phát hành.

## 2. Khu vực chức năng dự kiến

1. **Học:** học theo chủ đề/hạng, xem giải thích và nội dung hỗ trợ do dự án biên soạn.
2. **Ôn tập:** xem nội dung gần đây, câu trả lời sai hoặc đã đánh dấu, và câu điểm liệt theo bộ dữ liệu được xác minh.
3. **Thi lý thuyết:** tạo đề theo cấu hình đã kiểm chứng, giới hạn thời gian, chấm kết quả và lưu lịch sử khi người dùng lựa chọn.
4. **Thi mô phỏng:** luyện tình huống bằng phương tiện truyền thông có quyền sử dụng hợp lệ; quy tắc chấm điểm phải khớp tài liệu chính thức áp dụng.
5. **Quản trị nội dung:** quản lý và phát hành dữ liệu theo phiên bản, có phân quyền và lưu vết thay đổi.

Đây là phạm vi mục tiêu, không phải cam kết rằng các chức năng đã sẵn sàng hoặc thay thế tài liệu, đào tạo hay kỳ thi chính thức.

## 3. Nguyên tắc nguồn dữ liệu và quyền sử dụng

- **Nguồn chính thức:** ghi rõ tên tài liệu, cơ quan ban hành/biên soạn, phiên bản hoặc ngày phát hành và URL nguồn khi có. Chỉ đưa bản sao toàn văn, hình ảnh hoặc nội dung trích xuất vào repository sau khi đã xác minh điều kiện công bố, quyền sử dụng và các giới hạn liên quan. Việc tài liệu được truy cập công khai không tự động đồng nghĩa mọi thành phần trong đó được phép tái phân phối.
- **Nguồn bên thứ ba:** không sao chép lời giải, mẹo, hình ảnh, video, mã nguồn hoặc nhãn hiệu nếu chưa có căn cứ/quyền sử dụng phù hợp. Lưu thông tin giấy phép và ghi công theo yêu cầu của chủ thể quyền.
- **Nội dung do dự án tạo:** phân biệt rõ mã nguồn, thiết kế, giải thích, mẹo, tài liệu và media do nhóm dự án tạo với nội dung tham khảo. Ghi tác giả, nguồn, ngày cập nhật và giấy phép/quyền áp dụng cho từng loại nội dung.
- **Tính chính xác:** dữ liệu câu hỏi, đáp án, câu điểm liệt và quy tắc thi phải được kiểm tra theo nguồn có thẩm quyền và cập nhật theo phiên bản. README không thay thế việc kiểm duyệt nội dung trước phát hành.

Không gán quyền sở hữu của dự án đối với tài liệu hoặc thành phần của bên thứ ba. Khi chưa xác minh được quyền phân phối, ưu tiên lưu metadata và liên kết nguồn thay vì đưa bản sao vào GitHub.

## 4. Định hướng kỹ thuật

Kiến trúc dự kiến có thể gồm Flutter cho ứng dụng đa nền tảng và Supabase cho dữ liệu, xác thực, phân quyền và lưu trữ media. Đây là lựa chọn định hướng; chỉ mô tả là công nghệ đang dùng sau khi được triển khai và xác nhận trong repository.

- Không đưa secret, khóa dịch vụ đặc quyền hoặc thông tin đăng nhập vào mã nguồn/client.
- Thiết kế quyền truy cập theo nguyên tắc tối thiểu; kiểm tra chính sách RLS và phân quyền quản trị trước khi đưa dữ liệu thật vào sử dụng.
- Lập kế hoạch backup/khôi phục, migration, giám sát lỗi và quy trình phát hành trước khi vận hành cho người dùng.
- Chỉ thu thập dữ liệu cá nhân cần thiết; công bố chính sách quyền riêng tư, thời hạn lưu trữ và cách xử lý yêu cầu của người dùng trước khi mở dịch vụ.

## 5. Tình trạng repository và cấu trúc dự kiến

Hiện repository mới có `README.md`. Các thư mục bên dưới là **cấu trúc dự kiến**, không phải xác nhận rằng chúng đã tồn tại:

```text
HocThiLaiXe/
├── README.md
├── LICENSE                 # Chỉ thêm sau khi xác định chủ thể và điều khoản cấp phép
├── NOTICE                  # Nguồn, ghi công và thông tin quyền sử dụng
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

Chỉ thêm tài liệu, mã nguồn, migration và dữ liệu khi nội dung đã được rà soát, có người chịu trách nhiệm và không chứa secret hoặc dữ liệu không được phép công bố. Không chọn giấy phép mã nguồn mở mặc định nếu dự án chưa quyết định rõ quyền cấp phép; quyền tác giả và giấy phép của mã nguồn cũng không tự động bao phủ dữ liệu, thương hiệu hay media.

## 6. Tài liệu và lưu vết phát triển

- `docs/01-scope-and-rules.md`: phạm vi, thuật ngữ, quy tắc nghiệp vụ và các giả định cần xác minh.
- `docs/02-data-and-versions.md`: schema, nguồn dữ liệu, phiên bản, lịch sử cập nhật và quy trình kiểm duyệt.
- `docs/03-architecture-and-ui.md`: kiến trúc, luồng giao diện, bảo mật và vận hành.
- `docs/04-changelog-and-ip.md`: mốc phát triển, tác giả, nguồn tham khảo và quyền sử dụng.
- Chính sách quyền riêng tư và điều khoản sử dụng cần được chuẩn bị, rà soát phù hợp trước khi phát hành dịch vụ.

Mỗi thay đổi quan trọng nên có commit mô tả rõ mục đích, ngày thực hiện và liên kết tới tài liệu/issue liên quan. Không dùng lịch sử Git như bằng chứng duy nhất về quyền sở hữu hoặc quyền phân phối nội dung.

## 7. Điều kiện trước khi phát hành thương mại

Trước khi cung cấp dịch vụ công khai, cần hoàn thiện và rà soát tối thiểu: quyền sử dụng dữ liệu và media; độ chính xác của bộ câu hỏi/quy tắc thi; bảo mật và phân quyền; chính sách quyền riêng tư; điều khoản sử dụng; hỗ trợ người dùng; sao lưu và khôi phục; quy trình cập nhật/thu hồi nội dung; cùng các yêu cầu pháp lý áp dụng cho nền tảng và thị trường mục tiêu.

Tài liệu này là định hướng dự án, không phải tư vấn pháp lý hay cam kết về tính tuân thủ. Các vấn đề pháp lý cụ thể cần được xác minh với nguồn chính thức hoặc chuyên gia phù hợp.
