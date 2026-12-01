import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/learn/models/driving_question.dart';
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
    test('parses a JSON object of options without an answer key', () {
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

    test('preserves the order of source options stored as an array', () {
      final question = Question.fromMap({
        'id': 'q-array',
        'question_number': 2,
        'chapter_number': 1,
        'prompt': 'Nội dung câu hỏi',
        'options': ['Phương án A', 'Phương án B', 'Phương án C'],
      });

      expect(question.options['A'], 'Phương án A');
      expect(question.options['B'], 'Phương án B');
      expect(question.options['C'], 'Phương án C');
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

  group('DrivingQuestion.fromMap', () {
    test('maps Supabase answer letter to the displayed option index', () {
      final question = DrivingQuestion.fromMap({
        'id': 'lesson-letter',
        'question_number': 1,
        'chapter_number': 1,
        'prompt': 'Nội dung câu hỏi gốc',
        'options': {
          'A': 'Phương án A',
          'B': 'Phương án B',
          'C': 'Phương án C',
          'D': 'Phương án D',
        },
        'correct_option': 'C',
        'is_critical': false,
      });

      expect(question.options[2], 'Phương án C');
      expect(question.correctOption, 2);
      expect(question.hasValidAnswer, isTrue);
    });

    test('preserves legacy numeric answer indexes', () {
      final question = DrivingQuestion.fromMap({
        'id': 'lesson-1',
        'question_number': 181,
        'chapter_number': 2,
        'prompt': 'Nội dung câu hỏi gốc',
        'options': ['Phương án A', 'Phương án B', 'Phương án C'],
        'correct_option': 1,
        'is_critical': true,
        'explanation': 'Giải thích gốc',
      });

      expect(question.questionNumber, 181);
      expect(question.options[1], 'Phương án B');
      expect(question.correctOption, 1);
      expect(question.isCritical, isTrue);
      expect(question.hasValidAnswer, isTrue);
    });

    test('rejects an invalid correct option index', () {
      expect(
        () => DrivingQuestion.fromMap({
          'id': 'lesson-invalid',
          'question_number': 10,
          'chapter_number': 1,
          'prompt': 'Câu kiểm tra',
          'options': ['A', 'B'],
          'correct_option': 2,
          'is_critical': false,
        }),
        throwsFormatException,
      );
    });
  });
}
