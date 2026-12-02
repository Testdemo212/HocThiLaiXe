# Phòng thi online: chọn backend cho vận hành thương mại

Trạng thái: **đề xuất để chủ dự án quyết định**, chưa có mã. Cập nhật: 2026-12-02.
Thay thế mục "Supabase hay Firebase" trong [`ONLINE_EXAM_DESIGN.md`](ONLINE_EXAM_DESIGN.md) §1 nếu được chấp thuận.

## 1. Hiện trạng thật của mã nguồn

- Phòng online, thi chấm bằng máy chủ, sao lưu Drive: **chưa có dòng mã nào**, mới là thiết kế.
- Supabase hiện chỉ dùng cho **đăng nhập email** (`login_screen.dart`, `profile_screen.dart`, `main.dart`). Bộ 600 câu, tiến độ, thi thử đều chạy offline trong máy.
- File SQL gốc (14 bảng, RLS, lượt 5/ngày) **không nằm trong repo**, nên chưa có mã nào gọi hàm phía máy chủ.
- Vì vậy đổi backend bây giờ gần như không làm mất công đã làm. Sau khi viết xong phòng online, đổi sẽ đắt hơn nhiều.

## 2. Ba phương án

| | A. Giữ Supabase | B. Firebase (Auth + Firestore + Cloud Functions) | C. Cloud Run + Cloud SQL |
|---|---|---|---|
| Dữ liệu | Postgres, RLS, SQL gốc đã có | NoSQL, viết lại logic lượt, khóa, chấm điểm thành Functions | Postgres tự quản lý |
| Chi phí khởi đầu | Chưa kiểm chứng giá trong phiên này | Hạn mức miễn phí lớn, cần gói Blaze để dùng Functions | Có phí cố định hằng tháng cho Cloud SQL |
| Cùng hệ Google với Play, đăng nhập Google, Drive | Không | Có: một tài khoản, một bảng điều khiển, Play Integrity cho App Check | Có |
| Công vận hành | Thấp | Thấp, không có máy chủ để vá | Cao nhất |
| Rủi ro | Có nơi báo bị chặn ở một số mạng (Ấn Độ, Indonesia, UAE); chưa thấy báo cáo tại Việt Nam | Không có kiểm soát chi phí cứng, khóa vào hệ Google | Quá nặng cho giai đoạn đầu |

**Đề xuất: B (Firebase)**, vì chủ dự án đã có tài khoản Google nhà phát triển, đăng nhập Google và sao lưu Drive vốn đã dùng hệ Google, và Firebase cho App Check (Play Integrity) chặn bản app giả gọi vào backend. Nếu lý do bỏ Supabase chỉ là bị chặn mạng thì A kèm proxy cũng là lựa chọn rẻ hơn, nhưng cần chủ dự án xác nhận lý do.

## 3. Chi phí (hạn mức miễn phí, số liệu trang giá Firebase đọc ngày 02/12/2026)

| Dịch vụ | Miễn phí | Vượt mức |
|---|---|---|
| Firestore lưu trữ | 1 GiB | giá Google Cloud |
| Firestore đọc / ghi / xóa | 50K / 20K / 20K mỗi ngày | đọc ~0,03 USD / 100K, ghi ~0,09 USD / 100K (theo bài tổng hợp bên thứ ba, nên kiểm tra lại trên trang giá) |
| Cloud Functions | **Chỉ có ở Blaze**: 2 triệu lượt gọi/tháng | 0,40 USD / triệu lượt |
| Authentication | 50K người dùng hoạt động/tháng | giá Google Cloud |
| App Check, FCM | miễn phí | |

**Ước tính cho phòng bạn bè** (giả định của tôi, không phải số đo): một phòng 10 người cần chừng 1.000 lượt đọc và 100 lượt ghi (câu hỏi lưu một tài liệu duy nhất, không lưu 50 tài liệu riêng). Như vậy hạn mức miễn phí đủ cho khoảng 50 phòng/ngày; vượt mức thì mỗi phòng tốn cỡ vài phần mười cent. Chi phí chủ yếu là **rủi ro bị lạm dụng**, không phải chi phí bình thường.

**Kiểm soát chi phí:** ngân sách (Budgets & alerts) **chỉ gửi cảnh báo, không tự chặn chi tiêu**. Do đó phải có: giới hạn 10 người/phòng và 5 phòng/ngày ở Functions (đếm trong giao dịch), App Check bắt buộc, cảnh báo ngân sách ở 50%, 90%, 100%, và một email giám sát riêng.

## 4. Mô hình dữ liệu và quyền (rút gọn)

- `users/{uid}`: tên hiển thị, hạng đang ôn, ngày và số lượt đã dùng (chỉ Functions ghi).
- `rooms/{roomId}`: chủ phòng, hạng, trạng thái, mốc giờ bắt đầu (giờ máy chủ), danh sách số câu, hạt giống (seed) chọn đề.
- `rooms/{roomId}/members/{uid}`: điểm, đạt hay không, thời gian, nộp muộn. Client chỉ đọc; **chỉ Functions ghi kết quả**.
- Hàm gọi được (callable): `createRoom`, `joinRoom`, `startRoom`, `submitRoomExam`. Mỗi hàm lấy `uid` từ token, không nhận user id từ client.
- Luật Firestore: client không được ghi vào `members`, `users` hay `rooms` trực tiếp. Realtime (nghe thay đổi) chỉ để hiển thị xếp hạng.

## 5. Điều thiết kế cũ nói chưa đúng: đáp án nằm trong app

`ONLINE_EXAM_DESIGN.md` §4 viết "không gửi đáp án đúng xuống máy". Nhưng bộ 600 câu **đi kèm trong app** (`assets/questions/bank.json`, trường `a` là đáp án), vì phải học và thi thử offline. Ai trích xuất APK đều có đáp án; đây cũng là bộ câu công khai mà mọi app cùng loại đều chứa.

Hệ quả cho phòng online:

- Máy chủ chấm bài vẫn cần, để **không tin điểm, thời gian và lượt do máy khai**.
- Máy chủ **không ngăn được** người tra đáp án. Vì vậy phòng bạn bè nên coi là thi vui, không có giải thưởng, không bảng xếp hạng công khai, không tuyên bố "chống gian lận".
- Phòng chỉ cần gửi **danh sách số câu và hạt giống**, không cần gửi nội dung câu hỏi. Đáp án đúng để chấm đặt trong mã Functions (dữ liệu công khai).

## 6. Quyền riêng tư và pháp lý

- Dù dùng Supabase hay Firebase, dữ liệu đều **ra nước ngoài** (xem `LEGAL_COMPLIANCE.md`). Với Firestore, chọn vùng gần nhất (ví dụ Singapore) và ghi vào chính sách quyền riêng tư; cần ý kiến luật sư về hồ sơ chuyển dữ liệu.
- Cần chức năng xóa tài khoản và dữ liệu trong app và trên web (yêu cầu của Google Play).
- **Khóa `sb_secret_…` đã lộ phải thu hồi hoặc xóa dự án Supabase**, kể cả khi chuyển sang Firebase; bỏ Supabase không làm khóa cũ hết nguy hiểm.

## 7. Việc của chủ dự án trước khi viết mã

1. Đổi `applicationId` khỏi `com.example.hocthilaixe_app` (Firebase gắn ứng dụng Android theo tên gói và SHA-1, đổi sau sẽ phải đăng ký lại).
2. Tạo keystore phát hành; lấy SHA-1 của keystore phát hành và của chữ ký Play App Signing.
3. Tạo dự án Firebase cùng tài khoản Google nhà phát triển; thêm ứng dụng Android với tên gói và SHA-1 ở trên.
4. Bật Authentication (email, Google), tạo Firestore ở vùng Singapore, bật App Check với Play Integrity.
5. Nâng gói Blaze và **đặt ngân sách cảnh báo trước khi triển khai Functions**.
6. Gửi `google-services.json` (không chứa khóa bí mật, nhưng giữ ngoài repo công khai và đưa vào CI bằng secret).

## 8. Lộ trình sau khi chấp thuận

| Chặng | Nội dung | Tiêu chí xong |
|---|---|---|
| 1 | Thay đăng nhập Supabase bằng Firebase Auth (email + Google), xóa tài khoản | Đăng nhập, đăng xuất, xóa tài khoản chạy trên máy thật; gỡ gói `supabase_flutter` |
| 2 | Functions + luật Firestore + bộ kiểm thử bằng Firebase Emulator | Client không ghi được điểm, lượt, trạng thái phòng |
| 3 | Phòng online: tạo, vào, bắt đầu, nộp, xếp hạng | Thử 3 máy thật, ngắt mạng giữa chừng vẫn nộp lại được |
| 4 | Sao lưu Drive `appDataFolder` | Cài lại trên máy khác khôi phục đúng |

## Nguồn

- Giá và hạn mức Firebase: https://firebase.google.com/pricing
- Gói Spark và Blaze: https://firebase.google.com/docs/projects/billing/firebase-pricing-plans
- Tổng hợp giá Firestore và cảnh báo ngân sách (bên thứ ba): https://dev.to/androve2k/spark-vs-blaze-the-firebase-pricing-guide-i-wish-id-read-sooner-onb
- Các vụ chặn supabase.co: https://supabase.com/blog/navigating-regional-network-blocks
