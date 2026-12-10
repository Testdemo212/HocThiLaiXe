import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/data/offline_bank.dart';
import 'package:hocthilaixe_app/features/home/screens/home_screen.dart';
import 'package:hocthilaixe_app/features/practice/data/study_store.dart';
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

    expect(find.text('Học Thi GPLX'), findsOneWidget);
    expect(find.textContaining('Phiên bản 1.0.0'), findsOneWidget);
    // Entries that only duplicated the bottom tabs are gone.
    expect(find.text('Tất cả chế độ ôn luyện'), findsNothing);
    expect(find.text('Thi đua một mình'), findsNothing);
    expect(find.byTooltip('Lịch sử điểm thi'), findsNothing);
    expect(find.text('Thi thử ngay'), findsOneWidget);
    expect(find.text('35 câu · 22 phút · đạt 32'), findsOneWidget);
    expect(find.textContaining('Supabase'), findsNothing);

    // One compact button instead of a long row of chips; the sheet lists all licences.
    await tester.tap(find.byKey(const ValueKey('license-picker')));
    await tester.pumpAndSettle();
    for (final code in ['B', 'C1', 'C', 'D1', 'D2', 'D']) {
      expect(find.byKey(ValueKey('license-$code')), findsOneWidget);
    }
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

  testWidgets('home lays out on a 320x568 phone without overflow', (tester) async {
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

  });
}
