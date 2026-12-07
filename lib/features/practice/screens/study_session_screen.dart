import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../data/offline_bank.dart';
import '../data/study_store.dart';
import '../widgets/question_panel.dart';
import '../../profile/screens/lesson_screen.dart';

/// Practice with instant feedback. Used by every study mode: chapters, wrong
/// questions, signs, critical questions, bookmarks and so on.
class StudySessionScreen extends StatefulWidget {
  const StudySessionScreen({
    super.key,
    required this.title,
    required this.bank,
    required this.store,
    required this.numbers,
    this.startIndex = 0,
    this.initialAnswers = const {},
  });

  final String title;
  final OfflineBank bank;
  final StudyStore store;
  final List<int> numbers;
  final int startIndex;
  final Map<int, int> initialAnswers;

  @override
  State<StudySessionScreen> createState() => _StudySessionScreenState();
}

class _StudySessionScreenState extends State<StudySessionScreen> {
  late final List<BankQuestion> _questions;
  late final Map<int, int> _answers;
  late int _index;

  @override
  void initState() {
    super.initState();
    _questions = [
      for (final n in widget.numbers)
        if (widget.bank.byNumber(n) != null) widget.bank.byNumber(n)!,
    ];
    _answers = Map.of(widget.initialAnswers);
    _index = _questions.isEmpty ? 0 : widget.startIndex.clamp(0, _questions.length - 1);
  }

  BankQuestion get _current => _questions[_index];
  int? get _selected => _answers[_current.number];
  bool get _allAnswered => _questions.every((q) => _answers.containsKey(q.number));

  void _persist() {
    widget.store.saveSession(
      _allAnswered
          ? null
          : SavedSession(
              title: widget.title,
              numbers: [for (final q in _questions) q.number],
              index: _index,
              answers: Map.of(_answers),
            ),
    );
  }

  void _choose(int option) {
    if (_selected != null) return;
    final q = _current;
    setState(() => _answers[q.number] = option);
    widget.store.record(q.number, correct: option == q.answer);
    _persist();
  }

  void _go(int delta) {
    final next = _index + delta;
    if (next < 0 || next >= _questions.length) return;
    setState(() => _index = next);
    _persist();
  }

  Future<void> _finish() async {
    final correct = _questions.where((q) => _answers[q.number] == q.answer).length;
    // Questions answered wrong AND questions skipped both need another try:
    // a skipped question is not learned yet. Counting only the wrong ones made
    // "Đúng 4/30" sit next to "Làm lại 19 câu sai", with 7 skipped questions
    // silently dropped.
    final wrongCount = _questions
        .where((q) => _answers.containsKey(q.number) && _answers[q.number] != q.answer)
        .length;
    final skippedCount = _questions.where((q) => !_answers.containsKey(q.number)).length;
    final wrong = [
      for (final q in _questions)
        if (_answers[q.number] != q.answer) q.number,
    ];
    widget.store.saveSession(null);
    final retry = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hoàn thành'),
        content: Text(
          'Đúng $correct/${_questions.length} câu'
          '${wrongCount > 0 ? ' · sai $wrongCount' : ''}'
          '${skippedCount > 0 ? ' · bỏ qua $skippedCount' : ''}.'
          '${wrong.isEmpty ? '\nKhông có câu sai nào, làm tốt lắm!' : ''}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Đóng'),
          ),
          if (wrong.isNotEmpty)
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(skippedCount > 0 ? 'Làm lại ${wrong.length} câu sai, bỏ qua' : 'Làm lại ${wrong.length} câu sai'),
            ),
        ],
      ),
    );
    if (!mounted) return;
    if (retry == true) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => StudySessionScreen(
            title: 'Làm lại câu sai',
            bank: widget.bank,
            store: widget.store,
            numbers: wrong,
          ),
        ),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_questions.isEmpty) {
      return Container(
        decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
        child: Scaffold(
          appBar: AppBar(title: Text(widget.title)),
          body: const Center(child: Text('Chưa có câu hỏi nào.')),
        ),
      );
    }
    final q = _current;
    final isLast = _index == _questions.length - 1;
    return Container(
      decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            children: [
              Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              Text(
                'Câu ${_index + 1}/${_questions.length}',
                style: const TextStyle(fontSize: 12, color: GlassColors.neutral),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Thêm vào bài học của tôi',
              icon: const Icon(Icons.playlist_add_rounded),
              onPressed: () => showAddToLessonSheet(context, store: widget.store, number: q.number),
            ),
            AnimatedBuilder(
              animation: widget.store,
              builder: (context, _) {
                final saved = widget.store.isBookmarked(q.number);
                final until = widget.store.savedUntilOf(q.number);
                return IconButton(
                  tooltip: saved
                      ? (until == null ? 'Bỏ lưu câu này' : 'Đã lưu đến ${_hhmm(until)}. Bấm để bỏ lưu')
                      : 'Lưu câu này 48 giờ',
                  icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
                  color: saved ? GlassColors.warning : null,
                  onPressed: () {
                    widget.store.toggleBookmark(q.number);
                    final nowSaved = widget.store.isBookmarked(q.number);
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(
                        duration: const Duration(seconds: 2),
                        content: Text(nowSaved
                            ? 'Đã lưu câu ${q.number}, giữ 48 giờ trong mục Câu đã lưu.'
                            : 'Đã bỏ lưu câu ${q.number}.'),
                      ));
                  },
                );
              },
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(
              value: (_index + 1) / _questions.length,
              minHeight: 4,
              backgroundColor: Colors.white12,
              color: GlassColors.primary,
            ),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: QuestionPanel(
                key: ValueKey(q.number),
                question: q,
                selected: _selected,
                reveal: true,
                critical: widget.bank.isCritical(q.number),
                onSelect: _selected == null ? _choose : null,
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Row(
                  children: [
                    IconButton.outlined(
                      tooltip: 'Câu trước',
                      onPressed: _index == 0 ? null : () => _go(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: isLast
                            ? (_selected == null && !_allAnswered ? null : _finish)
                            : () => _go(1),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          backgroundColor: GlassColors.primary,
                          foregroundColor: const Color(0xFF04121C),
                        ),
                        child: Text(
                          isLast ? 'Xem kết quả' : 'Câu tiếp theo',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _hhmm(DateTime t) {
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(t.hour)}:${two(t.minute)} ${two(t.day)}/${two(t.month)}';
}
