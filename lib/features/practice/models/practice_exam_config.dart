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

  /// Licences covered by the app: B, C1, C, D1, D2, D.
  static const licenseCodes = <String>['B', 'C1', 'C', 'D1', 'D2', 'D'];

  /// Structure from 01/03/2027: Thông tư 108/2026/TT-BCA, Phụ lục III mục A
  /// (số câu, thời gian) and mục A.III (điểm đạt tối thiểu).
  static const supported = <PracticeExamConfig>[
    PracticeExamConfig(licenseCode: 'B', questionCount: 50, durationMinutes: 33, passScore: 45),
    PracticeExamConfig(licenseCode: 'C1', questionCount: 60, durationMinutes: 40, passScore: 54),
    PracticeExamConfig(licenseCode: 'C', questionCount: 70, durationMinutes: 47, passScore: 63),
    PracticeExamConfig(licenseCode: 'D1', questionCount: 80, durationMinutes: 53, passScore: 72),
    PracticeExamConfig(licenseCode: 'D2', questionCount: 80, durationMinutes: 53, passScore: 72),
    PracticeExamConfig(licenseCode: 'D', questionCount: 80, durationMinutes: 53, passScore: 72),
  ];

  /// Structure in force until the day before [newRulesFrom]: Thông tư
  /// 12/2025/TT-BCA, Phụ lục IV mục A (kept in force until 28/02/2027 by
  /// Thông tư 108/2026/TT-BCA).
  static const legacy = <PracticeExamConfig>[
    PracticeExamConfig(licenseCode: 'B', questionCount: 30, durationMinutes: 20, passScore: 27),
    PracticeExamConfig(licenseCode: 'C1', questionCount: 35, durationMinutes: 22, passScore: 32),
    PracticeExamConfig(licenseCode: 'C', questionCount: 40, durationMinutes: 24, passScore: 36),
    PracticeExamConfig(licenseCode: 'D1', questionCount: 45, durationMinutes: 26, passScore: 41),
    PracticeExamConfig(licenseCode: 'D2', questionCount: 45, durationMinutes: 26, passScore: 41),
    PracticeExamConfig(licenseCode: 'D', questionCount: 45, durationMinutes: 26, passScore: 41),
  ];

  /// First day the new theory-test structure ([supported]) applies.
  static final newRulesFrom = DateTime(2027, 3, 1);

  /// The structure that applies on [now]: [legacy] before [newRulesFrom],
  /// [supported] from that day on.
  static PracticeExamConfig? forLicenseOn(String code, DateTime now) {
    final table = now.isBefore(newRulesFrom) ? legacy : supported;
    for (final config in table) {
      if (config.licenseCode == code) return config;
    }
    return null;
  }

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
