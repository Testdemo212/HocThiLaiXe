# HocThiLaiXe.app — Thiết kế thi online, tài khoản và lưu bài học lên Google Drive

Trạng thái: **bản thiết kế, chưa có mã nguồn**. Cập nhật: 2026-12-02.

Phạm vi: (1) tài khoản, (2) thi online / phòng bạn bè, (3) sao lưu và đồng bộ bài học, tiến độ lên Google Drive của người dùng.
Phần học và thi thử offline hiện có (Trang chủ, Ôn luyện, Thi đua một mình trong tab Cá nhân) **giữ nguyên, không cần đăng nhập**. Ứng dụng có 4 tab: Trang chủ, Ôn luyện, Cá nhân, Tiện ích (xem [`UTILITIES_TAB.md`](UTILITIES_TAB.md)); đăng nhập chỉ xuất hiện khi vào phòng online.

## 1. Quyết định chính

| Câu hỏi | Quyết định | Lý do |
|---|---|---|
| Supabase hay Firebase để tạo tài khoản? | **Supabase Auth** (email + Đăng nhập Google) | App đã dùng Supabase cho câu hỏi, hồ sơ, phòng, lịch sử (xem `SUPABASE_INTEGRATION_CONTRACT.md`). Một danh tính duy nhất gắn thẳng vào RLS. Thêm Firebase Auth là thêm backend thứ hai, bảng người dùng thứ hai và phải cầu nối `auth.uid()` sang Supabase, không có lợi ích tương ứng. Chỉ cân nhắc Firebase nếu sau này cần thông báo đẩy (FCM), và khi đó dùng riêng FCM, không dùng Firebase Auth. |
| Đăng nhập Google làm thế nào? | Native: gói `google_sign_in` lấy ID token, đưa vào `supabase.auth.signInWithIdToken(provider: google)` | Đúng cách Supabase hướng dẫn cho Flutter Android/iOS, không mở trình duyệt. |
| "Driver" lưu bài học là gì? | **Google Drive, thư mục ẩn của ứng dụng (`appDataFolder`)** | Phạm vi `drive.appdata` thuộc nhóm không nhạy cảm (non-sensitive), không phải qua kiểm duyệt OAuth nặng như phạm vi nhạy cảm. Người dùng không thấy hay sửa file trong giao diện Drive. Dữ liệu nằm ở tài khoản Google của họ, không tốn dung lượng và chi phí máy chủ của mình. |
| Dữ liệu nào lên Drive, dữ liệu nào ở Supabase? | **Riêng tư của người học → Drive. Thứ người khác thấy hoặc cần chống gian lận → Supabase.** | Không lưu hai bản của cùng một dữ liệu để tránh xung đột. |

## 2. Tài khoản

- **Khách là mặc định.** Học, thi thử, phòng bot đều dùng được không đăng nhập (đã quyết định ở các phiên trước, không tạo màn chắn đăng nhập).
- **Chỉ yêu cầu đăng nhập khi** tạo hoặc vào phòng online, hoặc bật sao lưu.
- Phương thức: email + mật khẩu (đã có ở `login_screen.dart`) và **Đăng nhập bằng Google** (mới). Supabase tự liên kết các danh tính cùng email.
- Hồ sơ hiển thị: **tên hiển thị** (không bắt buộc tên thật), hạng đang ôn. Không thu thập số điện thoại, CCCD hay ảnh.
- Cần có chức năng **xóa tài khoản** và xóa dữ liệu (yêu cầu của Google Play và luật bảo vệ dữ liệu cá nhân).

Việc phải làm ngoài mã nguồn (do chủ dự án):
1. Google Cloud: tạo OAuth client loại **Web** (Supabase dùng) và loại **Android** (kèm SHA-1 của **keystore phát hành** và keystore debug).
2. Supabase Dashboard → Authentication → Providers → bật Google, nhập client ID.
3. Màn hình đồng ý OAuth: tên ứng dụng, email hỗ trợ, đường dẫn **chính sách quyền riêng tư**.

## 3. Sao lưu và đồng bộ bài học lên Google Drive

**Lưu gì:** một file JSON `study_backup_v1.json` trong `appDataFolder`, chính là dữ liệu của `StudyStore`: thống kê từng câu (đúng, sai, lần làm gần nhất), câu đã đánh dấu, lịch sử thi, hạng đang chọn, phiên đang làm dở. **Không lưu bộ câu hỏi** (đã đi kèm app), không lưu mật khẩu hay token.

**Cấp quyền tăng dần:** xin phạm vi `drive.appdata` đúng lúc người dùng bấm "Sao lưu lên Google Drive", không xin lúc đăng nhập. Người dùng đăng nhập bằng email vẫn có thể kết nối Google chỉ để sao lưu. Có nút "Ngắt kết nối" và "Xóa bản sao lưu".

**Khi nào ghi:** thủ công bằng nút, và tự động sau khi nộp bài (gom lại, tối đa vài phút một lần, chỉ khi có mạng). Lỗi mạng không được làm hỏng việc học: hàng đợi thử lại sau.

**Khi nào khôi phục:** máy mới hoặc cài lại, người dùng chọn "Khôi phục từ Drive".

**Hợp nhất khi hai bên đều có dữ liệu** (không ghi đè mù quáng):
- Mỗi câu: lấy bản có **tổng số lần làm (đúng + sai) lớn hơn**; nếu bằng nhau lấy bản có `lastSeen` mới hơn. Đánh dấu = hợp của hai bên.
- Lịch sử thi: hợp theo thời điểm nộp, bỏ trùng, giữ tối đa 100 bản gần nhất.
- Phiên đang làm dở: lấy bản mới hơn.
- Trước khi ghi đè trên máy, hiển thị tóm tắt ("Drive: 312 câu đã làm, máy này: 280") để người dùng xác nhận.

**Ghi an toàn:** ghi file tạm rồi thay thế, giữ phiên bản `schema` trong file để nâng cấp về sau.

**Giới hạn cần nói thẳng với người dùng:** mất quyền truy cập tài khoản Google thì mất bản sao lưu; nhà phát triển không đọc được file này.

## 4. Thi online và phòng bạn bè (server là nguồn chân lý)

Nguyên tắc từ `SUPABASE_INTEGRATION_CONTRACT.md`, giữ nguyên: **không gửi đáp án đúng xuống máy, không tin điểm tự tính ở máy, hạn giờ tính theo máy chủ, RLS không được nới lỏng để "cho chạy"**. Realtime chỉ để thông báo, không phải lớp phân quyền.

Tên hàm bên dưới là **đề xuất**; phải đối chiếu với file SQL gốc của chủ dự án (file này chưa nằm trong repo) trước khi viết mã gọi.

| Bước | Hàm phía máy chủ (đề xuất) | Kiểm tra bắt buộc |
|---|---|---|
| Tạo phòng | `create_room()` | Hạng của phòng là **hạng đang ôn của chủ phòng** lấy từ hồ sơ trên máy chủ, không nhận hạng tùy ý từ client; đã đăng nhập (`auth.uid()`, không nhận user id từ client); **trừ lượt trong cùng giao dịch** (5 lượt/ngày); phòng không đang bị khóa; chọn câu theo cấu trúc đề của ngày; lưu bộ câu vào `study_room_questions`; sinh mã phòng không trùng. |
| Vào phòng | `join_room(code)` | **Hạng đang ôn của người vào phải trùng hạng của phòng** (học C không thi D); đã đăng nhập; còn lượt; không bị khóa; phòng chưa đầy (tối đa 10) và chưa bắt đầu. |
| Bắt đầu | `start_room(room_id)` | Chỉ chủ phòng; **phải có ít nhất 2 người (tính cả chủ phòng), cùng hạng**; ghi mốc giờ bắt đầu theo máy chủ. |
| Lấy câu hỏi | đọc `study_room_questions` qua view **không có `correct_option`** | Chỉ thành viên phòng đã bắt đầu. |
| Nộp bài | `submit_room_exam(room_id, answers)` | Máy chủ chấm: số câu và điểm đạt theo ngày, **câu điểm liệt**, quá giờ tính là nộp muộn; ghi `practice_history` và kết quả thành viên trong một giao dịch. |
| Xếp hạng | Realtime trên bảng thành viên | Điểm cao trước, bằng điểm thì thời gian ngắn hơn; người thắng là người cao nhất **đã đạt**. |

**Cấu trúc đề:** cùng quy tắc theo ngày như app (đến hết 28/02/2027: B 30 câu, 20 phút, đạt 27; từ 01/03/2027: B 50 câu, 33 phút, đạt 45; C1/C/D theo `LEGAL_COMPLIANCE.md`). Máy chủ phải đọc quy tắc này từ `app_configs` hoặc một hàm theo ngày, không để client quyết định.

**Mọi người trong phòng thi cùng một đề.** Bộ câu do máy chủ chọn một lần khi tạo phòng, các thành viên vào sau không chọn lại.

**Chống lặp câu giữa các đề:** máy chủ ưu tiên câu mà chủ phòng chưa làm hoặc làm lâu nhất, dựa trên lịch sử của chính người đó, rồi mới random. Hàm lấy `auth.uid()` bên trong, **không** nhận user id làm tham số (nếu không ai cũng giả danh được người khác khi dùng `security definer`).

### Khóa phòng khi dưới 50% (quy tắc đã chốt) — lưu ý chống gian lận

Quy tắc: làm phòng bạn bè dưới 50% thì phòng khóa; mở lại khi có **bài thi thử cùng hạng đạt**. Khóa chỉ áp dụng cho phòng online. Thi đua một mình (offline) chỉ báo trước kết quả sẽ bị khóa như thế nào, không khóa và không giới hạn lượt. Vì bài thi thử offline do **máy tự chấm**, máy chủ không thể tin được. Với phòng online có xếp hạng, đề xuất:

- Khóa và trạng thái khóa nằm ở máy chủ (`profiles`, cùng nơi giữ lượt).
- Việc mở khóa online chỉ tính **bài thi thử chấm bởi máy chủ** (`submit_practice_exam`, cần mạng). Bài thi thử offline vẫn phục vụ học nhưng **không** mở khóa phòng online.
- Nếu chấp nhận rủi ro gian lận ở mức thấp (chưa có giải thưởng hay bảng xếp hạng công khai), có thể cho cả bài offline mở khóa ở giai đoạn đầu và ghi rõ đây là tạm thời.

### Lượt 5/ngày

Chỉ áp dụng cho phòng online và phải đếm ở máy chủ, trừ nguyên tử trong `create_room` / `join_room`, tính theo ngày giờ Việt Nam. Không đếm trên máy vì xóa dữ liệu app là đặt lại.

## 5. Quyền riêng tư và tuân thủ

- Dữ liệu cá nhân thu thập: email, tên hiển thị, kết quả thi online. Mỗi mục có mục đích, thời hạn lưu và cách xóa, ghi trong chính sách quyền riêng tư.
- Căn cứ pháp lý đang áp dụng được ghi ở `LEGAL_COMPLIANCE.md` (Luật Bảo vệ dữ liệu cá nhân 2025, Nghị định 356/2025/NĐ-CP). **Chuyển dữ liệu ra nước ngoài** (máy chủ Supabase ngoài Việt Nam): cần ý kiến luật sư về hồ sơ và thông báo người dùng.
- Google: dùng dữ liệu Drive **chỉ** để sao lưu cho chính người dùng, không dùng mục đích khác (chính sách dữ liệu người dùng API Google). Phải điền đúng mục **An toàn dữ liệu** trên Google Play (email, nội dung ứng dụng, mã định danh) và có đường dẫn xóa dữ liệu.
- Giữ dòng "không phải ứng dụng chính thức, kết quả không thay thế sát hạch".

## 6. Lộ trình, mỗi chặng kiểm được độc lập

| Chặng | Nội dung | Tiêu chí xong |
|---|---|---|
| 0 | Việc của chủ dự án: thu hồi và đổi khóa `sb_secret_…` đã lộ, keystore phát hành, (đã đổi `applicationId` thành `app.thibanglx.gplx`), trang chính sách quyền riêng tư | Có SHA-1 phát hành, có URL chính sách |
| 1 | Đăng nhập Google bằng Supabase, hồ sơ, xóa tài khoản | Đăng nhập, đăng xuất, xóa tài khoản chạy trên máy thật |
| 2 | Sao lưu / khôi phục lên Drive `appDataFolder`, hợp nhất | Cài lại app trên máy khác khôi phục đúng; test hợp nhất chạy trong CI |
| 3 | Hàm máy chủ chấm bài và thi thử chấm bởi máy chủ, RLS | Bộ kiểm thử RLS: người dùng A không đọc được dữ liệu của B, client không đọc được đáp án |
| 4 | Phòng online: tạo, vào, bắt đầu, nộp, xếp hạng realtime, khóa và lượt ở máy chủ | Thử với ít nhất 3 máy thật, ngắt mạng giữa chừng vẫn nộp lại được |
| 5 | Thử nghiệm kín trên Google Play | Đủ số người thử và số ngày theo yêu cầu của Play Console |

## 7. Việc cần chủ dự án quyết định

1. **Drive có bắt buộc đăng nhập Google không?** Đề xuất: không; đăng nhập email vẫn kết nối Google riêng cho Drive.
2. **Mở khóa phòng online bằng bài thi thử offline hay chỉ bài chấm bởi máy chủ?** (mục 4). Đề xuất: chỉ bài chấm bởi máy chủ.
3. **Có cho khách vào phòng online không?** Đề xuất: không, phải có tài khoản để đếm lượt và khóa.
4. **Thời hạn giữ kết quả thi online** trên máy chủ (đề xuất: giữ lịch sử của người dùng đến khi họ xóa tài khoản).

## 8. Rủi ro

- Google và Supabase đổi chính sách hoặc phạm vi: dùng phạm vi tối thiểu `drive.appdata`, tránh `drive` đầy đủ.
- Hai thiết bị cùng sao lưu: giải quyết bằng quy tắc hợp nhất ở mục 3, không "ai ghi sau thắng".
- Gian lận điểm và lượt nếu để máy tự quyết: mọi quyết định tính điểm, lượt, khóa nằm ở máy chủ.
- SQL gốc chưa có trong repo: không viết mã gọi hàm khi chưa đối chiếu chữ ký thật.

## Nguồn tham khảo

- Supabase — Sign in with Google (Flutter native, `signInWithIdToken`): https://supabase.com/docs/guides/auth/social-login/auth-google
- Supabase Dart — `signInWithIdToken`: https://supabase.com/docs/reference/dart/auth-signinwithidtoken
- Google Drive API — lưu dữ liệu riêng của ứng dụng (`appDataFolder`, phạm vi `drive.appdata`): https://developers.google.com/workspace/drive/api/guides/appdata
- Google Drive API — chọn phạm vi (non-sensitive / sensitive / restricted): https://developers.google.com/workspace/drive/api/guides/api-specific-auth
