import 'dart:math';

import '../../../data/offline_bank.dart';
import '../models/practice_exam_config.dart';

/// Result of grading a mock exam on the device.
class LocalGrade {
  const LocalGrade({
    required this.total,
    required this.correct,
    required this.passScore,
    required this.failedCritical,
    required this.wrong,
    required this.unanswered,
  });

  final int total;
  final int correct;
  final int passScore;
  final bool failedCritical;

  /// Question numbers answered wrongly.
  final List<int> wrong;

  /// Question numbers left blank (counted as wrong).
  final List<int> unanswered;

  bool get passed => correct >= passScore && !failedCritical;
}

class ExamBuilder {
  ExamBuilder._();

  /// Number of fixed practice sets offered per licence in "Thi theo bộ đề".
  static const setCount = 20;

  /// A random exam of [config.questionCount] questions. If an official
  /// critical list is bundled, at least one critical question is included.
  ///
  /// When [lastSeen] is given (question number -> time last answered, or null
  /// if never), questions never answered come first, then the ones answered
  /// longest ago, so consecutive exams do not repeat the same questions until
  /// the whole bank has been used. Ties are broken at random.
  static List<BankQuestion> random(
    OfflineBank bank,
    PracticeExamConfig config, {
    Random? random,
    int? Function(int number)? lastSeen,
  }) =>
      _pick(bank, config, random ?? Random(), lastSeen: lastSeen);

  /// A fixed, repeatable set. The same [setNumber] and licence always give the
  /// same questions in the same order.
  static List<BankQuestion> fixedSet(
    OfflineBank bank,
    PracticeExamConfig config,
    int setNumber,
  ) {
    assert(setNumber >= 1 && setNumber <= setCount);
    final seed = setNumber * 7919 + config.licenseCode.codeUnits.fold<int>(0, (a, b) => a * 31 + b);
    return _pick(bank, config, Random(seed));
  }

  static List<BankQuestion> _pick(
    OfflineBank bank,
    PracticeExamConfig config,
    Random random, {
    int? Function(int number)? lastSeen,
  }) {
    final pool = _byRecency([...bank.questions]..shuffle(random), lastSeen);
    final count = min(config.questionCount, pool.length);
    final picked = pool.take(count).toList();
    final criticals = bank.criticalQuestions;
    if (criticals.isNotEmpty && !picked.any((q) => bank.isCritical(q.number))) {
      final extra = lastSeen == null
          ? criticals[random.nextInt(criticals.length)]
          : _byRecency([...criticals]..shuffle(random), lastSeen).first;
      picked[random.nextInt(picked.length)] = extra;
    }
    return picked;
  }

  /// Orders an already shuffled [shuffled] list: never answered first, then
  /// oldest answer first. The shuffled position breaks ties, so the result is
  /// random within a group and does not depend on the sort being stable.
  static List<BankQuestion> _byRecency(
    List<BankQuestion> shuffled,
    int? Function(int number)? lastSeen,
  ) {
    if (lastSeen == null) return shuffled;
    final rank = {for (var i = 0; i < shuffled.length; i++) shuffled[i].number: i};
    return [...shuffled]..sort((a, b) {
        final byTime = (lastSeen(a.number) ?? -1).compareTo(lastSeen(b.number) ?? -1);
        return byTime != 0 ? byTime : rank[a.number]!.compareTo(rank[b.number]!);
      });
  }

  /// Grades [answers] (question number -> chosen option index) on the device.
  static LocalGrade grade(
    OfflineBank bank,
    PracticeExamConfig config,
    List<BankQuestion> questions,
    Map<int, int> answers,
  ) {
    var correct = 0;
    var failedCritical = false;
    final wrong = <int>[];
    final unanswered = <int>[];
    for (final q in questions) {
      final chosen = answers[q.number];
      if (chosen == null) {
        unanswered.add(q.number);
        if (bank.isCritical(q.number)) failedCritical = true;
      } else if (chosen == q.answer) {
        correct++;
      } else {
        wrong.add(q.number);
        if (bank.isCritical(q.number)) failedCritical = true;
      }
    }
    return LocalGrade(
      total: questions.length,
      correct: correct,
      passScore: config.passScore,
      failedCritical: failedCritical,
      wrong: wrong,
      unanswered: unanswered,
    );
  }
}
