import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/practice/models/practice_exam_config.dart';
import 'package:hocthilaixe_app/features/study_rooms/logic/room_logic.dart';

void main() {
  group('RoomRules', () {
    test('follow the exam structure of the day, not a fixed table', () {
      final before = RoomRules.forLicenseOn('C1', DateTime(2026, 12, 2))!;
      expect(before.config.questionCount, 35);
      expect(before.halfThreshold, 18);
      final after = RoomRules.forLicenseOn('C1', DateTime(2027, 3, 1))!;
      expect(after.config.questionCount, 60);
      expect(after.halfThreshold, 30);
      expect(RoomRules.forLicenseOn('D', DateTime(2027, 3, 1))!.halfThreshold, 40);
      expect(RoomRules.forLicenseOn('A', DateTime(2026, 12, 2)), isNull);
      expect(RoomRules.forLicenseOn('B', DateTime(2026, 12, 2))!.halfThreshold, 15);
      expect(RoomRules.forLicenseOn('B', DateTime(2027, 3, 1))!.halfThreshold, 25);
    });

    test('half threshold rounds up and flags scores below it', () {
      const odd = PracticeExamConfig(
        licenseCode: 'X',
        questionCount: 35,
        durationMinutes: 22,
        passScore: 32,
      );
      const rules = RoomRules(config: odd);
      expect(rules.halfThreshold, 18);
      expect(rules.isBelowHalf(17), isTrue);
      expect(rules.isBelowHalf(18), isFalse);
    });
  });
}
