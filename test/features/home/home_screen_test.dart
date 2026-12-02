import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/data/offline_bank.dart';
import 'package:hocthilaixe_app/features/home/screens/home_screen.dart';
import 'package:hocthilaixe_app/features/practice/data/study_store.dart';
import 'package:hocthilaixe_app/features/study_rooms/data/room_access.dart';
import 'package:hocthilaixe_app/features/study_rooms/data/room_quota.dart';
import 'package:hocthilaixe_app/features/study_rooms/screens/study_rooms_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

OfflineBank tinyBank() => OfflineBank([
      for (var n = 1; n <= 6; n++)
        BankQuestion(
          number: n,
          chapter: n <= 3 ? 1 : 5,
          prompt: 'Câu thử $n',
          options: const ['Một', 'Hai', 'Ba'],
          answer: 1,
        ),
    ]);

Future<StudyStore> freshStore() async {
  SharedPreferences.setMockInitialValues({});
  return StudyStore.forTest(await SharedPreferences.getInstance());
}

void main() {
  Future<void> useSmallPhone(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
  }

  testWidgets('home shows brand, exam structure and follows the chosen licence',
      (tester) async {
    final store = await freshStore();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: HomeScreen(bank: tinyBank(), store: store, now: DateTime(2026, 12, 2)),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('HocThiLaiXe.app'), findsOneWidget);
    expect(find.text('Thi thử ngay'), findsOneWidget);
    expect(find.text('30 câu · 20 phút · đạt 27'), findsOneWidget);
    expect(find.textContaining('Supabase'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('license-D')));
    await tester.pumpAndSettle();

    expect(store.license, 'D');
    expect(find.text('45 câu · 26 phút · đạt 41'), findsOneWidget);
  });

  testWidgets('an empty critical list explains itself instead of opening a blank session',
      (tester) async {
    final store = await freshStore();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: HomeScreen(bank: tinyBank(), store: store, now: DateTime(2026, 12, 2)),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('Câu điểm liệt'));
    await tester.pump();

    expect(find.textContaining('chưa được nạp'), findsOneWidget);
  });

  testWidgets('home and rooms lay out on a 320x568 phone without overflow', (tester) async {
    await useSmallPhone(tester);
    final store = await freshStore();

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: HomeScreen(bank: tinyBank(), store: store, now: DateTime(2026, 12, 2)),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final quota = RoomQuota.forTest(prefs);
    final access = RoomAccess.forTest(prefs);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StudyRoomsScreen(
          bank: tinyBank(),
          store: store,
          quota: quota,
          access: access,
          now: DateTime(2026, 12, 2),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // The list is lazy: scroll to the bottom card on a short screen.
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Sắp ra mắt'), findsOneWidget);
  });
}
