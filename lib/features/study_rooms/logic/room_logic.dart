import 'package:flutter/foundation.dart';

import '../../practice/models/practice_exam_config.dart';

/// Label stored in the exam history for "Thi đua một mình", so these exams can
/// be told apart from practice exams ("Đề ngẫu nhiên", "Bộ đề N").
const roomExamLabel = 'Thi đua một mình';

/// Scoring rules of a competition room. The exam structure is never hard-coded
/// here: it comes from [PracticeExamConfig], which switches by date (old
/// structure until 28/02/2027, Thông tư 108/2026/TT-BCA from 01/03/2027).
///
/// Playing alone uses exactly these rules, so a learner can rehearse before
/// joining friends online. Daily limit and the lock after a score under 50%
/// belong to online rooms and are enforced on the server (see
/// docs/ONLINE_EXAM_DESIGN.md), not on the device.
@immutable
class RoomRules {
  const RoomRules({required this.config});

  final PracticeExamConfig config;

  static RoomRules? forLicenseOn(String code, DateTime now) {
    final config = PracticeExamConfig.forLicenseOn(code, now);
    return config == null ? null : RoomRules(config: config);
  }

  /// Half of the questions, rounded up. Scoring below it is "dưới ngưỡng".
  int get halfThreshold => (config.questionCount / 2).ceil();

  bool isBelowHalf(int correct) => correct < halfThreshold;
}
