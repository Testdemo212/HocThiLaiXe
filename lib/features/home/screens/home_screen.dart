import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../data/offline_bank.dart';
import '../../practice/data/study_store.dart';
import '../../practice/logic/exam_builder.dart';
import '../../practice/models/practice_exam_config.dart';
import '../../practice/screens/chapter_picker_screen.dart';
import '../../practice/screens/exam_history_screen.dart';
import '../../practice/screens/exam_launcher.dart';
import '../../practice/screens/exam_set_picker_screen.dart';
import '../../practice/screens/practice_hub_screen.dart' show ExamNote;

/// Tab 1, "Trang chủ": pick a licence class, see progress, start a mock exam
/// and jump into the most used study modes. Works fully offline.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.onOpenPractice,
    this.onOpenPersonal,
    this.bank,
    this.store,
    this.now,
  });

  /// Switches to the "Ôn luyện" tab (all study modes).
  final VoidCallback? onOpenPractice;

  /// Switches to the "Cá nhân" tab (solo competition exam, saved lessons).
  final VoidCallback? onOpenPersonal;

  /// Injectable for tests; default to the bundled bank and the shared store.
  final OfflineBank? bank;
  final StudyStore? store;
  final DateTime? now;

  static const licenses = ['B', 'C1', 'C', 'D1', 'D2', 'D'];

  Future<(OfflineBank, StudyStore)> _load() async {
    final b = bank ?? await OfflineBank.load();
    final s = store ?? StudyStore.instance ?? await StudyStore.open();
    return (b, s);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: FutureBuilder<(OfflineBank, StudyStore)>(
        future: _load(),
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
          // Static placeholder: IndexedStack keeps hidden tabs alive, so an
          // animated spinner here would keep frames scheduled forever.
          if (data == null) {
            return const Center(child: Text('Đang tải bộ câu hỏi…'));
          }
          return _HomeBody(
            bank: data.$1,
            store: data.$2,
            now: now,
            onOpenPractice: onOpenPractice,
            onOpenPersonal: onOpenPersonal,
          );
        },
      ),
    );
  }
}

class _HomeBody extends StatelessWidget {
  const _HomeBody({
    required this.bank,
    required this.store,
    required this.onOpenPractice,
    required this.onOpenPersonal,
    this.now,
  });

  final OfflineBank bank;
  final StudyStore store;
  final VoidCallback? onOpenPractice;
  final VoidCallback? onOpenPersonal;
  final DateTime? now;

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final today = now ?? DateTime.now();
        final config = PracticeExamConfig.forLicenseOn(store.license, today)!;
        final summary = store.summary(bank.questions.length);
        final session = store.session;
        final hasCritical = bank.critical.isNotEmpty;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _Header(
              onHistory: () => _push(context, ExamHistoryScreen(store: store)),
            ),
            const SizedBox(height: 14),
            _LicenseChips(
              selected: store.license,
              onSelected: (value) => store.license = value,
            ),
            const SizedBox(height: 14),
            _HeroCard(
              license: store.license,
              config: config,
              summary: summary,
              onStart: () => launchExam(
                context,
                bank: bank,
                store: store,
                questions: ExamBuilder.random(bank, config, lastSeen: store.lastSeenAt),
                config: config,
                label: 'Đề ngẫu nhiên',
              ),
            ),
            if (session != null && !session.finished) ...[
              const SizedBox(height: 12),
              _ResumeBanner(
                title: session.title,
                remaining: session.remaining,
                onTap: () => openStudySession(
                  context,
                  bank: bank,
                  store: store,
                  title: session.title,
                  numbers: session.numbers,
                  startIndex: session.index,
                  answers: session.answers,
                ),
              ),
            ],
            const SizedBox(height: 12),
            _CriticalBanner(
              countText: hasCritical ? '${bank.critical.length} câu' : 'Chưa có danh sách',
              onTap: () => openStudySession(
                context,
                bank: bank,
                store: store,
                title: 'Câu điểm liệt',
                numbers: [for (final q in bank.criticalQuestions) q.number],
                emptyMessage: 'Danh sách câu điểm liệt chưa được nạp vào ứng dụng.',
              ),
            ),
            const SizedBox(height: 20),
            const _SectionTitle('Học nhanh'),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _QuickAction(
                  icon: Icons.menu_book_rounded,
                  label: 'Học theo chương',
                  color: const Color(0xFF14B8A6),
                  onTap: () => _push(context, ChapterPickerScreen(bank: bank, store: store)),
                ),
                _QuickAction(
                  icon: Icons.traffic_rounded,
                  label: 'Các biển báo',
                  color: const Color(0xFF3B82F6),
                  onTap: () {
                    final numbers = [for (final q in bank.inChapter(5)) q.number];
                    final firstOpen =
                        numbers.indexWhere((n) => store.statOf(n).lastCorrect == null);
                    openStudySession(
                      context,
                      bank: bank,
                      store: store,
                      title: 'Các biển báo',
                      numbers: numbers,
                      startIndex: firstOpen < 0 ? 0 : firstOpen,
                    );
                  },
                ),
                _QuickAction(
                  icon: Icons.person_search_rounded,
                  label: 'Câu hay sai',
                  color: const Color(0xFF84CC16),
                  onTap: () => openStudySession(
                    context,
                    bank: bank,
                    store: store,
                    title: 'Câu bạn hay sai',
                    numbers: store.wrongNow(),
                    emptyMessage: 'Bạn chưa có câu nào đang sai. Hãy làm thêm vài câu nhé.',
                  ),
                ),
                _QuickAction(
                  icon: Icons.bookmark_rounded,
                  label: 'Câu đã lưu',
                  color: const Color(0xFFA855F7),
                  onTap: () => openStudySession(
                    context,
                    bank: bank,
                    store: store,
                    title: 'Câu đã lưu',
                    numbers: store.bookmarks(),
                    emptyMessage: 'Chưa có câu nào được lưu. Bấm biểu tượng đánh dấu khi làm bài.',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const _SectionTitle('Thi thử'),
            const SizedBox(height: 10),
            _WideAction(
              icon: Icons.fact_check_rounded,
              color: const Color(0xFFEF4444),
              title: 'Thi theo bộ đề',
              hint: '${ExamBuilder.setCount} bộ đề cố định, mỗi bộ ${config.questionCount} câu',
              onTap: () => _push(
                context,
                ExamSetPickerScreen(bank: bank, store: store, config: config),
              ),
            ),
            const SizedBox(height: 10),
            _WideAction(
              icon: Icons.emoji_events_rounded,
              color: GlassColors.warning,
              title: 'Thi đua một mình',
              hint: 'Chấm theo luật phòng thi, luyện trước khi thi cùng bạn bè',
              onTap: onOpenPersonal,
            ),
            const SizedBox(height: 10),
            _WideAction(
              icon: Icons.dashboard_customize_rounded,
              color: GlassColors.primary,
              title: 'Tất cả chế độ ôn luyện',
              hint: '8 chế độ: ngẫu nhiên, theo chương, top 50 cần chú ý…',
              onTap: onOpenPractice,
            ),
            const SizedBox(height: 18),
            ExamNote(license: store.license, now: today),
          ],
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onHistory});
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              colors: [GlassColors.primary, Color(0xFF0F4C81)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: const Icon(Icons.directions_car_filled_rounded, color: Colors.white),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'HocThiLaiXe.app',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              Text(
                'Ôn thi GPLX ô tô · Bộ 600 câu 2025',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: GlassColors.neutral, fontSize: 12.5),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Lịch sử điểm thi',
          icon: const Icon(Icons.history_rounded),
          onPressed: onHistory,
        ),
      ],
    );
  }
}

class _LicenseChips extends StatelessWidget {
  const _LicenseChips({required this.selected, required this.onSelected});
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final code in HomeScreen.licenses)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: ValueKey('license-$code'),
                label: Text('Hạng $code'),
                selected: selected == code,
                onSelected: (_) => onSelected(code),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.license,
    required this.config,
    required this.summary,
    required this.onStart,
  });

  final String license;
  final PracticeExamConfig config;
  final ProgressSummary summary;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final pct = (summary.percentDone * 100).round();
    return GlassCard(
      blur: 0,
      opacity: 0.12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 84,
                height: 84,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 84,
                      height: 84,
                      child: CircularProgressIndicator(
                        value: summary.percentDone.clamp(0.0, 1.0).toDouble(),
                        strokeWidth: 8,
                        backgroundColor: Colors.white12,
                        valueColor: const AlwaysStoppedAnimation(GlassColors.primary),
                      ),
                    ),
                    Text('$pct%', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hạng $license',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${config.questionCount} câu · ${config.durationMinutes} phút · đạt ${config.passScore}',
                      style: const TextStyle(color: GlassColors.neutral, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Đã làm ${summary.answered}/${summary.total} câu',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _Stat(color: GlassColors.success, label: 'Đúng', value: summary.correct),
              _Stat(color: GlassColors.danger, label: 'Sai', value: summary.wrong),
              _Stat(color: GlassColors.neutral, label: 'Chưa làm', value: summary.unseen),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Thi thử ngay', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.color, required this.label, required this.value});
  final Color color;
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text('$value', style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: GlassColors.neutral, fontSize: 12)),
        ],
      ),
    );
  }
}

class _ResumeBanner extends StatelessWidget {
  const _ResumeBanner({required this.title, required this.remaining, required this.onTap});
  final String title;
  final int remaining;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Banner(
      icon: Icons.play_circle_outline_rounded,
      color: GlassColors.primary,
      title: 'Tiếp tục đang làm dở',
      subtitle: '$title · còn $remaining câu',
      onTap: onTap,
    );
  }
}

class _CriticalBanner extends StatelessWidget {
  const _CriticalBanner({required this.countText, required this.onTap});
  final String countText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _Banner(
      icon: Icons.warning_amber_rounded,
      color: GlassColors.warning,
      title: 'Câu điểm liệt · $countText',
      subtitle: 'Sai một câu điểm liệt là không đạt. Ôn kỹ trước khi thi.',
      onTap: onTap,
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: GlassColors.neutral, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800));
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: color.withValues(alpha: 0.55)),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WideAction extends StatelessWidget {
  const _WideAction({
    required this.icon,
    required this.color,
    required this.title,
    required this.hint,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: color.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: GlassColors.neutral, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
