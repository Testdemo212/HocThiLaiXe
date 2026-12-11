import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../commerce/pro_service.dart';
import '../data/room_service.dart';
import '../logic/room_logic.dart';

/// The rules of friend rooms, in the order a player meets them. Shown before
/// the first room and from the "Luật phòng thi" buttons.
const roomRules = <(IconData, String)>[
  (
    Icons.groups_rounded,
    'Từ ${RoomSession.minMembers} đến ${RoomSession.maxMembers} người cùng hạng bằng. Chủ phòng chọn hạng và bộ đề; '
        'chỉ người đang ôn đúng hạng đó mới vào được.',
  ),
  (Icons.quiz_rounded, 'Cả phòng làm cùng một đề. Số câu, thời gian và điểm đạt theo cấu trúc đề sát hạch của hạng.'),
  (
    Icons.timer_rounded,
    'Làm xong có thể nộp bài sớm. Hết giờ, bài tự nộp. Mỗi người nộp một lần, nộp rồi không làm lại.',
  ),
  (Icons.warning_amber_rounded, 'Sai câu điểm liệt là không đạt, dù đúng bao nhiêu câu.'),
  (
    Icons.emoji_events_rounded,
    'Xếp hạng: người đạt đứng trước người không đạt; sau đó nhiều câu đúng hơn xếp trên, bằng nhau thì ai nhanh hơn xếp trên.',
  ),
  (
    Icons.confirmation_number_rounded,
    'Tạo phòng dùng 1 lượt mở phòng: mỗi tài khoản miễn phí ${ProService.freeOpens} lượt (tính chung với thi đua một mình). '
        'Vào phòng của bạn bè không tốn lượt. Mỗi tài khoản tạo tối đa $maxRoomsPerDay phòng mỗi ngày.',
  ),
  (
    Icons.lock_rounded,
    'Đúng dưới 50% số câu: phòng tạm khóa với bạn cho tới khi bạn đạt một bài thi thử theo đề hạng.',
  ),
  (
    Icons.info_outline_rounded,
    'Kết quả chỉ để cùng luyện tập, không được ghi nhận ở đâu và không thay thế kết quả sát hạch.',
  ),
];

/// Shows [roomRules]. Returns true when the player taps "Đã hiểu".
Future<bool> showRoomRules(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Luật phòng thi'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (icon, text) in roomRules)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 20, color: GlassColors.primary),
                    const SizedBox(width: 10),
                    Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          key: const ValueKey('room-rules-ok'),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Đã hiểu'),
        ),
      ],
    ),
  );
  return ok ?? false;
}
