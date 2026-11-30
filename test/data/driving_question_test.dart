import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/data/models/driving_question.dart';

void main() {
  group('DrivingQuestion.fromMap', () {
    test('preserves the source question number, options and answer index', () {
      final question = DrivingQuestion.fromMap({
        'id': 'question-1',
        'question_number': 181,
        'chapter_number': 2,
        'prompt': 'Nội dung câu hỏi gốc',
        'options': ['Phương án A', 'Phương án B', 'Phương án C'],
        'correct_option': 1,
        'is_critical': true,
        'applicable_licenses': ['B', 'C1'],
        'image_url': null,
        'explanation': 'Giải thích gốc',
        'tip': 'Mẹo gốc',
        'law_reference_note': 'Căn cứ gốc',
      });

      expect(question.questionNumber, 181);
      expect(question.chapterNumber, 2);
      expect(question.options, ['Phương án A', 'Phương án B', 'Phương án C']);
      expect(question.correctOption, 1);
      expect(question.isCritical, isTrue);
      expect(question.applicableLicenses, ['B', 'C1']);
      expect(question.hasValidAnswer, isTrue);
    });

    test('rejects an out-of-range correct answer index', () {
      final question = DrivingQuestion.fromMap({
        'id': 'question-invalid',
        'question_number': 10,
        'chapter_number': 1,
        'prompt': 'Câu kiểm tra',
        'options': ['A', 'B'],
        'correct_option': 2,
        'is_critical': false,
        'applicable_licenses': ['B'],
      });

      expect(question.hasValidAnswer, isFalse);
    });
  });
}
