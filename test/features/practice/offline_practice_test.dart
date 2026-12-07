import 'dart:math';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/data/offline_bank.dart';
import 'package:hocthilaixe_app/features/practice/data/study_store.dart';
import 'package:hocthilaixe_app/features/practice/logic/exam_builder.dart';
import 'package:hocthilaixe_app/features/practice/models/practice_exam_config.dart';
import 'package:hocthilaixe_app/features/practice/screens/exam_room_screen.dart';
import 'package:hocthilaixe_app/features/practice/screens/practice_hub_screen.dart';
import 'package:hocthilaixe_app/features/practice/screens/study_session_screen.dart';
import 'package:hocthilaixe_app/features/study_rooms/logic/room_logic.dart';
import 'package:shared_preferences/shared_preferences.dart';

OfflineBank realBank({Set<int> critical = const {}}) => OfflineBank.parse(
      File('assets/questions/bank.json').readAsStringSync(),
      criticalJson: jsonEncode(critical.toList()),
    );

OfflineBank tinyBank({Set<int> critical = const {}}) => OfflineBank(
      [
        for (var n = 1; n <= 6; n++)
          BankQuestion(
            number: n,
            chapter: n <= 3 ? 1 : 5,
            prompt: 'Câu thử $n',
            options: const ['Một', 'Hai', 'Ba'],
            answer: 1,
          ),
      ],
      critical: critical,
    );

Future<StudyStore> freshStore([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  return StudyStore.forTest(await SharedPreferences.getInstance());
}

/// Asserts the round rule inside every chapter: no question left out of
/// [picked] was taken fewer times than one that was picked.
void expectLeastTakenFirst(OfflineBank bank, List<BankQuestion> picked, int Function(int) taken, {String? reason}) {
  final pickedNums = {for (final q in picked) q.number};
  for (var c = 1; c <= 6; c++) {
    final group = [for (final q in bank.inChapter(c)) if (!bank.isCritical(q.number)) q.number];
    final inExam = group.where(pickedNums.contains).toList();
    final left = group.where((n) => !pickedNums.contains(n)).toList();
    if (inExam.isEmpty || left.isEmpty) continue;
    final mostPicked = inExam.map(taken).reduce(max);
    final leastLeft = left.map(taken).reduce(min);
    expect(mostPicked <= leastLeft, isTrue, reason: '${reason ?? ''} chương $c lấy câu đã thi nhiều hơn câu còn lại');
  }
}

void main() {
  group('bundled question bank', () {
    test('has all 600 questions with exactly one valid answer each', () {
      final bank = realBank();
      expect(bank.questions.length, 600);
      expect([for (final q in bank.questions) q.number], List.generate(600, (i) => i + 1));
      for (final q in bank.questions) {
        expect(q.options.length, inInclusiveRange(2, 4), reason: 'câu ${q.number}');
        expect(q.answer, inInclusiveRange(0, q.options.length - 1), reason: 'câu ${q.number}');
        expect(q.options.any((o) => o.contains('CHƯƠNG')), isFalse, reason: 'câu ${q.number}');
      }
    });

    test('chapter sizes match the official PDF preface', () {
      final bank = realBank();
      expect(
        [for (var c = 1; c <= 6; c++) bank.inChapter(c).length],
        [180, 25, 58, 37, 185, 115],
      );
    });

    test('keeps source wording and the underlined answers of spot-checked questions', () {
      final bank = realBank();
      final q1 = bank.byNumber(1)!;
      expect(q1.prompt, startsWith('Phần của đường bộ'));
      expect(q1.options[q1.answer], 'Phần đường xe chạy.');
      final q301 = bank.byNumber(301)!;
      expect(q301.options, ['Biển 1.', 'Biển 2.', 'Biển 1 và biển 3.', 'Cả ba biển.']);
      expect(q301.answerLabel, 'A');
    });

    test('every question of chapter V has a bundled illustration', () {
      final index = jsonDecode(File('assets/questions/index.json').readAsStringSync()) as Map;
      for (final q in realBank().inChapter(5)) {
        expect(index.containsKey('${q.number}'), isTrue, reason: 'câu ${q.number}');
      }
    });

    test('rejects a record whose answer is outside its options', () {
      expect(
        () => BankQuestion.fromJson({'n': 1, 'c': 1, 'p': 'x', 'o': ['a', 'b'], 'a': 2}),
        throwsFormatException,
      );
    });
  });

  group('exam structure by date', () {
    test('uses the current structure until the day before 01/03/2027', () {
      final day = DateTime(2027, 2, 28);
      expect(PracticeExamConfig.forLicenseOn('C1', day)!.questionCount, 35);
      expect(PracticeExamConfig.forLicenseOn('C1', day)!.durationMinutes, 22);
      expect(PracticeExamConfig.forLicenseOn('C1', day)!.passScore, 32);
      expect(PracticeExamConfig.forLicenseOn('C', day)!.questionCount, 40);
      for (final code in ['D1', 'D2', 'D']) {
        final c = PracticeExamConfig.forLicenseOn(code, day)!;
        expect([c.questionCount, c.durationMinutes, c.passScore], [45, 26, 41]);
      }
    });

    test('switches to the new structure from 01/03/2027', () {
      final day = DateTime(2027, 3, 1);
      final c1 = PracticeExamConfig.forLicenseOn('C1', day)!;
      expect([c1.questionCount, c1.durationMinutes, c1.passScore], [60, 40, 54]);
      final d = PracticeExamConfig.forLicenseOn('D', day)!;
      expect([d.questionCount, d.durationMinutes, d.passScore], [80, 53, 72]);
    });

    test('unknown licence has no structure', () {
      expect(PracticeExamConfig.forLicenseOn('A', DateTime(2026, 12, 2)), isNull);
    });
  });

  group('ExamBuilder', () {
    final config = PracticeExamConfig.forLicenseOn('C1', DateTime(2026, 12, 2))!;

    test('random exam has the configured size and no duplicates', () {
      final picked = ExamBuilder.random(realBank(), config);
      expect(picked.length, 35);
      expect({for (final q in picked) q.number}.length, 35);
    });

    test('consecutive random exams do not repeat questions while a group has unused ones', () {
      final bank = realBank();
      final seen = <int, int>{};
      var clock = 0;
      final all = <int>{};
      // C1: chapter 6 gives 10 questions per exam out of 115, so 11 exams
      // still draw only unseen questions in every chapter.
      for (var i = 0; i < 11; i++) {
        final picked = ExamBuilder.random(bank, config, lastSeen: (n) => seen[n]);
        final nums = [for (final q in picked) q.number];
        expect(nums.length, 35);
        expect(nums.toSet().length, 35);
        expect(all.intersection(nums.toSet()), isEmpty, reason: 'đề ${i + 1} lặp câu cũ');
        all.addAll(nums);
        clock++;
        for (final n in nums) {
          seen[n] = clock;
        }
      }
      expect(all.length, 385);
    });

    test('prefers never-taken questions, then the least taken, inside each group', () {
      final bank = realBank();
      // 591..595 never taken; in chapter 1 only 1..20 were taken once, the
      // rest twice; every other question once.
      int taken(int n) => n >= 591 && n <= 595 ? 0 : (n <= 180 && n > 20 ? 2 : 1);
      int? seen(int n) => taken(n) == 0 ? null : n;
      final picked = ExamBuilder.random(bank, config, lastSeen: seen, timesTaken: taken);
      final nums = {for (final q in picked) q.number};
      expect(nums.containsAll({for (var n = 591; n <= 595; n++) n}), isTrue);
      // C1 takes 11 questions from chapter 1 (no critical list here): all of
      // them come from the least taken 1..20, chosen at random.
      final ch1 = nums.where((n) => n <= 180).toSet();
      expect(ch1.length, 11);
      expect(ch1.every((n) => n <= 20), isTrue);
    });

    test('with a critical list the critical question is never the one just taken', () {
      final bank = realBank(critical: {10, 20, 30});
      // All three criticals were taken once; 30 was in the most recent exam.
      int? seen(int n) => switch (n) { 10 => 500, 20 => 100, 30 => 900, _ => null };
      final chosen = <int>{};
      for (var i = 0; i < 20; i++) {
        final picked = ExamBuilder.random(bank, config, lastSeen: seen);
        final nums = [for (final q in picked) q.number];
        expect(nums.length, 35);
        expect(nums.toSet().length, 35);
        expect(nums, isNot(contains(30)));
        chosen.addAll(nums.where((n) => n == 10 || n == 20));
      }
      // 10 and 20 are in the same round, so both get picked over 20 exams.
      expect(chosen, {10, 20});
    });

    test('a fixed set is repeatable and sets differ from each other', () {
      final bank = realBank();
      List<int> nums(int set) => [for (final q in ExamBuilder.fixedSet(bank, config, set)) q.number];
      expect(nums(3), nums(3));
      expect(nums(3), isNot(nums(4)));
    });

    test('bundled critical list is the official 60 questions (CV 2262, PL III)', () {
      final nums = (jsonDecode(File('assets/questions/critical.json').readAsStringSync()) as List)
          .cast<int>();
      expect(nums.length, 60);
      expect(nums.toSet().length, 60);
      final bank = realBank(critical: nums.toSet());
      final byChapter = <int, int>{};
      for (final q in bank.criticalQuestions) {
        byChapter[q.chapter] = (byChapter[q.chapter] ?? 0) + 1;
      }
      expect(bank.criticalQuestions.length, 60);
      expect(byChapter, {1: 47, 2: 2, 3: 11});
    });

    test('includes a critical question when an official list is bundled', () {
      final bank = realBank(critical: {10, 20, 30});
      for (var i = 0; i < 25; i++) {
        final picked = ExamBuilder.random(bank, config);
        expect(picked.any((q) => bank.isCritical(q.number)), isTrue);
      }
    });

    test('passes at the threshold and fails below it', () {
      final bank = tinyBank();
      const cfg = PracticeExamConfig(licenseCode: 'X', questionCount: 6, durationMinutes: 5, passScore: 5);
      final qs = bank.questions;
      final five = ExamBuilder.grade(bank, cfg, qs, {for (final q in qs.take(5)) q.number: 1, 6: 0});
      expect(five.correct, 5);
      expect(five.passed, isTrue);
      final four = ExamBuilder.grade(bank, cfg, qs, {for (final q in qs.take(4)) q.number: 1});
      expect(four.passed, isFalse);
      expect(four.unanswered, [5, 6]);
    });

    test('a wrong or blank critical question fails even with a full score', () {
      final bank = tinyBank(critical: {2});
      const cfg = PracticeExamConfig(licenseCode: 'X', questionCount: 6, durationMinutes: 5, passScore: 4);
      final qs = bank.questions;
      final wrongCritical = ExamBuilder.grade(bank, cfg, qs, {
        for (final q in qs) q.number: q.number == 2 ? 0 : 1,
      });
      expect(wrongCritical.correct, 5);
      expect(wrongCritical.failedCritical, isTrue);
      expect(wrongCritical.passed, isFalse);
      final blankCritical = ExamBuilder.grade(bank, cfg, qs, {
        for (final q in qs) if (q.number != 2) q.number: 1,
      });
      expect(blankCritical.failedCritical, isTrue);
    });
  });


  group('random exam when unseen questions run out', () {
    final config = PracticeExamConfig.forLicenseOn('C1', DateTime(2026, 12, 2))!;

    test('goes round by round, always full, never fails or restarts', () {
      final bank = realBank();
      final seen = <int, int>{};
      final taken = <int, int>{};
      // Chapter 6 holds 115 questions, 10 per C1 exam: unseen ones run out
      // during exam 12. Go on well past that.
      for (var i = 1; i <= 40; i++) {
        final picked = ExamBuilder.random(
          bank,
          config,
          lastSeen: (n) => seen[n],
          timesTaken: (n) => taken[n] ?? 0,
        );
        final nums = [for (final q in picked) q.number];
        expect(nums.length, 35, reason: 'đề $i phải đủ 35 câu');
        expect(nums.toSet().length, 35, reason: 'đề $i không lặp câu trong đề');
        expectLeastTakenFirst(bank, picked, (n) => taken[n] ?? 0, reason: 'đề $i');
        for (final n in nums) {
          seen[n] = i;
          taken[n] = (taken[n] ?? 0) + 1;
        }
      }
    });

    test('the second round is reshuffled, not a replay of the first', () {
      final bank = realBank();
      final seen = <int, int>{};
      final taken = <int, int>{};
      final rng = Random(7);
      final examOf = <int, int>{}; // chapter-6 question -> its exam in round 1
      final ch6 = {for (final q in bank.inChapter(6)) q.number};
      for (var i = 1; i <= 22; i++) {
        final picked = ExamBuilder.random(
          bank,
          config,
          random: rng,
          lastSeen: (n) => seen[n],
          timesTaken: (n) => taken[n] ?? 0,
        );
        final round2 = <int>{};
        for (final q in picked) {
          final n = q.number;
          if (ch6.contains(n)) {
            if ((taken[n] ?? 0) == 0) {
              examOf[n] = i;
            } else {
              round2.add(examOf[n]!);
            }
          }
          seen[n] = i;
          taken[n] = (taken[n] ?? 0) + 1;
        }
        // From exam 13 on chapter 6 is in its second round: its questions
        // come from several exams of the first round, not one exam replayed.
        if (i >= 13) expect(round2.length, greaterThanOrEqualTo(3), reason: 'đề $i');
      }
    });

    test('a repeated exam swaps one question, no reshuffle', () {
      final bank = realBank();
      int? seen(int n) => n;
      int taken(int n) => n; // a full order, so the swap is visible
      final first = ExamBuilder.random(bank, config, random: Random(1), lastSeen: seen, timesTaken: taken);
      final again = ExamBuilder.random(
        bank,
        config,
        random: Random(1),
        lastSeen: seen,
        timesTaken: taken,
        avoid: {ExamBuilder.signature(first.map((q) => q.number))},
      );
      final a = {for (final q in first) q.number};
      final b = {for (final q in again) q.number};
      expect(b.length, 35);
      expect(a.intersection(b).length, 34);
    });

    test('room rounds take unused questions, then the least used', () {
      final bank = realBank();
      final used = {for (final q in bank.questions) q.number: 1 + q.number % 3};
      final picked = ExamBuilder.seeded(bank, config, 'room|C1|4', usedInRound: used, usedCount: used);
      expect(picked.length, 35);
      expectLeastTakenFirst(bank, picked, (n) => used[n]!);
    });

    test('five rounds of a room are full exams that never repeat an exam', () {
      final bank = realBank();
      final sigs = <String>{};
      for (var r = 1; r <= RoomSession.maxRounds; r++) {
        final exam = RoomSession(roomId: 'abc', leaderLicense: 'C1', round: r).questions(bank, DateTime(2026, 12, 2))!;
        expect(exam.length, 35);
        expect(sigs.add(ExamBuilder.signature(exam.map((q) => q.number))), isTrue);
      }
    });
  });

  group('StudyStore', () {
    test('remembers when each question was last answered, across a restart', () async {
      final store = await freshStore();
      expect(store.lastSeenAt(5), isNull);
      final before = DateTime.now().millisecondsSinceEpoch;
      store.record(5, correct: true);
      store.recordAll({6: false, 7: true});
      expect(store.lastSeenAt(5), greaterThanOrEqualTo(before));
      expect(store.lastSeenAt(6), store.lastSeenAt(7));
      expect(store.lastSeenAt(8), isNull);
      await Future<void>.delayed(Duration.zero);
      final prefs = await SharedPreferences.getInstance();
      final reopened = StudyStore.forTest(prefs);
      expect(reopened.lastSeenAt(5), store.lastSeenAt(5));
      expect(reopened.lastSeenAt(8), isNull);
    });

    test('a submitted exam marks blank questions as taken, without a score', () async {
      final store = await freshStore();
      store.recordAll({6: false, 7: true}, seen: [6, 7, 8]);
      expect(store.lastSeenAt(8), isNotNull);
      expect(store.timesTakenOf(8), 1);
      expect(store.timesTakenOf(6), 1);
      expect(store.statOf(8).right + store.statOf(8).wrong, 0);
      expect(store.lastSeenAt(9), isNull);
    });

    test('a saved hạng B is kept; an unknown licence falls back to C1', () async {
      final store = await freshStore({
        'study_store_v1': jsonEncode({'license': 'B'}),
      });
      expect(store.license, 'B');
      store.license = 'BE';
      expect(store.license, 'B');
      store.license = 'D2';
      expect(store.license, 'D2');
      final old = await freshStore({
        'study_store_v1': jsonEncode({'license': 'B2'}),
      });
      expect(old.license, 'C1');
    });

    test('a question saved while studying is kept 48 hours', () async {
      var now = DateTime(2026, 12, 5, 10);
      StudyStore.clock = () => now;
      addTearDown(() => StudyStore.clock = DateTime.now);
      final store = await freshStore();

      store.toggleBookmark(7);
      expect(store.bookmarks(), [7]);
      expect(store.savedUntilOf(7), DateTime(2026, 12, 7, 10));

      now = DateTime(2026, 12, 7, 9, 59);
      expect(store.isBookmarked(7), isTrue);
      now = DateTime(2026, 12, 7, 10);
      expect(store.isBookmarked(7), isFalse);
      expect(store.bookmarks(), isEmpty);

      // Saving again starts a new 48 hours.
      store.toggleBookmark(7);
      expect(store.savedUntilOf(7), DateTime(2026, 12, 9, 10));
      store.toggleBookmark(7);
      expect(store.bookmarks(), isEmpty);
    });

    test('older saves and rewards stay for good', () async {
      StudyStore.clock = () => DateTime(2030);
      addTearDown(() => StudyStore.clock = DateTime.now);
      final store = await freshStore({
        'study_store_v1': jsonEncode({
          'stats': {
            '3': {'r': 0, 'w': 0, 'b': true},
          },
        }),
      });
      expect(store.bookmarks(), [3]);
      expect(store.savedUntilOf(3), isNull);
      store.savePermanently(9);
      expect(store.bookmarks(), [3, 9]);
    });

    test('merging backups keeps the longer save', () async {
      StudyStore.clock = () => DateTime(2026, 12, 5);
      addTearDown(() => StudyStore.clock = DateTime.now);
      final store = await freshStore();
      store.toggleBookmark(4);
      final later = DateTime(2026, 12, 9).millisecondsSinceEpoch;
      store.mergeCloud({
        'stats': {
          '4': {'r': 0, 'w': 0, 'b': true, 'bu': later},
          '5': {'r': 0, 'w': 0, 'b': true},
        },
      });
      expect(store.savedUntilOf(4), DateTime(2026, 12, 9));
      expect(store.savedUntilOf(5), isNull);
      expect(store.bookmarks(), [4, 5]);
    });

    test('keeps stats, bookmarks, history and session across a restart', () async {
      final store = await freshStore();
      store.record(5, correct: false);
      store.record(5, correct: false);
      store.record(7, correct: true);
      store.toggleBookmark(7);
      store.license = 'C1';
      store.addExam(ExamRecord(
        at: DateTime(2026, 12, 2, 9, 30),
        license: 'C1',
        label: 'Bộ đề 2',
        total: 35,
        correct: 33,
        passScore: 32,
        failedCritical: false,
        timedOut: false,
        seconds: 600,
        wrongNumbers: const [5, 9],
        setNumber: 2,
      ));
      store.saveSession(const SavedSession(
        title: 'Ôn theo chương',
        numbers: [1, 2, 3],
        index: 1,
        answers: {1: 0},
      ));

      final reopened = StudyStore.forTest(await SharedPreferences.getInstance());
      expect(reopened.statOf(5).wrong, 2);
      expect(reopened.statOf(5).lastCorrect, isFalse);
      expect(reopened.isBookmarked(7), isTrue);
      expect(reopened.license, 'C1');
      expect(reopened.history.single.passed, isTrue);
      expect(reopened.history.single.setNumber, 2);
      expect(reopened.session!.remaining, 2);
      expect(reopened.summary(600).doing, 2);
    });

    test('summary counts the latest attempt of each question', () async {
      final store = await freshStore();
      store.record(1, correct: true);
      store.record(2, correct: false);
      store.record(2, correct: true); // fixed later
      store.record(3, correct: false);
      final s = store.summary(10);
      expect([s.correct, s.wrong, s.unseen], [2, 1, 7]);
      expect(store.wrongNow(), [3]);
      store.record(2, correct: false); // wrong again: missed twice, listed first
      expect(store.wrongNow(), [2, 3]);
    });

    test('the traffic-sign test takes chapter V only, least taken first', () {
      final bank = OfflineBank([
        for (var n = 1; n <= 60; n++)
          BankQuestion(number: n, chapter: n <= 30 ? 5 : 1, prompt: 'Câu $n', options: const ['A', 'B'], answer: 0),
      ]);
      final taken = {for (var n = 1; n <= 5; n++) n: 3};
      final exam = ExamBuilder.signExam(bank, timesTaken: (n) => taken[n] ?? 0);
      expect(exam, hasLength(25));
      expect(exam.every((q) => q.chapter == 5), isTrue);
      expect(exam.map((q) => q.number).toSet().length, 25);
      expect(exam.any((q) => q.number <= 5), isFalse);
    });

    test('reset clears progress but keeps the licence', () async {
      final store = await freshStore();
      store.license = 'D';
      store.record(1, correct: false);
      store.resetAll();
      expect(store.summary(600).answered, 0);
      expect(store.license, 'D');
    });

    test('corrupt saved data starts clean instead of crashing', () async {
      final store = await freshStore({'study_store_v1': '{not json'});
      expect(store.summary(600).answered, 0);
      expect(store.history, isEmpty);
    });
  });

  group('screens', () {
    testWidgets('practice hub shows progress and all eight modes', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = await freshStore();
      store.record(1, correct: true);
      store.record(2, correct: false);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: PracticeHubScreen(
            bank: tinyBank(),
            store: store,
            now: DateTime(2026, 12, 2),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      for (final label in [
        'Đề ngẫu nhiên',
        'Thi theo bộ đề',
        'Câu sai',
        'Ôn theo chương',
        'Câu điểm liệt',
        'Học biển báo',
        'Đề thi biển báo',
        'Câu đã lưu',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Đúng 1'), findsOneWidget);
      expect(find.text('Sai 1'), findsOneWidget);
      expect(find.text('Chưa làm 4'), findsOneWidget);
      expect(find.textContaining('35 câu · 22 phút'), findsWidgets);
      expect(find.textContaining('Từ 01/03/2027: 60 câu'), findsOneWidget);
    });

    testWidgets('study session reveals the answer and records it', (tester) async {
      final store = await freshStore();
      await tester.pumpWidget(MaterialApp(
        home: StudySessionScreen(
          title: 'Thử',
          bank: tinyBank(),
          store: store,
          numbers: const [1, 2],
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Một')); // wrong, the answer is "Hai"
      await tester.pump();
      expect(store.statOf(1).lastCorrect, isFalse);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.byIcon(Icons.cancel), findsOneWidget);
      expect(store.session!.remaining, 1);
    });

    testWidgets('review retry includes skipped questions, not only wrong ones', (tester) async {
      final store = await freshStore();
      await tester.pumpWidget(MaterialApp(
        home: StudySessionScreen(
          title: 'Ôn lại câu sai',
          bank: tinyBank(),
          store: store,
          numbers: const [1, 2, 3],
        ),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hai')); // 1 right
      await tester.pump();
      await tester.tap(find.text('Câu tiếp theo')); // 2 skipped
      await tester.pumpAndSettle();
      await tester.tap(find.text('Câu tiếp theo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Một')); // 3 wrong
      await tester.pump();
      await tester.tap(find.text('Xem kết quả'));
      await tester.pumpAndSettle();

      expect(find.text('Đúng 1/3 câu · sai 1 · bỏ qua 1.'), findsOneWidget);
      expect(find.text('Làm lại 2 câu sai, bỏ qua'), findsOneWidget);
    });

    testWidgets('exam room grades on submit and stores the result', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = await freshStore();
      const cfg = PracticeExamConfig(licenseCode: 'X', questionCount: 2, durationMinutes: 5, passScore: 2);
      final bank = tinyBank();

      await tester.pumpWidget(MaterialApp(
        home: ExamRoomScreen(
          bank: bank,
          store: store,
          config: cfg,
          questions: bank.questions.take(2).toList(),
          label: 'Đề thử',
        ),
      ));
      await tester.pump();

      await tester.tap(find.text('Hai'));
      await tester.pump();
      await tester.tap(find.text('Câu tiếp theo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hai'));
      await tester.pump();
      await tester.tap(find.text('Nộp bài'));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Nộp bài')));
      await tester.pumpAndSettle();

      expect(find.text('ĐẠT'), findsOneWidget);
      expect(store.history.single.correct, 2);
      expect(store.statOf(1).lastCorrect, isTrue);
    });

    testWidgets('exam room fails a blank paper', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final store = await freshStore();
      const cfg = PracticeExamConfig(licenseCode: 'X', questionCount: 1, durationMinutes: 5, passScore: 1);
      final bank = tinyBank();

      await tester.pumpWidget(MaterialApp(
        home: ExamRoomScreen(
          bank: bank,
          store: store,
          config: cfg,
          questions: bank.questions.take(1).toList(),
          label: 'Đề thử',
        ),
      ));
      await tester.pump();
      await tester.tap(find.text('Nộp bài'));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Nộp bài')));
      await tester.pumpAndSettle();

      expect(find.text('KHÔNG ĐẠT'), findsOneWidget);
      expect(store.history.single.passed, isFalse);
    });
  });
}
