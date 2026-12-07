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
  /// Inside each group the draw goes round by round: questions taken the
  /// fewest times ([timesTaken], 0 = never) come first, so no question comes
  /// back until every question of its group has been taken as often. Inside
  /// one round the choice is random, so a second round does not replay the
  /// first round's exams in the same order. Questions of the most recent exam
  /// ([lastSeen], time last taken) go last within their round. The exam is
  /// always full: it never fails and never resets the rounds. When the
  /// result's [signature] is in [avoid] (the same exam was taken before), the
  /// next try swaps one question for another of its group.
  static List<BankQuestion> random(
    OfflineBank bank,
    PracticeExamConfig config, {
    Random? random,
    int? Function(int number)? lastSeen,
    int Function(int number)? timesTaken,
    Set<String> avoid = const {},
  }) {
    final rng = random ?? Random();
    late List<BankQuestion> picked;
    for (var attempt = 0; attempt < 30; attempt++) {
      picked = _pick(bank, config, rng, lastSeen: lastSeen, timesTaken: timesTaken, variant: attempt);
      if (!avoid.contains(signature(picked.map((q) => q.number)))) break;
    }
    return picked;
  }

  /// "Đề thi biển báo": an app practice test on chapter V (Báo hiệu đường bộ)
  /// only. It is NOT an official exam structure, so its size, time and pass
  /// mark are the app's own ([signExamConfig]). Questions taken the fewest
  /// times come first, the most recent last, random inside a round, so the
  /// whole chapter is covered before a question comes back.
  static List<BankQuestion> signExam(
    OfflineBank bank, {
    Random? random,
    int? Function(int number)? lastSeen,
    int Function(int number)? timesTaken,
  }) {
    final rng = random ?? Random();
    final pool = [...bank.inChapter(5)]..shuffle(rng);
    final count = min(signExamConfig.questionCount, pool.length);
    pool.sort((a, b) {
      final t = (timesTaken?.call(a.number) ?? 0).compareTo(timesTaken?.call(b.number) ?? 0);
      if (t != 0) return t;
      return (lastSeen?.call(a.number) ?? -1).compareTo(lastSeen?.call(b.number) ?? -1);
    });
    return pool.take(count).toList()..shuffle(rng);
  }

  /// Size, time and pass mark of [signExam]: 25 questions, 20 minutes, pass
  /// from 22 (about 90%, close to the share asked in the official exams). An
  /// app choice, not a legal figure.
  static const signExamConfig = PracticeExamConfig(
    licenseCode: 'Biển báo',
    questionCount: 25,
    durationMinutes: 20,
    passScore: 22,
  );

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
  /// [usedInRound] maps a question to the latest earlier round that used it
  /// and [usedCount] to how many earlier rounds used it: unused questions come
  /// first, then the least used at random, the previous round's last. Exams
  /// whose [signature] is in [avoid] are skipped.
  static List<BankQuestion> seeded(
    OfflineBank bank,
    PracticeExamConfig config,
    String seedKey, {
    Map<int, int> usedInRound = const {},
    Map<int, int> usedCount = const {},
    Set<String> avoid = const {},
  }) {
    late List<BankQuestion> picked;
    for (var attempt = 0; attempt < 12; attempt++) {
      picked = _pick(
        bank,
        config,
        Random(stableHash('$seedKey#$attempt')),
        lastSeen: usedInRound.isEmpty ? null : (n) => usedInRound[n],
        timesTaken: usedCount.isEmpty ? null : (n) => usedCount[n] ?? 0,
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
    int Function(int number)? timesTaken,
    int variant = 0,
  }) {
    final order = _Usage(lastSeen, timesTaken);
    final blueprint = ExamBlueprint.forConfig(config);
    if (blueprint != null) {
      final picked = _pickByBlueprint(bank, blueprint, random, order, variant);
      if (picked != null) return picked;
    }
    return _pickFree(bank, config, random, order, variant);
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
    _Usage usage,
    int variant,
  ) {
    final criticals = bank.criticalQuestions;
    if (criticals.isEmpty) {
      final pool = usage.order([...bank.questions]..shuffle(random));
      return _take(pool, config.questionCount, variant, 0, 1);
    }
    final critical = _take(usage.order([...criticals]..shuffle(random)), 1, variant, 0, 2);
    final others = usage.order(
      [
        for (final q in bank.questions)
          if (!bank.isCritical(q.number)) q
      ]..shuffle(random),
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
    _Usage usage,
    int variant,
  ) {
    final pools = _pools(bank, blueprint);
    if (pools == null) return null;
    final result = <BankQuestion>[];
    for (var i = 0; i < pools.length; i++) {
      final (_, pool, quota) = pools[i];
      result.addAll(_take(usage.order([...pool]..shuffle(random)), quota, variant, i, pools.length));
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

/// How a group of questions is ordered for a draw.
class _Usage {
  const _Usage(this.lastSeen, this.timesTaken);

  final int? Function(int number)? lastSeen;
  final int Function(int number)? timesTaken;

  int _count(int n) {
    final t = timesTaken;
    if (t != null) return t(n);
    return lastSeen?.call(n) == null ? 0 : 1;
  }

  /// Orders an already shuffled list: fewest times taken first; within the
  /// same count, questions of the most recent exam last; otherwise the
  /// shuffled position, so the order inside a round is random and does not
  /// depend on the sort being stable.
  List<BankQuestion> order(List<BankQuestion> shuffled) {
    if (lastSeen == null && timesTaken == null) return shuffled;
    int? newest;
    for (final q in shuffled) {
      final s = lastSeen?.call(q.number);
      if (s != null && (newest == null || s > newest)) newest = s;
    }
    final rank = {for (var i = 0; i < shuffled.length; i++) shuffled[i].number: i};
    int justSeen(int n) => newest != null && lastSeen?.call(n) == newest ? 1 : 0;
    return [...shuffled]..sort((a, b) {
        final byCount = _count(a.number).compareTo(_count(b.number));
        if (byCount != 0) return byCount;
        final byRecent = justSeen(a.number).compareTo(justSeen(b.number));
        if (byRecent != 0) return byRecent;
        return rank[a.number]!.compareTo(rank[b.number]!);
      });
  }
}
