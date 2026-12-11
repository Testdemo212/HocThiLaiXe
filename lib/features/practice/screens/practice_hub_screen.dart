import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../core/widgets/brand_hero.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/license_picker.dart';
import '../../../data/offline_bank.dart';
import '../data/study_store.dart';
import '../logic/exam_builder.dart';
import '../models/practice_exam_config.dart';
import 'chapter_picker_screen.dart';
import 'exam_history_screen.dart';
import 'exam_launcher.dart';
import 'exam_room_screen.dart';
import 'exam_set_picker_screen.dart';

/// The "Ôn luyện" tab: progress summary and the eight practice modes.
/// Everything here works offline.
class PracticeHubScreen extends StatefulWidget {
  const PracticeHubScreen({super.key, this.bank, this.store, this.now});

  /// Injectable for tests; defaults to the bundled bank and shared store.
  final OfflineBank? bank;
  final StudyStore? store;
  final DateTime? now;

  @override
  State<PracticeHubScreen> createState() => _PracticeHubScreenState();
}

class _PracticeHubScreenState extends State<PracticeHubScreen> {
  late final Future<(OfflineBank, StudyStore)> _ready = _init();

  Future<(OfflineBank, StudyStore)> _init() async {
    final bank = widget.bank ?? await OfflineBank.load();
    final store = widget.store ?? StudyStore.instance ?? await StudyStore.open();
    return (bank, store);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: FutureBuilder<(OfflineBank, StudyStore)>(
        future: _ready,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Không đọc được bộ câu hỏi đi kèm ứng dụng.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final data = snapshot.data;
          // Static placeholder (no spinner): IndexedStack keeps this tab alive while
          // hidden, and a looping animation there would keep frames scheduled.
          if (data == null) {
            return const Center(child: Text('Đang tải bộ câu hỏi…'));
          }
          return _HubBody(bank: data.$1, store: data.$2, now: widget.now);
        },
      ),
    );
  }
}

class _HubBody extends StatelessWidget {
  const _HubBody({required this.bank, required this.store, this.now});

  final OfflineBank bank;
  final StudyStore store;
  final DateTime? now;

  PracticeExamConfig get _config => PracticeExamConfig.forLicenseOn(store.license, now ?? DateTime.now())!;

  void _openSession(
    BuildContext context,
    String title,
    List<int> numbers, {
    String emptyMessage = 'Chưa có câu hỏi nào trong mục này.',
    int startIndex = 0,
    Map<int, int> answers = const {},
  }) =>
      openStudySession(
        context,
        bank: bank,
        store: store,
        title: title,
        numbers: numbers,
        emptyMessage: emptyMessage,
        startIndex: startIndex,
        answers: answers,
      );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final summary = store.summary(bank.questions.length);
        final config = _config;
        final session = store.session;
        final tiles = <_Tile>[
          _Tile(
            icon: Icons.shuffle_rounded,
            label: 'Đề ngẫu nhiên',
            hint: '${config.questionCount} câu · ${config.durationMinutes}\'',
            color: const Color(0xFFF59E0B),
            onTap: () => launchExam(
              context,
              bank: bank,
              store: store,
              questions: ExamBuilder.random(
                bank,
                config,
                lastSeen: store.lastSeenAt,
                timesTaken: store.timesTakenOf,
                avoid: store.examSignatures,
              ),
              config: config,
              label: 'Đề ngẫu nhiên',
            ),
          ),
          _Tile(
            icon: Icons.fact_check_outlined,
            label: 'Thi theo bộ đề',
            hint: '${ExamBuilder.setCount} bộ đề',
            color: const Color(0xFFEF4444),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ExamSetPickerScreen(bank: bank, store: store, config: config),
              ),
            ),
          ),
          _Tile(
            icon: Icons.error_outline_rounded,
            label: 'Câu sai',
            hint: '${store.wrongNow().length} câu',
            color: const Color(0xFFEF4444),
            onTap: () => _openSession(
              context,
              'Câu sai',
              store.wrongNow(),
              emptyMessage: 'Không có câu sai: lần làm gần nhất của mọi câu đều đúng.',
            ),
          ),
          _Tile(
            icon: Icons.menu_book_outlined,
            label: 'Ôn theo chương',
            hint: '6 chương',
            color: const Color(0xFF14B8A6),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ChapterPickerScreen(bank: bank, store: store),
              ),
            ),
          ),
          _Tile(
            icon: Icons.warning_amber_rounded,
            label: 'Câu điểm liệt',
            hint: bank.critical.isEmpty ? 'Chưa có danh sách' : '${bank.critical.length} câu',
            color: const Color(0xFFB45309),
            onTap: () {
              if (bank.critical.isEmpty) {
                showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Câu điểm liệt'),
                    content: const Text(
                      'Danh sách câu điểm liệt chính thức chưa được nạp vào ứng dụng. '
                      'Bộ câu hỏi gốc không đánh dấu các câu này, nên ứng dụng không tự đoán.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Đã hiểu'),
                      ),
                    ],
                  ),
                );
                return;
              }
              _openSession(context, 'Câu điểm liệt', [
                for (final q in bank.criticalQuestions) q.number,
              ]);
            },
          ),
          _Tile(
            icon: Icons.traffic_outlined,
            label: 'Học biển báo',
            hint: '${bank.inChapter(5).length} câu',
            color: const Color(0xFF3B82F6),
            onTap: () {
              final numbers = [for (final q in bank.inChapter(5)) q.number];
              final firstOpen = numbers.indexWhere((n) => store.statOf(n).lastCorrect == null);
              _openSession(
                context,
                'Học biển báo',
                numbers,
                startIndex: firstOpen < 0 ? 0 : firstOpen,
              );
            },
          ),
          _Tile(
            icon: Icons.assignment_turned_in_outlined,
            label: 'Đề thi biển báo',
            hint: '${ExamBuilder.signExamConfig.questionCount} câu · ${ExamBuilder.signExamConfig.durationMinutes}\'',
            color: const Color(0xFF6366F1),
            onTap: () => launchExam(
              context,
              bank: bank,
              store: store,
              questions: ExamBuilder.signExam(
                bank,
                lastSeen: store.lastSeenAt,
                timesTaken: store.timesTakenOf,
              ),
              config: ExamBuilder.signExamConfig,
              label: signExamLabel,
              note: 'Đề luyện riêng phần biển báo của ứng dụng (chương V), không phải cấu trúc đề sát hạch.',
            ),
          ),
          _Tile(
            icon: Icons.bookmark_border_rounded,
            label: 'Câu đã lưu',
            hint: '${store.bookmarks().length} câu',
            color: const Color(0xFFA855F7),
            onTap: () => _openSession(
              context,
              'Câu đã lưu',
              store.bookmarks(),
              emptyMessage: 'Chưa có câu nào được lưu. Bấm biểu tượng đánh dấu khi học: câu được giữ 48 giờ để ôn lại.',
            ),
          ),
        ];

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    key: const ValueKey('hub-license-picker'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: () async {
                      final code = await showLicenseSheet(context, selected: store.license, now: now ?? DateTime.now());
                      if (code != null) store.license = code;
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              'Hạng ${store.license} · ${bank.questions.length} câu',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                            ),
                          ),
                          const Icon(Icons.expand_more_rounded),
                        ],
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Lịch sử điểm thi',
                  icon: const Icon(Icons.history_rounded),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ExamHistoryScreen(store: store)),
                  ),
                ),
              ],
            ),
            _ProgressCard(summary: summary),
            if (session != null && !session.finished) ...[
              const SizedBox(height: 12),
              _ResumeCard(
                session: session,
                onTap: () => _openSession(
                  context,
                  session.title,
                  session.numbers,
                  startIndex: session.index,
                  answers: session.answers,
                ),
              ),
            ],
            const SizedBox(height: 12),
            GlassCard(
              padding: const EdgeInsets.fromLTRB(6, 14, 6, 10),
              child: LayoutBuilder(
                builder: (context, c) {
                  final perRow = c.maxWidth >= 260 ? 4 : 3;
                  final w = c.maxWidth / perRow;
                  return Wrap(
                    runSpacing: 8,
                    children: [
                      for (final t in tiles)
                        SizedBox(
                          width: w,
                          child: GlassOrbButton(
                            icon: t.icon,
                            label: t.label,
                            hint: t.hint,
                            color: t.color,
                            onTap: t.onTap,
                            size: w >= 84 ? 58 : 50,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            ExamNote(license: store.license, now: now ?? DateTime.now()),
          ],
        );
      },
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.summary});
  final ProgressSummary summary;

  @override
  Widget build(BuildContext context) {
    final pct = (summary.percentDone * 100).round();
    return GlassCard(
      blur: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights_rounded, color: GlassColors.primary),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Tiến độ ôn tập',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '${summary.answered}/${summary.total} câu',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 10,
                    child: Row(
                      children: [
                        if (summary.correct > 0)
                          Expanded(flex: summary.correct, child: Container(color: GlassColors.success)),
                        if (summary.wrong > 0)
                          Expanded(flex: summary.wrong, child: Container(color: GlassColors.danger)),
                        if (summary.unseen > 0) Expanded(flex: summary.unseen, child: Container(color: Colors.white12)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text('$pct%', style: const TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              _Legend(color: GlassColors.success, text: 'Đúng ${summary.correct}'),
              _Legend(color: GlassColors.danger, text: 'Sai ${summary.wrong}'),
              _Legend(color: GlassColors.primary, text: 'Đang làm ${summary.doing}'),
              _Legend(color: GlassColors.neutral, text: 'Chưa làm ${summary.unseen}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontSize: 13)),
      ],
    );
  }
}

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({required this.session, required this.onTap});
  final SavedSession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: GlassColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: GlassColors.primary.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              const Icon(Icons.play_circle_outline, color: GlassColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Tiếp tục đang làm dở', style: TextStyle(fontWeight: FontWeight.w700)),
                    Text(
                      '${session.title} · còn ${session.remaining} câu',
                      style: const TextStyle(color: GlassColors.neutral, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tile {
  const _Tile({
    required this.icon,
    required this.label,
    required this.hint,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final String hint;
  final Color color;
  final VoidCallback onTap;
}

/// Current exam structure, the 01/03/2027 change and the disclaimer.
class ExamNote extends StatelessWidget {
  const ExamNote({required this.license, required this.now});
  final String license;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final current = PracticeExamConfig.forLicenseOn(license, now)!;
    final next = now.isBefore(PracticeExamConfig.newRulesFrom)
        ? PracticeExamConfig.forLicenseOn(license, PracticeExamConfig.newRulesFrom)
        : null;
    return Column(
      children: [
        Text(
          'Đề hạng $license hiện hành: ${current.questionCount} câu · '
          '${current.durationMinutes} phút · đạt từ ${current.passScore} câu.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12.5),
        ),
        if (next != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Từ 01/03/2027: ${next.questionCount} câu · ${next.durationMinutes} phút · '
              'đạt từ ${next.passScore} câu. Ứng dụng tự chuyển theo ngày.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: GlassColors.neutral, fontSize: 12),
            ),
          ),
        const SizedBox(height: 10),
        LegalBasisNote(now: now),
        const SizedBox(height: 8),
        const DisclaimerNote(examDisclaimer),
      ],
    );
  }
}
