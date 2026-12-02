import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../data/offline_bank.dart';
import '../data/study_store.dart';
import '../logic/exam_builder.dart';
import '../models/practice_exam_config.dart';
import 'exam_launcher.dart';
import '../../../core/layout.dart';

/// "Thi theo bộ đề": fixed practice sets that always contain the same
/// questions, so the learner can retry a set and compare scores.
class ExamSetPickerScreen extends StatelessWidget {
  const ExamSetPickerScreen({
    super.key,
    required this.bank,
    required this.store,
    required this.config,
  });

  final OfflineBank bank;
  final StudyStore store;
  final PracticeExamConfig config;

  ExamRecord? _bestOf(int setNumber) {
    ExamRecord? best;
    for (final r in store.history) {
      if (r.setNumber != setNumber || r.license != config.licenseCode) continue;
      if (best == null || r.correct > best.correct) best = r;
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
      child: Scaffold(
        appBar: AppBar(title: Text('Bộ đề hạng ${config.licenseCode}')),
        body: AnimatedBuilder(
          animation: store,
          builder: (context, _) => ListView(
            padding: withBottomInset(context, const EdgeInsets.fromLTRB(16, 8, 16, 24)),
            children: [
              Text(
                '${config.questionCount} câu · ${config.durationMinutes} phút · '
                'đạt từ ${config.passScore} câu',
                style: const TextStyle(color: GlassColors.neutral),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.9,
                children: [
                  for (var n = 1; n <= ExamBuilder.setCount; n++) _tile(context, n),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, int n) {
    final best = _bestOf(n);
    final passed = best?.passed ?? false;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => launchExam(
          context,
          bank: bank,
          store: store,
          questions: ExamBuilder.fixedSet(bank, config, n),
          config: config,
          label: 'Bộ đề $n',
          setNumber: n,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: best == null
                  ? Colors.white24
                  : (passed ? GlassColors.success : GlassColors.danger).withValues(alpha: 0.7),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Bộ đề $n', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                best == null
                    ? 'Chưa làm'
                    : 'Tốt nhất ${best.correct}/${best.total} · ${passed ? 'Đạt' : 'Chưa đạt'}',
                style: TextStyle(
                  fontSize: 12,
                  color: best == null
                      ? GlassColors.neutral
                      : (passed ? GlassColors.success : GlassColors.danger),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
