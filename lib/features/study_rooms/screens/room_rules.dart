import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../commerce/pro_service.dart';
import '../data/room_service.dart';
import '../logic/room_logic.dart';

/// How every exam in the app is graded: the same as the real theory test, so
/// nobody learns that a wrong critical question can still pass.
const examGradingRules = <(IconData, String)>[
  (
    Icons.quiz_rounded,
    'Số câu, thời gian và điểm đạt theo cấu trúc đề sát hạch của từng hạng '
        '(Thông tư 12/2025/TT-BCA, Phụ lục IV mục A; từ 01/03/2027 theo Thông tư 108/2026/TT-BCA, Phụ lục III).',
  ),
  (
    Icons.warning_amber_rounded,
    'Sai câu điểm liệt là KHÔNG ĐẠT, dù đúng bao nhiêu câu, giống hệt thi thật.',
  ),
  (Icons.timer_rounded, 'Làm xong có thể nộp bài sớm; hết giờ bài tự nộp và chấm.'),
];

/// Rules that exist only in the app's friend rooms. They are not exam rules
/// and say nothing about the real test.
const roomRules = <(IconData, String)>[
  (
    Icons.groups_rounded,
    'Từ ${RoomSession.minMembers} đến ${RoomSession.maxMembers} người cùng hạng bằng. Chủ phòng chọn hạng và bộ đề; '
        'chỉ người đang ôn đúng hạng đó mới vào được. Cả phòng làm cùng một đề, mỗi người nộp một lần.',
  ),
  (
    Icons.emoji_events_rounded,
    'Xếp hạng trong phòng: người đạt đứng trước người không đạt; sau đó nhiều câu đúng hơn xếp trên, '
        'bằng nhau thì ai nhanh hơn xếp trên.',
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
];

/// Said plainly under the room rules.
const roomRulesNotice = 'Luật phòng thi chỉ áp dụng trong ứng dụng, KHÔNG áp dụng cho kỳ sát hạch thật. '
    'Kết quả trong phòng chỉ để cùng luyện tập, không được ghi nhận ở đâu và không thay thế kết quả sát hạch.';

/// Shows [examGradingRules], [roomRules] and [roomRulesNotice]. Returns true when the player taps "Đã hiểu".
Future<bool> showRoomRules(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Luật phòng thi'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _Heading('Chấm điểm: giống thi thật'),
            for (final (icon, text) in examGradingRules) _Rule(icon, text),
            const SizedBox(height: 6),
            const _Heading('Luật riêng của phòng thi trong app'),
            for (final (icon, text) in roomRules) _Rule(icon, text),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: GlassColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(roomRulesNotice, style: TextStyle(fontSize: 13, height: 1.4)),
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

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w800)),
      );
}

class _Rule extends StatelessWidget {
  const _Rule(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: GlassColors.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(height: 1.4))),
          ],
        ),
      );
}
