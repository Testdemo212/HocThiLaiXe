import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/data/offline_bank.dart';
import 'package:hocthilaixe_app/features/practice/data/study_store.dart';
import 'package:hocthilaixe_app/features/profile/screens/profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

OfflineBank tinyBank() => OfflineBank([
      for (var n = 1; n <= 6; n++)
        BankQuestion(
          number: n,
          chapter: 1,
          prompt: 'Câu thử $n',
          options: const ['Một', 'Hai', 'Ba'],
          answer: 1,
        ),
    ]);

Future<StudyStore> freshStore() async {
  SharedPreferences.setMockInitialValues({});
  return StudyStore.forTest(await SharedPreferences.getInstance());
}

Widget host(StudyStore store) => MaterialApp(
      home: Scaffold(
        body: ProfileScreen(bank: tinyBank(), store: store, now: DateTime(2026, 12, 2)),
      ),
    );

void main() {
  testWidgets('one tab holds solo exam, friends room, saved lessons and account', (tester) async {
    final store = await freshStore();
    store.record(1, correct: false);
    store.toggleBookmark(2);
    await tester.pumpWidget(host(store));
    await tester.pumpAndSettle();

    expect(find.text('Cá nhân'), findsOneWidget);
    expect(find.textContaining('Khách'), findsOneWidget);

    // Solo exam follows the structure of the day (C1 before 01/03/2027).
    expect(find.text('Thi đua một mình · Hạng C1'), findsOneWidget);
    expect(find.textContaining('35 câu · 22 phút · đạt từ 32'), findsOneWidget);
    expect(find.textContaining('Dưới 18 câu (50%)'), findsOneWidget);
    expect(find.text('Bắt đầu thi'), findsOneWidget);

    // Friends room is announced but not available, and needs login.
    expect(find.text('Phòng thi bạn bè (online)'), findsOneWidget);
    expect(find.text('Sắp ra mắt'), findsOneWidget);

    // Saved lessons with counts.
    expect(find.text('Bài đã lưu'), findsOneWidget);
    expect(find.text('Câu đã lưu'), findsOneWidget);
    expect(find.text('1 câu'), findsNWidgets(2)); // 1 bookmark, 1 wrong
    expect(find.text('Lịch sử điểm thi'), findsOneWidget);
  });

  testWidgets('login is offered only as a quiet option, never as a wall', (tester) async {
    final store = await freshStore();
    await tester.pumpWidget(host(store));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();

    expect(find.textContaining('Chỉ cần đăng nhập khi vào phòng thi online'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('ĐĂNG NHẬP'), findsNothing);
    // The FAQ moved to the Tiện ích tab; it is not duplicated here.
    expect(find.text('Câu hỏi thường gặp & Trách nhiệm'), findsNothing);
  });

  testWidgets('lays out on a 320x568 phone without overflow', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    final store = await freshStore();
    await tester.pumpWidget(host(store));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (var i = 0; i < 4; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('local data is wiped only after the confirmation popup', (tester) async {
    final store = await freshStore();
    store.record(1, correct: false);
    store.toggleBookmark(2);
    await tester.pumpWidget(host(store));
    await tester.pumpAndSettle();

    final button = find.text('Xóa dữ liệu ôn luyện trên máy');
    await tester.scrollUntilVisible(button, 300);
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('Xóa dữ liệu trên máy?'), findsOneWidget);

    // Cancel keeps everything.
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    expect(store.isBookmarked(2), isTrue);

    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xóa dữ liệu'));
    await tester.pumpAndSettle();
    expect(store.isBookmarked(2), isFalse);
    expect(store.lastSeenAt(1), isNull);
    expect(store.license, 'C1');
  });
}
