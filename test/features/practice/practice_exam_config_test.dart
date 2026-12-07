import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/practice/models/practice_exam_config.dart';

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
}
