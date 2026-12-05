import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/data/offline_bank.dart';
import 'package:hocthilaixe_app/features/practice/logic/exam_blueprint.dart';
import 'package:hocthilaixe_app/features/practice/logic/exam_builder.dart';
import 'package:hocthilaixe_app/features/practice/models/practice_exam_config.dart';
import 'package:hocthilaixe_app/features/study_rooms/logic/room_logic.dart';

OfflineBank officialBank() {
  final critical = (jsonDecode(File('assets/questions/critical.json').readAsStringSync()) as List)
      .cast<int>();
  return OfflineBank.parse(
    File('assets/questions/bank.json').readAsStringSync(),
    criticalJson: jsonEncode(critical),
  );
}

const licenses = ['B', 'C1', 'C', 'D1', 'D2', 'D'];

void main() {
  final legacyDay = DateTime(2026, 12, 2);
  final newDay = DateTime(2027, 3, 1);

  group('exam numbers follow the regulation and must not change', () {
    // Thông tư 108/2026/TT-BCA, Phụ lục III: from 01/03/2027.
    test('from 01/03/2027: questions, minutes and pass score', () {
      const expected = {
        'C1': [60, 40, 54],
        'C': [70, 47, 63],
        'D1': [80, 53, 72],
        'D2': [80, 53, 72],
        'D': [80, 53, 72],
      };
      for (final e in expected.entries) {
        final c = PracticeExamConfig.forLicenseOn(e.key, newDay)!;
        expect([c.questionCount, c.durationMinutes, c.passScore], e.value, reason: e.key);
      }
    });

    // Thông tư 12/2025/TT-BCA, Phụ lục IV mục A (in force until 28/02/2027).
    test('until 28/02/2027: questions, minutes and pass score', () {
      const expected = {
        'C1': [35, 22, 32],
        'C': [40, 24, 36],
        'D1': [45, 26, 41],
        'D2': [45, 26, 41],
        'D': [45, 26, 41],
      };
      for (final e in expected.entries) {
        final c = PracticeExamConfig.forLicenseOn(e.key, DateTime(2027, 2, 28))!;
        expect([c.questionCount, c.durationMinutes, c.passScore], e.value, reason: e.key);
      }
    });

    test('the switch happens exactly on 01/03/2027', () {
      expect(PracticeExamConfig.forLicenseOn('C1', DateTime(2027, 2, 28, 23, 59))!.questionCount, 35);
      expect(PracticeExamConfig.forLicenseOn('C1', DateTime(2027, 3, 1))!.questionCount, 60);
    });

    test('the app covers exactly B, C1, C, D1, D2, D', () {
      expect(PracticeExamConfig.licenseCodes, ['B', 'C1', 'C', 'D1', 'D2', 'D']);
      final bOld = PracticeExamConfig.forLicenseOn('B', legacyDay)!;
      expect([bOld.questionCount, bOld.durationMinutes, bOld.passScore], [30, 20, 27]);
      final bNew = PracticeExamConfig.forLicenseOn('B', newDay)!;
      expect([bNew.questionCount, bNew.durationMinutes, bNew.passScore], [50, 33, 45]);
      expect(PracticeExamConfig.legacy.map((c) => c.licenseCode), PracticeExamConfig.licenseCodes);
      expect(PracticeExamConfig.supported.map((c) => c.licenseCode), PracticeExamConfig.licenseCodes);
    });
  });

  group('exam structure (Công văn 2262, Mục II)', () {
    test('each blueprint adds up to the exam size of its licence', () {
      for (final code in licenses) {
        final config = PracticeExamConfig.forLicenseOn(code, legacyDay)!;
        final blueprint = ExamBlueprint.forConfig(config)!;
        expect(blueprint.total, config.questionCount, reason: code);
        expect(blueprint.critical, 1, reason: code);
      }
    });

    test('no group structure is invented for the 01/03/2027 exams', () {
      for (final code in licenses) {
        expect(ExamBlueprint.forConfig(PracticeExamConfig.forLicenseOn(code, newDay)!), isNull);
      }
    });

    test('every random exam of every licence has the official groups and exactly 1 critical', () {
      final bank = officialBank();
      final rng = Random(7);
      for (final code in licenses) {
        final config = PracticeExamConfig.forLicenseOn(code, legacyDay)!;
        final blueprint = ExamBlueprint.forConfig(config)!;
        for (var i = 0; i < 60; i++) {
          final exam = ExamBuilder.random(bank, config, random: rng);
          final nums = [for (final q in exam) q.number];
          expect(nums.length, config.questionCount, reason: '$code đề $i');
          expect(nums.toSet().length, nums.length, reason: '$code đề $i trùng câu');
          expect(nums.where(bank.isCritical).length, 1, reason: '$code đề $i');
          for (final entry in blueprint.perChapter.entries) {
            final inChapter = exam.where((q) => q.chapter == entry.key && !bank.isCritical(q.number));
            expect(inChapter.length, entry.value, reason: '$code đề $i chương ${entry.key}');
          }
        }
      }
    });

    test('fixed sets are repeatable, valid and all different', () {
      final bank = officialBank();
      for (final code in licenses) {
        final config = PracticeExamConfig.forLicenseOn(code, legacyDay)!;
        final blueprint = ExamBlueprint.forConfig(config)!;
        final signatures = <String>{};
        for (var set = 1; set <= ExamBuilder.setCount; set++) {
          final a = ExamBuilder.fixedSet(bank, config, set);
          final b = ExamBuilder.fixedSet(bank, config, set);
          expect([for (final q in a) q.number], [for (final q in b) q.number]);
          final nums = [for (final q in a) q.number];
          expect(nums.length, config.questionCount, reason: '$code bộ $set');
          expect(nums.toSet().length, nums.length, reason: '$code bộ $set');
          expect(nums.where(bank.isCritical).length, 1, reason: '$code bộ $set');
          for (final entry in blueprint.perChapter.entries) {
            expect(
              a.where((q) => q.chapter == entry.key && !bank.isCritical(q.number)).length,
              entry.value,
              reason: '$code bộ $set chương ${entry.key}',
            );
          }
          signatures.add(ExamBuilder.signature(nums));
        }
        expect(signatures.length, ExamBuilder.setCount, reason: '$code có hai bộ đề trùng nhau');
      }
    });

    test('fixed sets do not share a critical question', () {
      final bank = officialBank();
      final config = PracticeExamConfig.forLicenseOn('C1', legacyDay)!;
      final criticals = <int>{};
      for (var set = 1; set <= ExamBuilder.setCount; set++) {
        criticals.addAll(
          ExamBuilder.fixedSet(bank, config, set).where((q) => bank.isCritical(q.number)).map((q) => q.number),
        );
      }
      expect(criticals.length, ExamBuilder.setCount);
    });

    test('exams of the 01/03/2027 structure have the right size and exactly 1 critical question', () {
      // Công văn 2262 (bộ 600 câu): "mỗi đề sát hạch có một câu hỏi về xử lý
      // tình huống mất an toàn giao thông nghiêm trọng". Thông tư 108/2026
      // only changes the counts, so the one-critical rule carries over.
      final bank = officialBank();
      final rng = Random(3);
      for (final code in licenses) {
        final config = PracticeExamConfig.forLicenseOn(code, newDay)!;
        for (var i = 0; i < 40; i++) {
          final exam = ExamBuilder.random(bank, config, random: rng);
          expect(exam.length, config.questionCount, reason: code);
          expect({for (final q in exam) q.number}.length, config.questionCount, reason: code);
          expect(exam.where((q) => bank.isCritical(q.number)).length, 1, reason: '$code đề $i');
        }
        for (var set = 1; set <= ExamBuilder.setCount; set++) {
          final exam = ExamBuilder.fixedSet(bank, config, set);
          expect(exam.length, config.questionCount, reason: '$code bộ $set');
          expect(exam.where((q) => bank.isCritical(q.number)).length, 1, reason: '$code bộ $set');
        }
      }
    });
  });

  group('no duplicate exams', () {
    test('an exam already taken is never offered again', () {
      final bank = officialBank();
      final config = PracticeExamConfig.forLicenseOn('C1', legacyDay)!;
      final taken = <String>{};
      final rng = Random(1);
      for (var i = 0; i < 40; i++) {
        // lastSeen stays null: the learner never submits, so only `avoid` helps.
        final exam = ExamBuilder.random(bank, config, random: rng, avoid: taken);
        final sig = ExamBuilder.signature(exam.map((q) => q.number));
        expect(taken.contains(sig), isFalse, reason: 'đề $i trùng');
        taken.add(sig);
      }
    });

    test('the signature ignores question order', () {
      expect(ExamBuilder.signature([3, 1, 2]), ExamBuilder.signature([1, 2, 3]));
    });
  });

  group('exam room: one exam for the whole room, chosen by the leader', () {
    final bank = officialBank();

    List<int> numbers(List<BankQuestion> exam) => [for (final q in exam) q.number];

    test('the same room and round give every member the same exam', () {
      const a = RoomSession(roomId: 'phong-123', leaderLicense: 'C1');
      const b = RoomSession(roomId: 'phong-123', leaderLicense: 'C1');
      expect(numbers(a.questions(bank, legacyDay)!), numbers(b.questions(bank, legacyDay)!));
    });

    test('the leader\'s licence decides the exam size, not the member\'s', () {
      for (final code in licenses) {
        final session = RoomSession(roomId: 'r1', leaderLicense: code);
        final config = PracticeExamConfig.forLicenseOn(code, legacyDay)!;
        expect(session.questions(bank, legacyDay)!.length, config.questionCount, reason: code);
        expect(session.rules(legacyDay)!.config.passScore, config.passScore, reason: code);
      }
      expect(const RoomSession(roomId: 'r1', leaderLicense: 'A1').questions(bank, legacyDay), isNull);
    });

    test('different rooms get different exams', () {
      final signatures = {
        for (var i = 0; i < 30; i++)
          ExamBuilder.signature(numbers(RoomSession(roomId: 'room-$i', leaderLicense: 'C1').questions(bank, legacyDay)!)),
      };
      expect(signatures.length, 30);
    });

    test('rounds of one room never repeat an exam, and avoid earlier questions', () {
      final seenQuestions = <int>{};
      final signatures = <String>{};
      for (var round = 1; round <= RoomSession.maxRounds; round++) {
        final exam = numbers(RoomSession(roomId: 'room-x', leaderLicense: 'C1', round: round).questions(bank, legacyDay)!);
        expect(exam.length, 35);
        expect(signatures.add(ExamBuilder.signature(exam)), isTrue, reason: 'vòng $round trùng đề');
        expect(seenQuestions.intersection(exam.toSet()), isEmpty, reason: 'vòng $round lặp câu');
        seenQuestions.addAll(exam);
      }
    });

    test('a room exam has the official groups and one critical question', () {
      const session = RoomSession(roomId: 'room-y', leaderLicense: 'C');
      final exam = session.questions(bank, legacyDay)!;
      expect(exam.where((q) => bank.isCritical(q.number)).length, 1);
      expect(exam.length, 40);
    });

    test('only a member who studies the room\'s licence can join (học C không thi D)', () {
      for (final roomLicense in licenses) {
        final session = RoomSession(roomId: 'r-join', leaderLicense: roomLicense);
        for (final member in licenses) {
          final same = member == roomLicense;
          expect(session.canJoin(member), same, reason: 'phòng $roomLicense, thành viên $member');
          expect(session.joinBlockedMessage(member) == null, same, reason: '$roomLicense/$member');
        }
      }
      const room = RoomSession(roomId: 'r-join', leaderLicense: 'D');
      final message = room.joinBlockedMessage('C')!;
      expect(message.contains('hạng D'), isTrue);
      expect(message.contains('hạng C'), isTrue);
    });

    test('a room needs two to ten people to start', () {
      const room = RoomSession(roomId: 'r-size', leaderLicense: 'C');
      expect(RoomSession.minMembers, 2);
      expect(RoomSession.maxMembers, 10);
      expect(room.canStart(0), isFalse);
      expect(room.canStart(1), isFalse);
      expect(room.canStart(2), isTrue);
      expect(room.canStart(10), isTrue);
      expect(room.canStart(11), isFalse);
      expect(room.startBlockedMessage(1)!.contains('ít nhất 2 người cùng hạng C'), isTrue);
      expect(room.startBlockedMessage(11)!.contains('tối đa 10'), isTrue);
      expect(room.startBlockedMessage(2), isNull);
    });

    test('the room exam follows the 01/03/2027 structure after that day', () {
      final exam = const RoomSession(roomId: 'room-z', leaderLicense: 'D').questions(bank, newDay)!;
      expect(exam.length, 80);
      expect(exam.where((q) => bank.isCritical(q.number)).length, 1);
    });
  });
}
