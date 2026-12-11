import 'package:flutter/foundation.dart';

import '../../../data/offline_bank.dart';
import '../../practice/logic/exam_builder.dart';
import '../../practice/models/practice_exam_config.dart';

/// Label stored in the exam history for "Thi đua một mình", so these exams can
/// be told apart from practice exams ("Đề ngẫu nhiên", "Bộ đề N").
const roomExamLabel = 'Thi đua một mình';

/// Scoring rules of a competition room. The exam structure is never hard-coded
/// here: it comes from [PracticeExamConfig], which switches by date (old
/// structure until 28/02/2027, Thông tư 108/2026/TT-BCA from 01/03/2027).
///
/// Playing alone uses exactly these rules, so a learner can rehearse before
/// joining friends online. The daily limit of 5 rooms belongs to online rooms
/// and is enforced by the server rules (firestore.rules). The lock after a
/// score under 50% is kept on the phone (StudyStore.roomLocked): the free plan
/// has no server code to grade exams, and friend rooms are for practice, not
/// for an official ranking.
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

/// One exam room: everybody in it takes the SAME exam, chosen by the room
/// leader's licence ("Trưởng phòng chọn bộ đề tương ứng bằng cấp đang học").
///
/// The exam is derived from [roomId], the leader's licence and the [round], so
/// every device builds identical questions and two rounds of one room never
/// repeat the same exam. Everybody in a room studies the same licence as the
/// leader: "học C thi D" is not allowed, so a member of another licence cannot
/// join (see [canJoin]). The server stays the authority for online rooms
/// (firestore.rules); this is the shared, testable rule it and the
/// app both follow.
@immutable
class RoomSession {
  const RoomSession({required this.roomId, required this.leaderLicense, this.round = 1})
      : assert(round >= 1 && round <= maxRounds);

  /// Rounds a room can play (one exam per round).
  static const maxRounds = 5;

  /// A room needs at least two people to start (the leader and one more), and
  /// holds at most ten.
  static const minMembers = 2;
  static const maxMembers = 10;

  final String roomId;

  /// Licence the leader is studying, e.g. 'C1' or 'D'.
  final String leaderLicense;
  final int round;

  RoomRules? rules(DateTime now) => RoomRules.forLicenseOn(leaderLicense, now);

  /// A member may join only when the licence they study is the room's licence.
  /// D1, D2 and D share one exam structure but are still different licences.
  bool canJoin(String memberLicense) => memberLicense == leaderLicense;

  /// Message to show when [canJoin] is false, or null when joining is allowed.
  String? joinBlockedMessage(String memberLicense) => canJoin(memberLicense)
      ? null
      : 'Phòng này thi hạng $leaderLicense, còn bạn đang ôn hạng $memberLicense. '
          'Đổi hạng đang ôn sang $leaderLicense để vào phòng.';

  /// Whether the leader may start the exam with [memberCount] people inside
  /// (the leader counts). Fewer than [minMembers] is a solo practice, not a room.
  bool canStart(int memberCount) => memberCount >= minMembers && memberCount <= maxMembers;

  /// Message to show when [canStart] is false, or null when starting is allowed.
  String? startBlockedMessage(int memberCount) => memberCount < minMembers
      ? 'Cần ít nhất $minMembers người cùng hạng $leaderLicense để bắt đầu. '
          'Mời thêm bạn vào phòng bằng mã phòng.'
      : memberCount > maxMembers
          ? 'Phòng chỉ nhận tối đa $maxMembers người.'
          : null;

  /// The exam of [round], or null for an unknown licence. Earlier rounds are
  /// rebuilt first so this round avoids their questions and their exams; once
  /// unused questions run out it takes the least used ones at random.
  List<BankQuestion>? questions(OfflineBank bank, DateTime now) {
    final config = rules(now)?.config;
    if (config == null) return null;
    final usedInRound = <int, int>{};
    final usedCount = <int, int>{};
    final usedExams = <String>{};
    late List<BankQuestion> exam;
    for (var r = 1; r <= round; r++) {
      exam = ExamBuilder.seeded(
        bank,
        config,
        '$roomId|${config.licenseCode}|$r',
        usedInRound: usedInRound,
        usedCount: usedCount,
        avoid: usedExams,
      );
      for (final q in exam) {
        usedInRound[q.number] = r;
        usedCount[q.number] = (usedCount[q.number] ?? 0) + 1;
      }
      usedExams.add(ExamBuilder.signature(exam.map((q) => q.number)));
    }
    return exam;
  }
}

/// One member's submitted result in an online room.
@immutable
class RoomResult {
  const RoomResult({
    required this.uid,
    required this.correct,
    required this.failedCritical,
    required this.seconds,
  });

  final String uid;
  final int correct;
  final bool failedCritical;
  final int seconds;

  bool passed(int passScore) => correct >= passScore && !failedCritical;
}

/// Ranking of a room: those who passed (enough correct answers and no failed
/// critical question) first, then more correct answers, then the faster one.
/// Equal standing, score and time share a place. Returns (place, result) pairs.
List<(int, RoomResult)> rankResults(Iterable<RoomResult> results, {required int passScore}) {
  final sorted = [...results]..sort((a, b) {
      final byPass = (b.passed(passScore) ? 1 : 0).compareTo(a.passed(passScore) ? 1 : 0);
      if (byPass != 0) return byPass;
      final byScore = b.correct.compareTo(a.correct);
      if (byScore != 0) return byScore;
      final byTime = a.seconds.compareTo(b.seconds);
      return byTime != 0 ? byTime : a.uid.compareTo(b.uid);
    });
  final ranked = <(int, RoomResult)>[];
  for (var i = 0; i < sorted.length; i++) {
    final r = sorted[i];
    final prev = i > 0 ? sorted[i - 1] : null;
    final sameAsPrevious = prev != null &&
        prev.passed(passScore) == r.passed(passScore) &&
        prev.correct == r.correct &&
        prev.seconds == r.seconds;
    ranked.add((sameAsPrevious ? ranked[i - 1].$1 : i + 1, r));
  }
  return ranked;
}
