# Quy tắc đề thi trong ứng dụng

Tài liệu này ghi lại số câu, thời gian, điểm đạt và cách ghép đề. Mọi con số đều lấy từ văn bản chính thức. **Không sửa các con số này**: các test trong `test/features/practice/exam_rules_test.dart` sẽ báo lỗi nếu bị đổi.

## 0. Căn cứ pháp lý (nguồn chính thức, không dùng repo GitHub)

Repo GitHub chỉ được tham khảo về cấu trúc mã nguồn. Số liệu thi lấy từ văn bản:

- **Công văn 2262/CSGT-P5 ngày 07/5/2025 (Cục CSGT)**: bộ 600 câu, 60 câu điểm liệt (Phụ lục III), cơ cấu nhóm câu của đề 30/35/40/45. Ghi chú của Công văn: *mỗi đề sát hạch có một câu hỏi về xử lý tình huống mất an toàn giao thông nghiêm trọng; chọn sai câu này là điểm liệt, bài thi lý thuyết không đạt*. Phụ lục I (250 câu, 20 điểm liệt) dành cho hạng A1/A và Phụ lục II (300 câu, 30 điểm liệt) cho hạng B1. Hai bộ này nằm ngoài phạm vi ứng dụng. **Phạm vi ứng dụng: hạng B, C1, C, D1, D2, D.** Hạng B: đề 30 câu = 8 | 1 điểm liệt | 1 | 1 | 1 | 9 | 9.
- **Thông tư 12/2025/TT-BCA, Phụ lục IV mục A** (Thông tư 108/2026 giữ hiệu lực đến hết 28/02/2027 cho khoản 1–3 Điều 4, Phụ lục II, III, mục A, C Phụ lục IV, V, VI): C1 35 câu/22 phút/đạt 32; C 40/24/36; D1, D2, D 45/26/41; mỗi đề 01 câu điểm liệt. Đã đối chiếu ngày 04/12/2026 với bản PDF trên cổng cơ quan nhà nước: https://storage-vnportal.vnpt.vn/gov-bpc/3167/Images/document/Thong%20tu%2012.2025.TT.BCA.pdf
- **Thông tư 108/2026/TT-BCA, Phụ lục III Mục A** (áp dụng từ 01/03/2027): C1 60 câu/40 phút/đạt 54; C 70/47/63; D1, D2, D 80/53/72. Văn bản này không nêu lại số câu từng nhóm hay danh sách điểm liệt; bộ câu hỏi do Cục CSGT ban hành (Điều 36). **CHƯA TÌM THẤY CĂN CỨ** cho cơ cấu nhóm câu, bộ câu hỏi và danh sách câu điểm liệt của cấu trúc này. Ứng dụng tạm giữ quy tắc "đúng 1 câu điểm liệt mỗi đề" của bộ 600 câu hiện hành (ghi rõ là tạm thời trong FAQ) và phải cập nhật khi Cục CSGT ban hành hướng dẫn. Không dùng tin báo làm căn cứ.

Danh sách 60 câu điểm liệt trong `assets/questions/critical.json` đã đối chiếu từng số với Phụ lục III Công văn 2262 (giống hệt, cùng thứ tự).

## 2. Cơ cấu nhóm câu (chỉ áp dụng đến hết 28/02/2027)

Công văn 2262/CSGT-P5, Mục II. Mỗi đề lấy ngẫu nhiên từ bộ 600 câu, theo từng nhóm:

| Nhóm (chương trong bộ 600 câu) | C1 | C | D1, D2, D |
|---|---|---|---|
| Quy định chung và quy tắc giao thông (chương 1) | 10 | 10 | 10 |
| Tình huống mất an toàn giao thông nghiêm trọng (câu điểm liệt) | 1 | 1 | 1 |
| Văn hóa giao thông, đạo đức, PCCC, cứu hộ (chương 2) | 1 | 1 | 1 |
| Kỹ thuật lái xe (chương 3) | 2 | 2 | 2 |
| Cấu tạo và sửa chữa (chương 4) | 1 | 1 | 1 |
| Báo hiệu đường bộ (chương 5) | 10 | 14 | 16 |
| Giải thế sa hình, xử lý tình huống (chương 6) | 10 | 11 | 14 |
| **Tổng** | **35** | **40** | **45** |

Cách ghép trong code (`ExamBlueprint`, `ExamBuilder`):

- Mỗi đề có đúng **1 câu điểm liệt**, rút từ danh sách 60 câu chính thức. Các nhóm còn lại chỉ rút câu không phải điểm liệt, nên không bao giờ có hai câu điểm liệt trong một đề.
- Sai hoặc bỏ trống câu điểm liệt là không đạt, dù đủ điểm.
- Nếu máy không có danh sách điểm liệt, một suất điểm liệt được chuyển sang chương 1 (47 trong 60 câu điểm liệt nằm ở chương 1).

### Từ 01/03/2027

Thông tư 108/2026 không nêu số câu từng nhóm cho đề 50/60/70/80, nên **không có bảng nhóm để áp dụng và ứng dụng không tự suy ra**. Đề mới gồm đúng **1 câu điểm liệt** (quy tắc của bộ 600 câu) cộng các câu còn lại rút ngẫu nhiên từ 540 câu không phải điểm liệt, đúng tinh thần "chọn ngẫu nhiên trong bộ 600 câu". Khi Cục CSGT công bố cơ cấu nhóm cho đề mới, thêm bảng vào `ExamBlueprint` (hàm `forConfig` hiện trả về null cho giai đoạn này) rồi thêm test.

## 3. Đề ngẫu nhiên, không lặp

- Câu chưa làm được ưu tiên trước, sau đó đến câu làm cách đây lâu nhất, trong từng nhóm. Nhờ vậy đề liên tiếp không lặp câu cho đến khi hết câu của nhóm đó.
- Mỗi đề có `signature` (số câu đã sắp xếp). Chữ ký lưu cùng kết quả bài thi; đề mới không bao giờ trùng chữ ký của đề đã làm (`ExamBuilder.random(avoid: store.examSignatures)`).
- 20 bộ đề cố định (`fixedSet`): lặp lại được, khác nhau từng cặp, đi theo một hoán vị cố định của từng nhóm nên các bộ không dùng chung câu cho đến khi hết nhóm. Với nhóm nhỏ (ví dụ chương 2 chỉ 1 câu mỗi đề) 20 bộ chưa phủ hết nhóm; không thể phủ đủ 600 câu bằng 20 bộ mà vẫn đúng cơ cấu.

## 4. Phòng thi: một đề cho cả phòng

`RoomSession` (`lib/features/study_rooms/logic/room_logic.dart`):

- **Trưởng phòng tạo phòng theo hạng mình đang học** (không chọn hạng khác). Số câu, thời gian, điểm đạt và cơ cấu nhóm câu theo hạng đó.
- **Học hạng nào thi hạng đó:** chỉ thành viên đang ôn đúng hạng của phòng mới vào được (`RoomSession.canJoin`). Học C không vào phòng D; D1, D2, D cùng cơ cấu đề nhưng vẫn là ba hạng khác nhau. Người khác hạng được báo đổi hạng đang ôn để vào.
- **Quy mô phòng:** cần ít nhất 2 người (tính cả trưởng phòng) mới bắt đầu được, tối đa 10 (`RoomSession.canStart`). Trưởng phòng là người mở phòng và đại diện hạng đang ôn; bạn bè học cùng hạng vào bằng mã phòng.
- Đề được sinh từ `roomId`, hạng và số vòng, nên mọi máy trong phòng dựng ra **cùng một đề**.
- Các vòng của một phòng (tối đa 5 vòng mỗi ngày) không lặp đề và ưu tiên câu chưa dùng ở vòng trước.
- Phòng online (đã mở, 12/2026): trưởng phòng dựng đề bằng logic này rồi lưu danh sách câu vào `rooms/{mã}`; mọi người thi đúng danh sách đó. Firestore Rules kiểm tra số câu / phút / điểm đạt theo bảng pháp lý của ngày (`docs/FIRESTORE_RULES.md`). Điểm do app chấm rồi gửi lên (gói Spark không có máy chủ chấm).
- Đề sinh từ seed dựa vào bộ sinh số ngẫu nhiên của Dart. Nếu máy chủ tự dựng đề bằng ngôn ngữ khác, hãy để máy chủ gửi danh sách số câu thay vì cố tái tạo seed.

## 5. Đã rà soát

Số câu, thời gian, điểm đạt hiển thị trên hộp thoại bắt đầu thi, trang Ôn luyện và kết quả đều đọc trực tiếp từ `PracticeExamConfig`, không có số cứng trong màn hình. Test quét mọi hạng (B, C1, C, D1, D2, D) với 60 đề ngẫu nhiên mỗi hạng và toàn bộ 20 bộ cố định mỗi hạng.
