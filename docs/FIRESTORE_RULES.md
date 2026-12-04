# Firestore Security Rules

Project `pyincc-thigplx`, database `(default)`, vùng `asia-southeast1`, gói Spark (miễn phí, không Cloud Functions).
Rules là lớp kiểm tra duy nhất phía máy chủ.

## Dữ liệu

| Đường dẫn | Nội dung | Ai đọc / ghi |
|---|---|---|
| `users/{uid}` | Bản sao tiến độ: `license`, `stats`, `updatedAt` (giờ máy chủ), `v` | Chỉ chủ tài khoản; xóa được (xóa tài khoản) |
| `roomQuota/{uid}` | Số phòng đã tạo hôm nay (tối đa 5) | Chủ tài khoản, chỉ cùng lúc tạo phòng |
| `rooms/{roomId}` | Phòng thi: trưởng phòng, hạng, trạng thái, thành viên (≤ 10), danh sách câu, phút, điểm đạt | Ai đăng nhập cũng mở được theo mã; không liệt kê |
| `rooms/{roomId}/results/{uid}` | Kết quả: số câu đúng, sai điểm liệt, số giây | Thành viên đọc; mỗi người ghi 1 lần, trước khi hết giờ + 2 phút |
| Mọi đường dẫn khác | — | Đóng |

## Luật thi trong Rules
Số câu / phút / điểm đạt theo ngày (giờ Việt Nam), khớp `practice_exam_config.dart` (test kiểm tra tự động):

| Hạng | Đến 28/02/2027 (TT 12/2025, PL IV mục A) | Từ 01/03/2027 (TT 108/2026, PL III) |
|---|---|---|
| C1 | 35 / 22 / 32 | 60 / 40 / 54 |
| C | 40 / 24 / 36 | 70 / 47 / 63 |
| D1, D2, D | 45 / 26 / 41 | 80 / 53 / 72 |

Phòng chỉ tạo được khi trưởng phòng đang ôn đúng hạng của phòng; người vào phòng phải cùng hạng; bắt đầu khi có ít nhất 2 người.

## Giới hạn đã biết
Điểm do app tính rồi gửi lên (không có máy chủ chấm, đáp án có sẵn trong app để ôn offline). Phòng bạn bè là thi vui:
không trao giải, không bảng xếp hạng công khai.

## Đưa Rules lên Firebase
Firebase Console → Firestore Database → **Quy tắc** → dán toàn bộ nội dung `firestore.rules` → **Xuất bản**.

## Chạy test
```
cd firestore && npm ci
npx firebase emulators:exec --only firestore --project demo-hocthilaixe --config ../firebase.json "npm test"
```
CI chạy tự động khi đổi `firestore.rules` hoặc cấu hình đề (`.github/workflows/firestore_rules.yml`).
