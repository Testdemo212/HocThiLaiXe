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
  static List<BankQuestion> random(
    OfflineBank bank,
    PracticeExamConfig config, {
    Random? random,
  }) =>
      _pick(bank, config, random ?? Random());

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
    Random random,
  ) {
    final pool = [...bank.questions]..shuffle(random);
    final count = min(config.questionCount, pool.length);
    final picked = pool.take(count).toList();
    final criticals = bank.criticalQuestions;
    if (criticals.isNotEmpty && !picked.any((q) => bank.isCritical(q.number))) {
      final extra = criticals[random.nextInt(criticals.length)];
      picked[random.nextInt(picked.length)] = extra;
    }
    return picked;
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
