import 'package:flutter/foundation.dart';

@immutable
class PracticeExamConfig {
  const PracticeExamConfig({
    required this.licenseCode,
    required this.questionCount,
    required this.durationMinutes,
    required this.passScore,
  });

  final String licenseCode;
  final int questionCount;
  final int durationMinutes;
  final int passScore;

  static const supported = <PracticeExamConfig>[
    PracticeExamConfig(licenseCode: 'B', questionCount: 50, durationMinutes: 33, passScore: 45),
    PracticeExamConfig(licenseCode: 'C1', questionCount: 60, durationMinutes: 40, passScore: 54),
    PracticeExamConfig(licenseCode: 'C', questionCount: 70, durationMinutes: 47, passScore: 63),
    PracticeExamConfig(licenseCode: 'D1', questionCount: 80, durationMinutes: 53, passScore: 72),
    PracticeExamConfig(licenseCode: 'D2', questionCount: 80, durationMinutes: 53, passScore: 72),
    PracticeExamConfig(licenseCode: 'D', questionCount: 80, durationMinutes: 53, passScore: 72),
  ];

  static PracticeExamConfig? forLicense(String code) {
    for (final config in supported) {
      if (config.licenseCode == code) return config;
    }
    return null;
  }
}

@immutable
class ExamResult {
  const ExamResult({
    required this.totalQuestions,
    required this.correctCount,
    required this.passScore,
    required this.failedCritical,
    required this.isTimeOut,
  });

  final int totalQuestions;
  final int correctCount;
  final int passScore;
  final bool failedCritical;
  final bool isTimeOut;

  bool get isPassed => correctCount >= passScore && !failedCritical;
}

typedef ExamSubmitter = Future<ExamResult> Function({
  required String licenseCode,
  required Map<String, String> answers,
  required bool isTimeOut,
});
