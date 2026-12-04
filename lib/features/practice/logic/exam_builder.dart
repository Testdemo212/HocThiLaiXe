import 'dart:math';

import '../../../data/offline_bank.dart';
import '../models/practice_exam_config.dart';
import 'exam_blueprint.dart';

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

  /// Stable 32-bit FNV-1a hash. `String.hashCode` is not stable between runs
  /// or platforms, so seeds for repeatable exams must not use it.
  static int stableHash(String text) {
    var h = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      h = ((h ^ unit) * 0x01000193) & 0xffffffff;
    }
    return h;
  }

  /// Identity of an exam: its question numbers, sorted, so the same set of
  /// questions in another order is still the same exam.
  static String signature(Iterable<int> numbers) => ([...numbers]..sort()).join('-');

  /// A random exam of [config.questionCount] questions.
  ///
  /// Until 28/02/2027 it follows the official group structure (Công văn
  /// 2262, see [ExamBlueprint]) with exactly one critical question whenever an
  /// official critical list is bundled. For the later structure no official
  /// group structure is verified, so questions are drawn freely and at least
  /// one critical question is included.
  ///
  /// When [lastSeen] is given (question number -> time last taken, or null if
  /// never), questions never taken come first, then the ones taken longest
  /// ago. When a group runs out of unseen questions the exam simply goes on
  /// with the oldest ones: it never fails and never starts the order over.
  /// Ties are broken at random. When the result's [signature] is in [avoid]
  /// (the same exam was taken before), the next try swaps one question for the
  /// next oldest of its group, keeping the oldest-first order.
  static List<BankQuestion> random(
    OfflineBank bank,
    PracticeExamConfig config, {
    Random? random,
    int? Function(int number)? lastSeen,
    Set<String> avoid = const {},
  }) {
    final rng = random ?? Random();
    late List<BankQuestion> picked;
    for (var attempt = 0; attempt < 30; attempt++) {
      picked = _pick(bank, config, rng, lastSeen: lastSeen, variant: attempt);
      if (!avoid.contains(signature(picked.map((q) => q.number)))) break;
    }
    return picked;
  }

  /// A fixed, repeatable set. The same [setNumber] and licence always give the
  /// same questions in the same order. Within one group the sets walk through
  /// a fixed permutation of the group, so different sets never share a
  /// question until the group has been used up.
  static List<BankQuestion> fixedSet(
    OfflineBank bank,
    PracticeExamConfig config,
    int setNumber,
  ) {
    assert(setNumber >= 1 && setNumber <= setCount);
    final blueprint = ExamBlueprint.forConfig(config);
    if (blueprint != null) {
      final picked = _fixedByBlueprint(bank, config, blueprint, setNumber);
      if (picked != null) return picked;
    }
    final seed = setNumber * 7919 + config.licenseCode.codeUnits.fold<int>(0, (a, b) => a * 31 + b);
    return _pick(bank, config, Random(seed));
  }

  /// The exam of a shared room. It depends only on [seedKey] (room id, licence
  /// and round), so every device that builds it gets the same questions.
  /// [usedInRound] maps a question to the latest earlier round that used it:
  /// unused questions come first, then those of the oldest round. Exams whose
  /// [signature] is in [avoid] are skipped.
  static List<BankQuestion> seeded(
    OfflineBank bank,
    PracticeExamConfig config,
    String seedKey, {
    Map<int, int> usedInRound = const {},
    Set<String> avoid = const {},
  }) {
    late List<BankQuestion> picked;
    for (var attempt = 0; attempt < 12; attempt++) {
      picked = _pick(
        bank,
        config,
        Random(stableHash('$seedKey#$attempt')),
        lastSeen: usedInRound.isEmpty ? null : (n) => usedInRound[n],
        variant: attempt,
      );
      if (!avoid.contains(signature(picked.map((q) => q.number)))) break;
    }
    return picked;
  }

  static List<BankQuestion> _pick(
    OfflineBank bank,
    PracticeExamConfig config,
    Random random, {
    int? Function(int number)? lastSeen,
    int variant = 0,
  }) {
    final blueprint = ExamBlueprint.forConfig(config);
    if (blueprint != null) {
      final picked = _pickByBlueprint(bank, blueprint, random, lastSeen, variant);
      if (picked != null) return picked;
    }
    return _pickFree(bank, config, random, lastSeen, variant);
  }

  /// The first [count] of [ordered], except that variant v > 0 swaps the last
  /// of them for a later one, when [poolIndex] is the pool this variant turns
  /// (pools take turns: variant 1 -> pool 0, 2 -> pool 1, …). The swap takes
  /// the next candidate in order, so the exam stays as old-first as it can.
  static List<BankQuestion> _take(
    List<BankQuestion> ordered,
    int count,
    int variant,
    int poolIndex,
    int poolCount,
  ) {
    final n = min(count, ordered.length);
    if (variant == 0 || n == 0 || (variant - 1) % poolCount != poolIndex) {
      return ordered.take(n).toList();
    }
    final step = 1 + (variant - 1) ~/ poolCount;
    final swapAt = n - 1 + step;
    if (swapAt >= ordered.length) return ordered.take(n).toList();
    return [...ordered.take(n - 1), ordered[swapAt]];
  }

  /// No verified group structure: [config.questionCount] questions drawn at
  /// random from the whole bank. Công văn 2262 still applies to the bank: every
  /// exam holds exactly one question of the 60 critical ones, so with an
  /// official critical list the exam is one critical question plus the rest
  /// from the other 540. Without a list it is a plain random draw.
  static List<BankQuestion> _pickFree(
    OfflineBank bank,
    PracticeExamConfig config,
    Random random,
    int? Function(int number)? lastSeen,
    int variant,
  ) {
    final criticals = bank.criticalQuestions;
    if (criticals.isEmpty) {
      final pool = _byRecency([...bank.questions]..shuffle(random), lastSeen);
      return _take(pool, config.questionCount, variant, 0, 1);
    }
    final critical = _take(_byRecency([...criticals]..shuffle(random), lastSeen), 1, variant, 0, 2);
    final others = _byRecency(
      [for (final q in bank.questions) if (!bank.isCritical(q.number)) q]..shuffle(random),
      lastSeen,
    );
    final rest = _take(others, config.questionCount - 1, variant, 1, 2);
    return [...critical, ...rest]..shuffle(random);
  }

  /// Pools of a blueprint: the critical list, then each chapter without its
  /// critical questions, so an exam holds exactly the critical questions the
  /// blueprint asks for. Without a bundled critical list the critical slot
  /// goes to chapter 1 (where 47 of the 60 official critical questions are).
  /// Returns null when the bank is too small for the blueprint.
  static List<(String, List<BankQuestion>, int)>? _pools(
    OfflineBank bank,
    ExamBlueprint blueprint,
  ) {
    final hasCritical = bank.criticalQuestions.isNotEmpty;
    final pools = <(String, List<BankQuestion>, int)>[];
    if (hasCritical) {
      pools.add(('critical', bank.criticalQuestions, blueprint.critical));
    }
    for (final e in blueprint.perChapter.entries) {
      final quota = e.value + (!hasCritical && e.key == 1 ? blueprint.critical : 0);
      final pool = [
        for (final q in bank.inChapter(e.key))
          if (!bank.isCritical(q.number)) q,
      ];
      pools.add(('chapter${e.key}', pool, quota));
    }
    for (final p in pools) {
      if (p.$2.length < p.$3) return null;
    }
    return pools;
  }

  static List<BankQuestion>? _pickByBlueprint(
    OfflineBank bank,
    ExamBlueprint blueprint,
    Random random,
    int? Function(int number)? lastSeen,
    int variant,
  ) {
    final pools = _pools(bank, blueprint);
    if (pools == null) return null;
    final result = <BankQuestion>[];
    for (var i = 0; i < pools.length; i++) {
      final (_, pool, quota) = pools[i];
      result.addAll(_take(_byRecency([...pool]..shuffle(random), lastSeen), quota, variant, i, pools.length));
    }
    return result..shuffle(random);
  }

  static List<BankQuestion>? _fixedByBlueprint(
    OfflineBank bank,
    PracticeExamConfig config,
    ExamBlueprint blueprint,
    int setNumber,
  ) {
    final pools = _pools(bank, blueprint);
    if (pools == null) return null;
    final result = <BankQuestion>[];
    for (final (key, pool, quota) in pools) {
      final order = [...pool]
        ..sort((a, b) => a.number.compareTo(b.number))
        ..shuffle(Random(stableHash('${config.licenseCode}|$key')));
      final start = (setNumber - 1) * quota;
      for (var i = 0; i < quota; i++) {
        result.add(order[(start + i) % order.length]);
      }
    }
    return result..shuffle(Random(stableHash('${config.licenseCode}|set$setNumber')));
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
