import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../core/widgets/common.dart';
import '../data/study_store.dart';
import '../models/practice_exam_config.dart';
import 'exam_room_screen.dart';
import '../../../core/layout.dart';

/// Past mock exams stored on this device.
class ExamHistoryScreen extends StatelessWidget {
  const ExamHistoryScreen({super.key, required this.store});

  final StudyStore store;

  static String _date(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa lịch sử thi?'),
        content: const Text('Toàn bộ lịch sử điểm thi trên máy này sẽ bị xóa.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (ok == true) store.clearHistory();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Lịch sử điểm thi'),
          actions: [
            IconButton(
              tooltip: 'Xóa lịch sử',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmClear(context),
            ),
          ],
        ),
        body: AnimatedBuilder(
          animation: store,
          builder: (context, _) {
            final list = store.history;
            if (list.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Bạn chưa có bài thi thử nào.\nHãy làm một đề ngẫu nhiên để bắt đầu.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: GlassColors.neutral),
                  ),
                ),
              );
            }
            final passed = list.where((r) => r.passed).length;
            return ListView(
              padding: withBottomInset(context, const EdgeInsets.fromLTRB(16, 8, 16, 24)),
              children: [
                GlassCard(
                  blur: 0,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Stat(value: '${list.length}', label: 'lần thi'),
                      _Stat(value: '$passed', label: 'lần đạt', color: GlassColors.success),
                      _Stat(
                        value: '${(passed * 100 / list.length).round()}%',
                        label: 'tỷ lệ đạt',
                        color: GlassColors.primary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final r in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            r.passed ? Icons.check_circle : Icons.cancel,
                            color: r.passed ? GlassColors.success : GlassColors.danger,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  PracticeExamConfig.licenseCodes.contains(r.license)
                                      ? '${r.label} · Hạng ${r.license}'
                                      : r.label,
                                  style: const TextStyle(fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  _date(r.at),
                                  style: const TextStyle(color: GlassColors.neutral, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${r.correct}/${r.total}',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                              ),
                              Text(
                                r.passed ? 'Đạt' : (r.failedCritical ? 'Rớt điểm liệt' : 'Chưa đạt'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: r.passed ? GlassColors.success : GlassColors.danger,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                const LegalBasisNote(),
                const SizedBox(height: 8),
                const DisclaimerNote(examDisclaimer),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.color});
  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: const TextStyle(color: GlassColors.neutral, fontSize: 12)),
      ],
    );
  }
}
