# Quy tắc đề thi trong ứng dụng

Tài liệu này ghi lại số câu, thời gian, điểm đạt và cách ghép đề. Mọi con số đều lấy từ văn bản chính thức. **Không sửa các con số này**: các test trong `test/features/practice/exam_rules_test.dart` sẽ báo lỗi nếu bị đổi.

## 1. Số câu, thời gian, điểm đạt

| Hạng | Đến hết 28/02/2027 (Công văn 2262/CSGT-P5) | Từ 01/03/2027 (Thông tư 108/2026/TT-BCA, Phụ lục III) |
|---|---|---|
| B | 30 câu · 20 phút · đạt 27 | 50 câu · 33 phút · đạt 45 |
| C1 | 35 câu · 22 phút · đạt 32 | 60 câu · 40 phút · đạt 54 |
| C | 40 câu · 24 phút · đạt 36 | 70 câu · 47 phút · đạt 63 |
| D1, D2, D | 45 câu · 26 phút · đạt 41 | 80 câu · 53 phút · đạt 72 |

Ứng dụng tự chuyển cơ cấu theo ngày (`PracticeExamConfig.forLicenseOn`). Điểm đạt cột trái 27/32/36/41 chưa được đối chiếu lại với văn bản gốc trong đợt này; số câu và thời gian cột trái khớp Công văn 2262.

## 2. Cơ cấu nhóm câu (chỉ áp dụng đến hết 28/02/2027)

Công văn 2262/CSGT-P5, Mục II. Mỗi đề lấy ngẫu nhiên từ bộ 600 câu, theo từng nhóm:

| Nhóm (chương trong bộ 600 câu) | B | C1 | C | D1, D2, D |
|---|---|---|---|---|
| Quy định chung và quy tắc giao thông (chương 1) | 8 | 10 | 10 | 10 |
| Tình huống mất an toàn giao thông nghiêm trọng (câu điểm liệt) | 1 | 1 | 1 | 1 |
| Văn hóa giao thông, đạo đức, PCCC, cứu hộ (chương 2) | 1 | 1 | 1 | 1 |
| Kỹ thuật lái xe (chương 3) | 1 | 2 | 2 | 2 |
| Cấu tạo và sửa chữa (chương 4) | 1 | 1 | 1 | 1 |
| Báo hiệu đường bộ (chương 5) | 9 | 10 | 14 | 16 |
| Giải thế sa hình, xử lý tình huống (chương 6) | 9 | 10 | 11 | 14 |
| **Tổng** | **30** | **35** | **40** | **45** |

Cách ghép trong code (`ExamBlueprint`, `ExamBuilder`):

- Mỗi đề có đúng **1 câu điểm liệt**, rút từ danh sách 60 câu chính thức. Các nhóm còn lại chỉ rút câu không phải điểm liệt, nên không bao giờ có hai câu điểm liệt trong một đề.
- Sai hoặc bỏ trống câu điểm liệt là không đạt, dù đủ điểm.
- Nếu máy không có danh sách điểm liệt, một suất điểm liệt được chuyển sang chương 1 (47 trong 60 câu điểm liệt nằm ở chương 1).

### Từ 01/03/2027: chưa có cơ cấu nhóm được xác minh

Thông tư 108/2026 tăng lên 50/60/70/80 câu, nhưng các nguồn đã tra không nêu số câu từng nhóm hay quy tắc câu điểm liệt cho đề mới. **Không tự suy ra.** Hiện đề mới rút ngẫu nhiên tự do trong 600 câu và luôn có ít nhất 1 câu điểm liệt. Khi có văn bản hướng dẫn, chỉ cần thêm bảng vào `ExamBlueprint` (hàm `forConfig` hiện trả về null cho giai đoạn này) rồi thêm test.

## 3. Đề ngẫu nhiên, không lặp

- Câu chưa làm được ưu tiên trước, sau đó đến câu làm cách đây lâu nhất, trong từng nhóm. Nhờ vậy đề liên tiếp không lặp câu cho đến khi hết câu của nhóm đó.
- Mỗi đề có `signature` (số câu đã sắp xếp). Chữ ký lưu cùng kết quả bài thi; đề mới không bao giờ trùng chữ ký của đề đã làm (`ExamBuilder.random(avoid: store.examSignatures)`).
- 20 bộ đề cố định (`fixedSet`): lặp lại được, khác nhau từng cặp, đi theo một hoán vị cố định của từng nhóm nên các bộ không dùng chung câu cho đến khi hết nhóm. Với nhóm nhỏ (ví dụ chương 2 hạng B chỉ 1 câu mỗi đề) 20 bộ chưa phủ hết nhóm; không thể phủ đủ 600 câu bằng 20 bộ mà vẫn đúng cơ cấu.

## 4. Phòng thi: một đề cho cả phòng

`RoomSession` (`lib/features/study_rooms/logic/room_logic.dart`):

- **Trưởng phòng chọn hạng đang học.** Số câu, thời gian, điểm đạt và bộ câu hỏi theo hạng của trưởng phòng, không theo cài đặt hạng của từng thành viên.
- Đề được sinh từ `roomId`, hạng và số vòng, nên mọi máy trong phòng dựng ra **cùng một đề**.
- Các vòng của một phòng (tối đa 5 vòng mỗi ngày) không lặp đề và ưu tiên câu chưa dùng ở vòng trước.
- Với phòng online, máy chủ vẫn là nơi quyết định và chấm điểm (xem `ONLINE_EXAM_DESIGN.md`). Logic này là quy tắc chung, đã có test, để máy chủ và ứng dụng dùng cùng một cách ghép. Màn hình phòng bạn bè vẫn là "sắp ra mắt"; chưa có mã backend trong đợt này.
- Đề sinh từ seed dựa vào bộ sinh số ngẫu nhiên của Dart. Nếu máy chủ tự dựng đề bằng ngôn ngữ khác, hãy để máy chủ gửi danh sách số câu thay vì cố tái tạo seed.

## 5. Đã rà soát

Số câu, thời gian, điểm đạt hiển thị trên hộp thoại bắt đầu thi, trang Ôn luyện và kết quả đều đọc trực tiếp từ `PracticeExamConfig`, không có số cứng trong màn hình. Test quét mọi hạng (B, C1, C, D1, D2, D) với 60 đề ngẫu nhiên mỗi hạng và toàn bộ 20 bộ cố định mỗi hạng.
