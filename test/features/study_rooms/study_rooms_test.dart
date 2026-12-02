import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/data/offline_bank.dart';
import 'package:hocthilaixe_app/features/practice/data/study_store.dart';
import 'package:hocthilaixe_app/features/practice/models/practice_exam_config.dart';
import 'package:hocthilaixe_app/features/study_rooms/data/room_access.dart';
import 'package:hocthilaixe_app/features/study_rooms/data/room_quota.dart';
import 'package:hocthilaixe_app/features/study_rooms/logic/room_logic.dart';
import 'package:hocthilaixe_app/features/study_rooms/screens/study_rooms_screen.dart';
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

Future<RoomQuota> freshQuota([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  return RoomQuota.forTest(await SharedPreferences.getInstance());
}

Future<RoomAccess> freshAccess([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  return RoomAccess.forTest(await SharedPreferences.getInstance());
}

ExamRecord rec(String label, DateTime at, {int correct = 28, String license = 'B', bool critical = false}) =>
    ExamRecord(
      at: at,
      license: license,
      label: label,
      total: 30,
      correct: correct,
      passScore: 27,
      failedCritical: critical,
      timedOut: false,
      seconds: 600,
      wrongNumbers: const [],
    );

void main() {
  group('RoomRules', () {
    test('follow the exam structure of the day, not a fixed table', () {
      final before = RoomRules.forLicenseOn('B', DateTime(2026, 12, 2))!;
      expect(before.config.questionCount, 30);
      expect(before.halfThreshold, 15);
      final after = RoomRules.forLicenseOn('B', DateTime(2027, 3, 1))!;
      expect(after.config.questionCount, 50);
      expect(after.halfThreshold, 25);
      expect(RoomRules.forLicenseOn('D', DateTime(2027, 3, 1))!.halfThreshold, 40);
      expect(RoomRules.forLicenseOn('A', DateTime(2026, 12, 2)), isNull);
    });

    test('half threshold rounds up and flags scores below it', () {
      const odd = PracticeExamConfig(
        licenseCode: 'X',
        questionCount: 35,
        durationMinutes: 22,
        passScore: 32,
      );
      final rules = RoomRules(config: odd);
      expect(rules.halfThreshold, 18);
      expect(rules.isBelowHalf(17), isTrue);
      expect(rules.isBelowHalf(18), isFalse);
      expect(rules.dailyLimit, 5);
    });
  });

  group('bots and ranking', () {
    final config = PracticeExamConfig.forLicenseOn('B', DateTime(2026, 12, 2))!;

    test('a seeded simulation is repeatable and stays within the exam', () {
      final a = simulateBots(config, Random(7));
      final b = simulateBots(config, Random(7));
      expect(a.length, roomBots.length);
      for (var i = 0; i < a.length; i++) {
        expect(a[i].correct, b[i].correct);
        expect(a[i].seconds, b[i].seconds);
        expect(a[i].correct, inInclusiveRange(0, config.questionCount));
        expect(a[i].seconds, inInclusiveRange(1, config.durationMinutes * 60));
        expect(a[i].passed, a[i].correct >= config.passScore);
      }
    });

    test('ranks by score, then by shorter time, then the learner first', () {
      final ranked = rankPlayers(const [
        RoomPlayer(name: 'Bot A', correct: 25, seconds: 300, passed: false),
        RoomPlayer(name: 'Bot B', correct: 28, seconds: 900, passed: true),
        RoomPlayer(name: 'Bạn', correct: 28, seconds: 600, passed: true, isYou: true),
        RoomPlayer(name: 'Bot C', correct: 28, seconds: 600, passed: true),
      ]);
      expect([for (final p in ranked) p.name], ['Bạn', 'Bot C', 'Bot B', 'Bot A']);
    });

    test('the winner is the best ranked player who passed, or nobody', () {
      final ranked = rankPlayers(const [
        RoomPlayer(name: 'Bot A', correct: 29, seconds: 300, passed: false),
        RoomPlayer(name: 'Bạn', correct: 28, seconds: 600, passed: true, isYou: true),
      ]);
      expect(roomWinner(ranked)!.name, 'Bạn');
      expect(
        roomWinner(rankPlayers(const [
          RoomPlayer(name: 'Bot A', correct: 10, seconds: 300, passed: false),
        ])),
        isNull,
      );
    });
  });

  group('RoomQuota', () {
    test('allows five games a day, then refuses and changes nothing', () async {
      final quota = await freshQuota();
      final day = DateTime(2026, 12, 2, 9);
      expect(quota.remainingOn(day), 5);
      for (var i = 0; i < 5; i++) {
        expect(await quota.consume(day), isTrue);
      }
      expect(quota.remainingOn(day), 0);
      expect(await quota.consume(day), isFalse);
      expect(quota.usedOn(day), 5);
    });

    test('a new day starts again from five', () async {
      final quota = await freshQuota();
      await quota.consume(DateTime(2026, 12, 2, 23, 59));
      expect(quota.remainingOn(DateTime(2026, 12, 2, 23, 59)), 4);
      expect(quota.remainingOn(DateTime(2026, 12, 3, 0, 1)), 5);
      expect(await quota.consume(DateTime(2026, 12, 3, 0, 1)), isTrue);
      expect(quota.usedOn(DateTime(2026, 12, 3, 8)), 1);
    });

    test('reading the quota never writes', () async {
      final quota = await freshQuota({'room_quota_date': '2026-12-01', 'room_quota_used': 5});
      expect(quota.remainingOn(DateTime(2026, 12, 2)), 5);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('room_quota_used'), 5);
    });
  });

  group('RoomAccess', () {
    final lockAt = DateTime(2026, 12, 2, 10);

    test('starts open and remembers a lock across a restart', () async {
      final access = await freshAccess();
      expect(access.lock, isNull);
      expect(access.activeLock(const []), isNull);
      await access.lockAt(lockAt, 'B');
      final reopened = RoomAccess.forTest(await SharedPreferences.getInstance());
      expect(reopened.lock!.license, 'B');
      expect(reopened.lock!.at, lockAt);
      expect(reopened.activeLock(const []), isNotNull);
    });

    test('only a passed practice exam of the locked class after the lock lifts it', () async {
      final access = await freshAccess();
      await access.lockAt(lockAt, 'B');
      final later = lockAt.add(const Duration(hours: 1));

      // Not enough: a room game, another class, a fail, a critical miss, or an older pass.
      expect(access.activeLock([rec(roomExamLabel, later)]), isNotNull);
      expect(access.activeLock([rec('Đề ngẫu nhiên', later, license: 'C1')]), isNotNull);
      expect(access.activeLock([rec('Đề ngẫu nhiên', later, correct: 26)]), isNotNull);
      expect(access.activeLock([rec('Đề ngẫu nhiên', later, critical: true)]), isNotNull);
      expect(
        access.activeLock([rec('Đề ngẫu nhiên', lockAt.subtract(const Duration(hours: 1)))]),
        isNotNull,
      );

      // Enough: a random exam or a fixed set, passed after the lock.
      expect(access.activeLock([rec('Đề ngẫu nhiên', later)]), isNull);
      expect(access.activeLock([rec('Bộ đề 3', later, correct: 27)]), isNull);
    });

    test('a new low score locks again even after an earlier unlock', () async {
      final access = await freshAccess();
      await access.lockAt(lockAt, 'B');
      final pass = rec('Đề ngẫu nhiên', lockAt.add(const Duration(hours: 1)));
      expect(access.activeLock([pass]), isNull);
      await access.lockAt(lockAt.add(const Duration(hours: 2)), 'B');
      expect(access.activeLock([pass]), isNotNull);
    });
  });

  group('StudyRoomsScreen', () {
    Future<StudyStore> freshStore() async {
      SharedPreferences.setMockInitialValues({});
      return StudyStore.forTest(await SharedPreferences.getInstance());
    }

    testWidgets('shows the rules of the day and the remaining games', (tester) async {
      final store = await freshStore();
      final quota = await freshQuota();
      final access = await freshAccess();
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

      expect(find.text('Lớp Thi Đua'), findsOneWidget);
      expect(find.textContaining('Hạng B'), findsWidgets);
      expect(find.textContaining('30 câu · 20 phút · đạt từ 27'), findsOneWidget);
      expect(find.textContaining('Dưới 15 câu'), findsOneWidget);
      expect(find.text('Lượt hôm nay: 5/5'), findsOneWidget);
      expect(find.text('Tạo phòng thi'), findsOneWidget);
      expect(find.text('Sắp ra mắt'), findsOneWidget);
      expect(find.text('ĐĂNG NHẬP'), findsNothing);
    });

    testWidgets('disables the button when no games are left today', (tester) async {
      final store = await freshStore();
      final quota = await freshQuota({'room_quota_date': '2026-12-02', 'room_quota_used': 5});
      final access = await freshAccess();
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

      expect(find.text('Lượt hôm nay: 0/5'), findsOneWidget);
      final button = tester.widget<ButtonStyleButton>(find.byWidgetPredicate((w) => w is FilledButton));
      expect(button.onPressed, isNull);
      expect(find.text('Hết lượt hôm nay'), findsOneWidget);
    });
    testWidgets('a locked room explains how to reopen and offers a practice exam', (tester) async {
      final store = await freshStore();
      final quota = await freshQuota();
      final access = await freshAccess({
        'room_lock_at': DateTime(2026, 12, 2, 8).millisecondsSinceEpoch,
        'room_lock_license': 'B',
      });
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: StudyRoomsScreen(
            bank: tinyBank(),
            store: store,
            quota: quota,
            access: access,
            now: DateTime(2026, 12, 2, 12),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.textContaining('phòng bị khóa. Làm một bài thi thử hạng B đạt'), findsOneWidget);
      expect(find.text('Phòng đang khóa'), findsOneWidget);
      final button = tester.widget<ButtonStyleButton>(
        find.byWidgetPredicate((w) => w is FilledButton),
      );
      expect(button.onPressed, isNull);
      expect(find.text('Thi thử hạng B để mở khóa'), findsOneWidget);
    });

    testWidgets('a passed practice exam after the lock reopens the room', (tester) async {
      final store = await freshStore();
      store.addExam(rec('Đề ngẫu nhiên', DateTime(2026, 12, 2, 9)));
      final quota = await freshQuota();
      final access = await freshAccess({
        'room_lock_at': DateTime(2026, 12, 2, 8).millisecondsSinceEpoch,
        'room_lock_license': 'B',
      });
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: StudyRoomsScreen(
            bank: tinyBank(),
            store: store,
            quota: quota,
            access: access,
            now: DateTime(2026, 12, 2, 12),
          ),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Phòng đang khóa'), findsNothing);
      expect(find.text('Tạo phòng thi'), findsOneWidget);
      final button = tester.widget<ButtonStyleButton>(
        find.byWidgetPredicate((w) => w is FilledButton),
      );
      expect(button.onPressed, isNotNull);
    });
  });
}
