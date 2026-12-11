import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/data/offline_bank.dart';
import 'package:hocthilaixe_app/features/practice/data/study_store.dart';
import 'package:hocthilaixe_app/features/profile/screens/lesson_screen.dart';
import 'package:hocthilaixe_app/features/study_rooms/data/room_service.dart';
import 'package:hocthilaixe_app/features/study_rooms/logic/room_logic.dart';
import 'package:hocthilaixe_app/features/study_rooms/screens/room_lobby_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeBackend implements RoomBackend {
  FakeBackend(this.uid);
  @override
  final String? uid;
  final room = StreamController<OnlineRoom?>.broadcast();
  final results = StreamController<List<RoomResult>>.broadcast();
  final calls = <String>[];

  @override
  Stream<OnlineRoom?> watch(String code) => room.stream;
  @override
  Stream<List<RoomResult>> watchResults(String code) => results.stream;
  @override
  Future<RoomOutcome> start(String code) async => _call('start');
  @override
  Future<RoomOutcome> finish(String code) async => _call('finish');
  @override
  Future<RoomOutcome> leave(String code) async => _call('leave');
  @override
  Future<RoomOutcome> delete(String code) async => _call('delete');
  @override
  Future<RoomOutcome> submit(String code, ExamRecord record, int maxSeconds) async => _call('submit');
  RoomOutcome _call(String name) {
    calls.add(name);
    return const RoomOutcome.ok();
  }
}

OnlineRoom room({List<String> members = const ['ana'], String status = 'waiting'}) => OnlineRoom(
      code: 'ABC234',
      leader: 'ana',
      license: 'C1',
      status: status,
      members: members,
      names: const {'ana': 'Ana', 'binh': 'Bình'},
      questions: const [1, 2, 3],
      minutes: 22,
      pass: 2,
      startedAt: status == 'waiting' ? null : DateTime.now().subtract(const Duration(minutes: 30)),
    );

void main() {
  group('ranking and codes', () {
    test('passed first, then more correct, then faster; ties share a place', () {
      final ranked = rankResults(passScore: 30, const [
        RoomResult(uid: 'a', correct: 30, failedCritical: false, seconds: 600),
        RoomResult(uid: 'b', correct: 33, failedCritical: true, seconds: 900),
        RoomResult(uid: 'c', correct: 30, failedCritical: false, seconds: 500),
        RoomResult(uid: 'd', correct: 30, failedCritical: false, seconds: 500),
      ]);
      expect([for (final (p, r) in ranked) '$p${r.uid}'], ['1c', '1d', '3a', '4b']);
    });

    test('room codes avoid look-alike characters and normalise input', () {
      for (var i = 0; i < 200; i++) {
        expect(newRoomCode(), matches(RegExp(r'^[A-HJKMNP-Z2-9]{6}$')));
      }
      expect(normalizeRoomCode(' abc-234 '), 'ABC234');
    });

    test('typed question numbers accept lists and ranges', () {
      expect(parseQuestionNumbers('12, 45-47 7 0 999 12'), [12, 45, 46, 47, 7]);
    });
  });

  group('lessons in the store', () {
    test('persist, merge from backup by newest change, and wipe', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = StudyStore.forTest(prefs);
      final l = store.createLesson('  Biển cấm  ', note: 'ghi chú', numbers: [3, 3, 1])!;
      expect(l.title, 'Biển cấm');
      expect(l.numbers, [3, 1]);
      expect(store.addToLesson(l.id, [1, 9]), 1);
      await Future<void>.delayed(Duration.zero);
      final reopened = StudyStore.forTest(prefs);
      expect(reopened.lessons.single.numbers, [3, 1, 9]);

      reopened.mergeCloud({
        'stats': {},
        'lessons': [
          {
            'id': l.id,
            't': 'Cũ hơn',
            'q': [1],
            'u': 0
          },
          {
            'id': 'other',
            't': 'Từ máy khác',
            'q': [5],
            'u': 1
          },
        ],
      });
      expect(reopened.lessonById(l.id)!.title, 'Biển cấm');
      expect(reopened.lessonById('other')!.numbers, [5]);
      expect(reopened.cloudSnapshot()['lessons'], hasLength(2));

      reopened.resetAll();
      expect(reopened.lessons, isEmpty);
    });

    test('a friend-room score under half locks rooms until a practice exam is passed', () async {
      SharedPreferences.setMockInitialValues({});
      final store = StudyStore.forTest(await SharedPreferences.getInstance());
      store.lockRooms();
      ExamRecord rec(String label, int correct) => ExamRecord(
            at: DateTime.now(),
            license: 'C1',
            label: label,
            total: 35,
            correct: correct,
            passScore: 32,
            failedCritical: false,
            timedOut: false,
            seconds: 60,
            wrongNumbers: const [],
          );
      store.addExam(rec(friendRoomLabel, 35)); // a room exam does not unlock
      expect(store.roomLocked, isTrue);
      store.addExam(rec('Đề ngẫu nhiên', 20)); // failed practice does not unlock
      expect(store.roomLocked, isTrue);
      store.addExam(rec(signExamLabel, 25)); // the short sign test does not unlock
      expect(store.roomLocked, isTrue);
      store.addExam(rec('Đề ngẫu nhiên', 33));
      expect(store.roomLocked, isFalse);
    });
  });

  group('lobby', () {
    Future<(FakeBackend, StudyStore)> open(WidgetTester tester, String me) async {
      SharedPreferences.setMockInitialValues({});
      final store = StudyStore.forTest(await SharedPreferences.getInstance());
      final backend = FakeBackend(me);
      final bank = OfflineBank([
        for (var n = 1; n <= 3; n++)
          BankQuestion(number: n, chapter: 1, prompt: 'Câu $n', options: const ['Một', 'Hai'], answer: 1),
      ]);
      await tester.pumpWidget(MaterialApp(
        home: RoomLobbyScreen(code: 'ABC234', bank: bank, store: store, backend: backend),
      ));
      return (backend, store);
    }

    testWidgets('the leader can start only with two people', (tester) async {
      final (backend, _) = await open(tester, 'ana');
      backend.room.add(room());
      await tester.pump();
      backend.results.add(const []);
      await tester.pumpAndSettle();
      expect(find.text('ABC234'), findsOneWidget);
      expect(find.textContaining('Ana (bạn) · trưởng phòng'), findsOneWidget);
      expect(find.textContaining('Cần ít nhất 2 người'), findsOneWidget);
      ButtonStyleButton start() => tester.widget<ButtonStyleButton>(find.byKey(const ValueKey('room-start')));
      expect(start().onPressed, isNull);

      backend.room.add(room(members: ['ana', 'binh']));
      await tester.pumpAndSettle();
      expect(find.text('Bình'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('room-start')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bắt đầu'));
      await tester.pumpAndSettle();
      expect(backend.calls, ['start']);
    });

    testWidgets('after the exam everyone sees the same ranking', (tester) async {
      final (backend, _) = await open(tester, 'binh');
      backend.room.add(room(members: ['ana', 'binh'], status: 'finished'));
      await tester.pump();
      backend.results.add(const [
        RoomResult(uid: 'ana', correct: 2, failedCritical: false, seconds: 100),
        RoomResult(uid: 'binh', correct: 3, failedCritical: false, seconds: 200),
      ]);
      await tester.pumpAndSettle();
      expect(find.text('Kết quả luyện tập'), findsOneWidget);
      expect(find.text('Bình (bạn)'), findsOneWidget);
      expect(find.text('3/3'), findsOneWidget);
      expect(find.text('Phòng đã kết thúc.'), findsOneWidget);
      final first = tester.getTopLeft(find.text('Bình (bạn)')).dy;
      final second = tester.getTopLeft(find.text('Ana')).dy;
      expect(first, lessThan(second));
    });

    testWidgets('results that arrive before the room are not lost; the room is remembered', (tester) async {
      final (backend, store) = await open(tester, 'binh');
      backend.results.add(const [
        RoomResult(uid: 'ana', correct: 2, failedCritical: false, seconds: 100),
      ]);
      await tester.pump();
      backend.room.add(room(members: ['ana', 'binh'], status: 'running'));
      await tester.pumpAndSettle();
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);
      expect(store.lastRoom, 'ABC234');

      backend.room.add(room(members: ['ana', 'binh'], status: 'finished'));
      await tester.pumpAndSettle();
      expect(store.lastRoom, isNull);
    });

    testWidgets('a deleted room explains itself', (tester) async {
      final (backend, _) = await open(tester, 'binh');
      backend.room.add(null);
      await tester.pumpAndSettle();
      expect(find.text('Phòng đã bị trưởng phòng hủy.'), findsOneWidget);
    });
  });
}
