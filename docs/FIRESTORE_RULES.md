# Firestore Security Rules

Project `pyincc-thigplx`, database `(default)`, vùng `asia-southeast1`, gói Spark (miễn phí, không Cloud Functions).
Rules là lớp kiểm tra duy nhất phía máy chủ.

## Dữ liệu

| Đường dẫn | Nội dung | Ai đọc / ghi |
|---|---|---|
| `users/{uid}` | Bản sao tiến độ: `license`, `stats`, `updatedAt` (giờ máy chủ), `v` | Chỉ chủ tài khoản; xóa được (xóa tài khoản) |
| `userLessons/{uid}` | "Bài học của tôi": `lessons` (tối đa 50: tên, ghi chú, số câu), `updatedAt` | Chỉ chủ tài khoản; xóa khi xóa tài khoản |
| `admins/{uid}` | Đánh dấu tài khoản quản trị (tạo tay trên Firebase Console) | Chỉ chính người đó đọc; app không ghi được |
| `content/current` | Nội dung quản trị xuất bản: `notices` (Quy định mới, ≤ 50), `questions` (câu bổ sung/sửa, ≤ 300), `version` tăng dần | Ai cũng đọc; chỉ quản trị ghi; không xóa |
| `usage/{uid}` | `used`: số lượt mở phòng miễn phí đã dùng (thi đua một mình + tạo phòng online), tăng từng 1, tối đa 3 | Chỉ chủ tài khoản; không xóa được (không đặt lại lượt) |
| `premium/{uid}` | Gói Pro: `until`, `plan`, `grantedBy`, `grantedAt` | Chủ tài khoản và quản trị đọc; chỉ quản trị ghi |
| `roomQuota/{uid}` | Số phòng đã tạo hôm nay (tối đa 5) | Chủ tài khoản, chỉ cùng lúc tạo phòng |
| `rooms/{roomId}` | Phòng thi: trưởng phòng, hạng, trạng thái, thành viên (≤ 10), tên hiển thị `names` (mỗi người chỉ ghi tên mình, ≤ 30 ký tự), danh sách câu, phút, điểm đạt | Ai đăng nhập cũng mở được theo mã; không liệt kê |
| `rooms/{roomId}/results/{uid}` | Kết quả: số câu đúng, sai điểm liệt, số giây | Thành viên đọc; mỗi người ghi 1 lần, trước khi hết giờ + 2 phút |
| Mọi đường dẫn khác | — | Đóng |

## Luật thi trong Rules
Số câu / phút / điểm đạt theo ngày (giờ Việt Nam), khớp `practice_exam_config.dart` (test kiểm tra tự động):

| Hạng | Đến 28/02/2027 (TT 12/2025, PL IV mục A) | Từ 01/03/2027 (TT 108/2026, PL III) |
|---|---|---|
| B | 30 / 20 / 27 | 50 / 33 / 45 |
| C1 | 35 / 22 / 32 | 60 / 40 / 54 |
| C | 40 / 24 / 36 | 70 / 47 / 63 |
| D1, D2, D | 45 / 26 / 41 | 80 / 53 / 72 |

Phòng chỉ tạo được khi trưởng phòng đang ôn đúng hạng của phòng; người vào phòng phải cùng hạng; bắt đầu khi có ít nhất 2 người.

## Giới hạn đã biết
Điểm do app tính rồi gửi lên (không có máy chủ chấm, đáp án có sẵn trong app để ôn offline). Phòng bạn bè là thi vui:
không trao giải, không bảng xếp hạng công khai. Khóa phòng khi đúng dưới 50% được giữ trên máy học viên
(`StudyStore.roomLocked`, mở lại khi đạt một bài thi thử), vì gói Spark không có mã máy chủ để chấm.

## Đưa Rules lên Firebase
Firebase Console → Firestore Database → **Quy tắc** → dán toàn bộ nội dung `firestore.rules` → **Xuất bản**.
Phải xuất bản lại mỗi khi file này đổi (bản 12/2026 thêm `names` cho phòng và `userLessons`); chưa xuất bản thì
tạo/vào phòng bị từ chối và bài học không sao lưu được (tiến độ vẫn sao lưu bình thường).

## Chạy test
```
cd firestore && npm ci
npx firebase emulators:exec --only firestore --project demo-hocthilaixe --config ../firebase.json "npm test"
```
CI chạy tự động khi đổi `firestore.rules` hoặc cấu hình đề (`.github/workflows/firestore_rules.yml`).


## Cấp quyền quản trị (12/2026)

1. Người cần quyền đăng nhập app một lần, mở tab Cá nhân → "Dữ liệu trên máy" để xem **mã tài khoản** (uid).
2. Firebase Console → Firestore Database → Dữ liệu → **Bắt đầu tập hợp** `admins` → ID tài liệu = uid đó → thêm trường `role` = `admin` → Lưu.
3. Mở lại tab Cá nhân: nút **Quản trị nội dung** xuất hiện ở mục Tài khoản.
Gỡ quyền: xóa tài liệu `admins/{uid}`. Mọi câu hỏi và quy định đăng lên phải ghi văn bản căn cứ.

## Quy tắc thương mại (12/2026)

- Thi đua một mình và phòng thi bạn bè cần đăng nhập. Mỗi tài khoản 2 lượt mở phòng miễn phí, tính chung; vào phòng của bạn bè không tốn lượt. Tạo phòng online ghi `usage` trong cùng batch, rules kiểm tra.
- Câu đã lưu và bài học tự xóa sau 48 giờ (bản miễn phí); gói Pro giữ tới khi xóa. Bài học tạo trước 12/2026 không có hạn.
- Gói Pro hiện do quản trị kích hoạt (Cá nhân → Quản trị nội dung → Kích hoạt gói Pro). Khi lên Google Play phải chuyển sang Google Play Billing (chính sách thanh toán của Play) và bỏ nút "Liên hệ nâng cấp" trong bản phát hành trên Play.
