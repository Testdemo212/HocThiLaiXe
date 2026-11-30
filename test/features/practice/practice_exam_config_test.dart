import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/practice/models/practice_exam_config.dart';
import 'package:hocthilaixe_app/features/practice/models/question.dart';

void main() {
  group('PracticeExamConfig', () {
    test('matches the documented exam structures', () {
      expect(PracticeExamConfig.forLicense('B')?.questionCount, 50);
      expect(PracticeExamConfig.forLicense('B')?.durationMinutes, 33);
      expect(PracticeExamConfig.forLicense('B')?.passScore, 45);

      expect(PracticeExamConfig.forLicense('C1')?.questionCount, 60);
      expect(PracticeExamConfig.forLicense('C1')?.durationMinutes, 40);
      expect(PracticeExamConfig.forLicense('C1')?.passScore, 54);

      expect(PracticeExamConfig.forLicense('C')?.questionCount, 70);
      expect(PracticeExamConfig.forLicense('C')?.durationMinutes, 47);
      expect(PracticeExamConfig.forLicense('C')?.passScore, 63);

      for (final code in ['D1', 'D2', 'D']) {
        expect(PracticeExamConfig.forLicense(code)?.questionCount, 80);
        expect(PracticeExamConfig.forLicense(code)?.durationMinutes, 53);
        expect(PracticeExamConfig.forLicense(code)?.passScore, 72);
      }
    });

    test('does not accept unsupported license codes', () {
      expect(PracticeExamConfig.forLicense('A'), isNull);
    });
  });

  group('Question.fromMap', () {
    test('parses a structurally valid question without an answer key', () {
      final question = Question.fromMap({
        'id': 'q-1',
        'question_number': 1,
        'chapter_number': 1,
        'prompt': 'Nội dung câu hỏi',
        'options': {'A': 'Phương án A', 'B': 'Phương án B'},
        'is_critical': false,
      });

      expect(question.number, 1);
      expect(question.chapterNumber, 1);
      expect(question.options.keys, containsAll(['A', 'B']));
      expect(question.isCritical, isFalse);
    });

    test('rejects malformed question records', () {
      expect(
        () => Question.fromMap({
          'id': 'q-1',
          'question_number': '1',
          'chapter_number': 1,
          'prompt': 'Nội dung',
          'options': {'A': 'A', 'B': 'B'},
        }),
        throwsFormatException,
      );
    });
  });
}
