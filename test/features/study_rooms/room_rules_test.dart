import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/study_rooms/screens/room_rules.dart';

void main() {
  test('grading says a wrong critical question fails, like the real test', () {
    expect(examGradingRules.any((r) => r.$2.contains('Sai câu điểm liệt là KHÔNG ĐẠT')), isTrue);
    expect(examGradingRules.any((r) => r.$2.contains('Thông tư 12/2025/TT-BCA')), isTrue);
  });

  test('room rules are marked as app-only, not for the real test', () {
    expect(roomRulesNotice, contains('KHÔNG áp dụng cho kỳ sát hạch thật'));
    for (final (_, text) in roomRules) {
      expect(text.contains('điểm liệt'), isFalse, reason: 'grading belongs to examGradingRules');
    }
  });

  testWidgets('dialog shows both groups and closes with Đã hiểu', (tester) async {
    late Future<bool> result;
    await tester.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
        return TextButton(onPressed: () => result = showRoomRules(context), child: const Text('open'));
      }),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Chấm điểm: giống thi thật'), findsOneWidget);
    expect(find.text('Luật riêng của phòng thi trong app'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('room-rules-ok')));
    await tester.pumpAndSettle();
    expect(await result, isTrue);
  });
}
