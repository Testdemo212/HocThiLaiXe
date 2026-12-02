import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../data/offline_bank.dart';
import '../data/study_store.dart';
import 'study_session_screen.dart';
import '../../../core/layout.dart';

/// "Ôn theo chương": pick one of the six chapters and practise it in order,
/// resuming at the first question not answered yet.
class ChapterPickerScreen extends StatelessWidget {
  const ChapterPickerScreen({super.key, required this.bank, required this.store});

  final OfflineBank bank;
  final StudyStore store;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
      child: Scaffold(
        appBar: AppBar(title: const Text('Ôn theo chương')),
        body: AnimatedBuilder(
          animation: store,
          builder: (context, _) => ListView(
            padding: withBottomInset(context, const EdgeInsets.fromLTRB(16, 8, 16, 24)),
            children: [
              for (final chapter in OfflineBank.chapterNames.keys)
                _row(context, chapter),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, int chapter) {
    final questions = bank.inChapter(chapter);
    final numbers = [for (final q in questions) q.number];
    final p = store.chapterProgress(numbers);
    final firstOpen = numbers.indexWhere((n) => store.statOf(n).lastCorrect == null);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => StudySessionScreen(
                title: 'Chương ${_roman(chapter)}',
                bank: bank,
                store: store,
                numbers: numbers,
                startIndex: firstOpen < 0 ? 0 : firstOpen,
              ),
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white24),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: GlassColors.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _roman(chapter),
                    style: const TextStyle(
                      color: GlassColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        OfflineBank.chapterShortNames[chapter]!,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${p.total} câu · đúng ${p.correct} · sai ${p.wrong}',
                        style: const TextStyle(color: GlassColors.neutral, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      _SegmentBar(correct: p.correct, wrong: p.wrong, total: p.total),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _roman(int n) => const ['', 'I', 'II', 'III', 'IV', 'V', 'VI'][n];
}

class _SegmentBar extends StatelessWidget {
  const _SegmentBar({required this.correct, required this.wrong, required this.total});
  final int correct;
  final int wrong;
  final int total;

  @override
  Widget build(BuildContext context) {
    final rest = total - correct - wrong;
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: SizedBox(
        height: 6,
        child: Row(
          children: [
            if (correct > 0) Expanded(flex: correct, child: Container(color: GlassColors.success)),
            if (wrong > 0) Expanded(flex: wrong, child: Container(color: GlassColors.danger)),
            if (rest > 0) Expanded(flex: rest, child: Container(color: Colors.white12)),
          ],
        ),
      ),
    );
  }
}
