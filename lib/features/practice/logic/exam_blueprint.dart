import '../models/practice_exam_config.dart';

/// How many questions of each group one exam must contain.
///
/// Source: Công văn 2262/CSGT-P5 (Cục CSGT), Mục II "Cấu trúc bộ đề dùng để
/// sát hạch", which applies to the theory test until 28/02/2027. Groups are the
/// six chapters of the 600-question bank plus exactly one question about a
/// "tình huống mất an toàn giao thông nghiêm trọng" (the critical, "điểm liệt"
/// question), which is drawn from the official list of 60.
///
/// There is NO verified group structure for the exams from 01/03/2027
/// (50/60/70/80 questions), so [forConfig] returns null for them and the
/// builder keeps its generic selection. Do not invent numbers for that era.
class ExamBlueprint {
  const ExamBlueprint({required this.critical, required this.perChapter});

  /// Questions drawn from the critical list (one per official exam).
  final int critical;

  /// Questions per bank chapter (1..6), never critical ones.
  final Map<int, int> perChapter;

  int get total => critical + perChapter.values.fold(0, (a, b) => a + b);

  // chapter: 1 quy định chung + quy tắc, 2 văn hóa/đạo đức/PCCC,
  //          3 kỹ thuật lái xe, 4 cấu tạo + sửa chữa, 5 báo hiệu, 6 sa hình.
  // Công văn 2262/CSGT-P5: hạng B 30 câu = 8 | 1 điểm liệt | 1 | 1 | 1 | 9 | 9.
  static const _b = ExamBlueprint(
    critical: 1,
    perChapter: {1: 8, 2: 1, 3: 1, 4: 1, 5: 9, 6: 9},
  );
  static const _c1 = ExamBlueprint(
    critical: 1,
    perChapter: {1: 10, 2: 1, 3: 2, 4: 1, 5: 10, 6: 10},
  );
  static const _c = ExamBlueprint(
    critical: 1,
    perChapter: {1: 10, 2: 1, 3: 2, 4: 1, 5: 14, 6: 11},
  );
  static const _d = ExamBlueprint(
    critical: 1,
    perChapter: {1: 10, 2: 1, 3: 2, 4: 1, 5: 16, 6: 14},
  );

  static const _byLicense = <String, ExamBlueprint>{
    'B': _b,
    'C1': _c1,
    'C': _c,
    'D1': _d,
    'D2': _d,
    'D': _d,
  };

  /// The group structure for [config], or null when none is verified (every
  /// exam of the 01/03/2027 structure, unknown licences).
  static ExamBlueprint? forConfig(PracticeExamConfig config) {
    final blueprint = _byLicense[config.licenseCode];
    if (blueprint == null) return null;
    final isLegacy = PracticeExamConfig.legacy.any(
      (l) => l.licenseCode == config.licenseCode && l.questionCount == config.questionCount,
    );
    return isLegacy && blueprint.total == config.questionCount ? blueprint : null;
  }
}
