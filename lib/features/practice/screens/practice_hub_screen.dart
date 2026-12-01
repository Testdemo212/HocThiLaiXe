import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../data/offline_bank.dart';
import '../data/study_store.dart';
import '../logic/exam_builder.dart';
import '../models/practice_exam_config.dart';
import 'chapter_picker_screen.dart';
import 'exam_history_screen.dart';
import 'exam_launcher.dart';
import 'exam_room_screen.dart';
import 'exam_set_picker_screen.dart';
import 'study_session_screen.dart';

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

  static const _licenses = ['B', 'C1', 'C', 'D1', 'D2', 'D'];

  PracticeExamConfig get _config =>
      PracticeExamConfig.forLicenseOn(store.license, now ?? DateTime.now())!;

  void _openSession(
    BuildContext context,
    String title,
    List<int> numbers, {
    String emptyMessage = 'Chưa có câu hỏi nào trong mục này.',
    int startIndex = 0,
    Map<int, int> answers = const {},
  }) {
    if (numbers.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(emptyMessage)));
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudySessionScreen(
          title: title,
          bank: bank,
          store: store,
          numbers: numbers,
          startIndex: startIndex,
          initialAnswers: answers,
        ),
      ),
    );
  }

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
            hint: '${config.questionCount} câu · ${config.durationMinutes} phút',
            color: const Color(0xFFF59E0B),
            onTap: () => launchExam(
              context,
              bank: bank,
              store: store,
              questions: ExamBuilder.random(bank, config),
              config: config,
              label: 'Đề ngẫu nhiên',
            ),
          ),
          _Tile(
            icon: Icons.fact_check_outlined,
            label: 'Thi theo bộ đề',
            hint: '${ExamBuilder.setCount} bộ đề cố định',
            color: const Color(0xFFEF4444),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ExamSetPickerScreen(bank: bank, store: store, config: config),
              ),
            ),
          ),
          _Tile(
            icon: Icons.person_search_outlined,
            label: 'Câu bạn hay sai',
            hint: '${store.wrongNow().length} câu',
            color: const Color(0xFF84CC16),
            onTap: () => _openSession(
              context,
              'Câu bạn hay sai',
              store.wrongNow(),
              emptyMessage: 'Bạn chưa có câu nào đang sai. Hãy làm thêm vài câu nhé.',
            ),
          ),
          _Tile(
            icon: Icons.menu_book_outlined,
            label: 'Ôn theo chương',
            hint: '6 chương · ${bank.questions.length} câu',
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
            icon: Icons.bar_chart_rounded,
            label: 'Top 50 cần chú ý',
            hint: 'Câu bạn sai nhiều nhất',
            color: const Color(0xFF64748B),
            onTap: () => _openSession(
              context,
              'Top 50 cần chú ý',
              store.mostMissed(),
              emptyMessage: 'Chưa có dữ liệu. Làm vài câu rồi quay lại nhé.',
            ),
          ),
          _Tile(
            icon: Icons.traffic_outlined,
            label: 'Các biển báo',
            hint: '${bank.inChapter(5).length} câu có hình',
            color: const Color(0xFF3B82F6),
            onTap: () {
              final numbers = [for (final q in bank.inChapter(5)) q.number];
              final firstOpen = numbers.indexWhere((n) => store.statOf(n).lastCorrect == null);
              _openSession(
                context,
                'Các biển báo',
                numbers,
                startIndex: firstOpen < 0 ? 0 : firstOpen,
              );
            },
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
              emptyMessage: 'Chưa có câu nào được lưu. Bấm biểu tượng đánh dấu khi làm bài.',
            ),
          ),
        ];

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: PopupMenuButton<String>(
                    tooltip: 'Chọn hạng bằng',
                    initialValue: store.license,
                    onSelected: (v) => store.license = v,
                    itemBuilder: (_) => [
                      for (final l in _licenses)
                        PopupMenuItem(value: l, child: Text('Hạng $l')),
                    ],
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
                          const Icon(Icons.arrow_drop_down),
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
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.25,
              children: [for (final t in tiles) _TileView(tile: t)],
            ),
            const SizedBox(height: 14),
            _ExamNote(license: store.license, now: now ?? DateTime.now()),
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
                        if (summary.unseen > 0)
                          Expanded(flex: summary.unseen, child: Container(color: Colors.white12)),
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

class _TileView extends StatelessWidget {
  const _TileView({required this.tile});
  final _Tile tile;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: tile.onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            color: Colors.white.withValues(alpha: 0.07),
            border: Border.all(color: tile.color.withValues(alpha: 0.55), width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tile.color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(tile.icon, color: tile.color),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tile.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tile.hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: GlassColors.neutral, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExamNote extends StatelessWidget {
  const _ExamNote({required this.license, required this.now});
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
        const SizedBox(height: 6),
        const Text(
          examDisclaimer,
          textAlign: TextAlign.center,
          style: TextStyle(color: GlassColors.neutral, fontSize: 12),
        ),
      ],
    );
  }
}
