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
  testWidgets('one tab holds sign-in, friends room, solo exam and the learner\'s lessons', (tester) async {
    final store = await freshStore();
    store.record(1, correct: false);
    await tester.pumpWidget(host(store));
    await tester.pumpAndSettle();

    expect(find.text('Cá nhân'), findsOneWidget);
    expect(find.textContaining('Khách'), findsOneWidget);
    // Sign-in sits at the top and says what it is for; learning never needs it.
    expect(find.byKey(const ValueKey('header-login')), findsOneWidget);
    expect(find.textContaining('Học và thi thử không cần tài khoản'), findsOneWidget);

    // The friends room is open (no more "Sắp ra mắt").
    expect(find.textContaining('Phòng thi bạn bè (online)'), findsOneWidget);
    expect(find.text('Sắp ra mắt'), findsNothing);
    expect(find.byKey(const ValueKey('room-create')), findsOneWidget);
    expect(find.byKey(const ValueKey('room-join')), findsOneWidget);

    // Solo exam follows the structure of the day (C1 before 01/03/2027).
    expect(find.text('Thi đua một mình · Hạng C1'), findsOneWidget);
    expect(find.textContaining('35 câu · 22 phút · đạt từ 32'), findsOneWidget);

    // Lessons replace the copies of "Câu đã lưu / hay sai" that live in Ôn luyện.
    await tester.scrollUntilVisible(find.text('Lịch sử điểm thi'), 300);
    expect(find.text('Bài học của tôi'), findsOneWidget);
    expect(find.text('Tạo bài học đầu tiên'), findsOneWidget);
    expect(find.text('Câu bạn hay sai'), findsNothing);
  });

  testWidgets('the room leader picks the licence and the exam set', (tester) async {
    (String, int?)? picked;
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => picked = await showDialog<(String, int?)>(
            context: context,
            builder: (_) => CreateRoomDialog(studying: 'C1', now: DateTime(2026, 12, 8)),
          ),
          child: const Text('mở'),
        ),
      ),
    ));
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
    // Starts on the licence studied, random exam, legal numbers of that day.
    expect(find.textContaining('35 câu · 22 phút · đạt từ 32 câu'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('room-license-D2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('45 câu · 26 phút · đạt từ 41 câu'), findsOneWidget);
    expect(find.textContaining('sẽ chuyển từ C1 sang D2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('room-set')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bộ đề số 3').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('room-create-confirm')));
    await tester.pumpAndSettle();
    expect(picked, ('D2', 3));
  });

  testWidgets('terms of use and privacy open from the personal tab', (tester) async {
    final store = await freshStore();
    await tester.pumpWidget(host(store));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const ValueKey('open-terms')), 300);
    await tester.ensureVisible(find.byKey(const ValueKey('open-terms')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('open-terms')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('5. Miễn phí và gói Pro'), 200,
        scrollable: find
            .descendant(
                of: find.byType(TabBarView),
                matching: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down))
            .first);
    expect(find.text('3. Sử dụng đúng mục đích'), findsOneWidget);
    expect(find.text('5. Miễn phí và gói Pro'), findsOneWidget);
    await tester.tap(find.text('Quyền riêng tư'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.textContaining('91/2025/QH15'), 200,
        scrollable: find
            .descendant(
                of: find.byType(TabBarView),
                matching: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down))
            .first);
    expect(find.textContaining('91/2025/QH15'), findsOneWidget);
  });

  testWidgets('a guest is sent to sign in before "Thi đua một mình"', (tester) async {
    final store = await freshStore();
    await tester.pumpWidget(host(store));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Bắt đầu thi'), 200);
    await tester.ensureVisible(find.text('Bắt đầu thi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu thi'));
    await tester.pumpAndSettle();
    expect(find.text('Đăng nhập Học Thi GPLX'), findsOneWidget);
    expect(store.history, isEmpty);
    expect(find.textContaining('Đăng nhập để có 3 lượt'), findsNothing); // covered by the login page
  });

  testWidgets('a locked learner cannot open friend rooms', (tester) async {
    final store = await freshStore();
    store.lockRooms();
    await tester.pumpWidget(host(store));
    await tester.pumpAndSettle();
    final create = tester.widget<ButtonStyleButton>(find.byKey(const ValueKey('room-create')));
    expect(create.onPressed, isNull);
    expect(find.textContaining('tạm khóa với bạn cho tới khi bạn ĐẠT'), findsOneWidget);
  });

  testWidgets('creates a named lesson with a note from the saved questions', (tester) async {
    final store = await freshStore();
    store.toggleBookmark(2);
    store.toggleBookmark(5);
    await tester.pumpWidget(host(store));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.byKey(const ValueKey('lesson-create')), 300);
    await tester.ensureVisible(find.byKey(const ValueKey('lesson-create')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('lesson-create')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('lesson-title')), 'Biển cấm hay nhầm');
    await tester.enterText(find.byKey(const ValueKey('lesson-note')), 'Nhớ: biển tròn viền đỏ là cấm');
    await tester.tap(find.text('Câu đã lưu (2)'));
    await tester.tap(find.text('Tạo'));
    await tester.pumpAndSettle();

    // Opens the new lesson.
    expect(find.text('Biển cấm hay nhầm'), findsWidgets);
    expect(find.text('Nhớ: biển tròn viền đỏ là cấm'), findsOneWidget);
    final lesson = store.lessons.single;
    expect(lesson.numbers, [2, 5]);
    expect(find.text('Câu thử 5'), findsOneWidget);

    // Rename.
    await tester.tap(find.byTooltip('Đổi tên bài học'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Biển cấm');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(store.lessons.single.title, 'Biển cấm');
  });

  testWidgets('login is offered only as a quiet option, never as a wall', (tester) async {
    final store = await freshStore();
    await tester.pumpWidget(host(store));
    await tester.pumpAndSettle();
    expect(find.text('Đăng nhập'), findsOneWidget);
    expect(find.text('ĐĂNG NHẬP'), findsNothing);
    // Account actions appear only when signed in.
    expect(find.text('Đăng xuất'), findsNothing);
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
    store.createLesson('Bài A', numbers: [1]);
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
    expect(store.lessons, isEmpty);
    expect(store.license, 'C1');
  });
}
