import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../practice/models/practice_exam_config.dart';

/// Label stored in the exam history for games played in a room, so they can be
/// told apart from practice exams ("Đề ngẫu nhiên", "Bộ đề N").
const roomExamLabel = 'Phòng thi đua';

/// Rules of a practice room. The exam structure is never hard-coded here: it
/// comes from [PracticeExamConfig], which switches by date (old structure until
/// 28/02/2027, Thông tư 108/2026/TT-BCA from 01/03/2027).
@immutable
class RoomRules {
  const RoomRules({required this.config, this.dailyLimit = defaultDailyLimit});

  static const defaultDailyLimit = 5;

  final PracticeExamConfig config;
  final int dailyLimit;

  static RoomRules? forLicenseOn(String code, DateTime now) {
    final config = PracticeExamConfig.forLicenseOn(code, now);
    return config == null ? null : RoomRules(config: config);
  }

  /// Half of the questions, rounded up. Scoring below it is "dưới ngưỡng".
  int get halfThreshold => (config.questionCount / 2).ceil();

  bool isBelowHalf(int correct) => correct < halfThreshold;
}

/// One row of a room's ranking.
@immutable
class RoomPlayer {
  const RoomPlayer({
    required this.name,
    required this.correct,
    required this.seconds,
    required this.passed,
    this.isYou = false,
  });

  final String name;
  final int correct;
  final int seconds;
  final bool passed;
  final bool isYou;
}

@immutable
class BotProfile {
  const BotProfile(this.name, this.accuracy, this.pace);

  final String name;

  /// Chance of answering each question correctly.
  final double accuracy;

  /// Share of the exam time the bot uses, about.
  final double pace;
}

const roomBots = <BotProfile>[
  BotProfile('Bot Minh', 0.93, 0.55),
  BotProfile('Bot Lan', 0.85, 0.75),
  BotProfile('Bot Hùng', 0.72, 0.90),
];

/// Simulated opponents for one exam of the given [config]. Pass a seeded
/// [random] for a repeatable result.
List<RoomPlayer> simulateBots(
  PracticeExamConfig config,
  Random random, {
  List<BotProfile> bots = roomBots,
}) {
  return [
    for (final bot in bots)
      () {
        var correct = 0;
        for (var i = 0; i < config.questionCount; i++) {
          if (random.nextDouble() < bot.accuracy) correct++;
        }
        final seconds =
            (config.durationMinutes * 60 * bot.pace * (0.9 + 0.2 * random.nextDouble())).round();
        return RoomPlayer(
          name: bot.name,
          correct: correct,
          seconds: seconds,
          passed: correct >= config.passScore,
        );
      }(),
  ];
}

/// Highest score first; on equal scores the shorter time wins; still equal,
/// the learner is listed ahead of the bots.
List<RoomPlayer> rankPlayers(List<RoomPlayer> players) {
  final list = [...players];
  list.sort((a, b) {
    final byScore = b.correct.compareTo(a.correct);
    if (byScore != 0) return byScore;
    final byTime = a.seconds.compareTo(b.seconds);
    if (byTime != 0) return byTime;
    if (a.isYou != b.isYou) return a.isYou ? -1 : 1;
    return a.name.compareTo(b.name);
  });
  return list;
}

/// The best ranked player who passed, or null when nobody passed.
RoomPlayer? roomWinner(List<RoomPlayer> ranked) {
  for (final p in ranked) {
    if (p.passed) return p;
  }
  return null;
}
