import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../data/offline_bank.dart';
import '../data/study_store.dart';
import '../logic/exam_builder.dart';
import '../models/practice_exam_config.dart';
import '../widgets/question_panel.dart';
import 'study_session_screen.dart';
import '../../../core/layout.dart';

const examDisclaimer =
    'Kết quả thi thử chỉ để tự luyện tập, không thay thế kết quả sát hạch hay kết quả của bất kỳ cơ sở nào.';

/// Timed mock exam graded on the device. Answers stay hidden until the exam is
/// submitted or the time runs out.
class ExamRoomScreen extends StatefulWidget {
  const ExamRoomScreen({
    super.key,
    required this.bank,
    required this.store,
    required this.config,
    required this.questions,
    required this.label,
    this.setNumber,
    this.deadline,
    this.onSubmitted,
  });

  final OfflineBank bank;
  final StudyStore store;
  final PracticeExamConfig config;
  final List<BankQuestion> questions;
  final String label;
  final int? setNumber;

  /// End of the exam when it is shared by a room (started on the server);
  /// by default the exam lasts the configured minutes from now.
  final DateTime? deadline;

  /// Called once with the saved record when the exam is submitted.
  final void Function(ExamRecord record)? onSubmitted;

  @override
  State<ExamRoomScreen> createState() => _ExamRoomScreenState();
}

class _ExamRoomScreenState extends State<ExamRoomScreen> {
  final Map<int, int> _answers = {};
  int _index = 0;
  late final DateTime _startedAt;
  late final DateTime _deadline;
  Timer? _timer;
  Duration _remaining = Duration.zero;
  LocalGrade? _grade;
  bool _timedOut = false;
  int _usedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    final full = _startedAt.add(Duration(minutes: widget.config.durationMinutes));
    final shared = widget.deadline;
    _deadline = shared != null && shared.isBefore(full) ? shared : full;
    _remaining = _deadline.difference(_startedAt);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _tick() {
    if (_grade != null) return;
    final left = _deadline.difference(DateTime.now());
    if (left <= Duration.zero) {
      _submit(timedOut: true);
      return;
    }
    setState(() => _remaining = left);
  }

  void _submit({required bool timedOut}) {
    if (_grade != null) return;
    _timer?.cancel();
    final used = DateTime.now().difference(_startedAt);
    final grade = ExamBuilder.grade(
      widget.bank,
      widget.config,
      widget.questions,
      _answers,
    );
    widget.store.recordAll({
      for (final q in widget.questions)
        if (_answers.containsKey(q.number)) q.number: _answers[q.number] == q.answer,
    }, seen: widget.questions.map((q) => q.number));
    final record = ExamRecord(
      at: DateTime.now(),
      license: widget.config.licenseCode,
      label: widget.label,
      total: grade.total,
      correct: grade.correct,
      passScore: grade.passScore,
      failedCritical: grade.failedCritical,
      timedOut: timedOut,
      seconds: used.inSeconds,
      wrongNumbers: [...grade.wrong, ...grade.unanswered],
      setNumber: widget.setNumber,
      signature: ExamBuilder.signature([for (final q in widget.questions) q.number]),
    );
    widget.store.addExam(record);
    widget.onSubmitted?.call(record);
    setState(() {
      _grade = grade;
      _timedOut = timedOut;
      _usedSeconds = used.inSeconds;
    });
  }

  Future<void> _confirmSubmit() async {
    final blank = widget.questions.length - _answers.length;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nộp bài?'),
        content: Text(
          blank == 0
              ? 'Bạn đã trả lời tất cả ${widget.questions.length} câu.'
              : 'Còn $blank câu chưa trả lời, các câu này tính là sai.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Làm tiếp'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Nộp bài'),
          ),
        ],
      ),
    );
    if (ok == true) _submit(timedOut: false);
  }

  Future<bool> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Thoát bài thi?'),
        content: const Text('Bài đang làm sẽ bị hủy và không được lưu kết quả.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Ở lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Thoát'),
          ),
        ],
      ),
    );
    return leave == true;
  }

  void _openNavigator() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF111B2E),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Đã trả lời ${_answers.length}/${widget.questions.length}',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < widget.questions.length; i++)
                        _NavCell(
                          number: i + 1,
                          answered: _answers.containsKey(widget.questions[i].number),
                          current: i == _index,
                          onTap: () {
                            Navigator.pop(context);
                            setState(() => _index = i);
                          },
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _clock(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final grade = _grade;
    return PopScope(
      canPop: grade != null,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await _confirmLeave();
        if (leave && context.mounted) Navigator.of(context).pop();
      },
      child: Container(
        decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
        child: grade == null ? _buildExam(context) : _buildResult(context, grade),
      ),
    );
  }

  Widget _buildExam(BuildContext context) {
    final q = widget.questions[_index];
    final urgent = _remaining.inSeconds <= 60;
    final isLast = _index == widget.questions.length - 1;
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(widget.label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
            Text(
              'Câu ${_index + 1}/${widget.questions.length}',
              style: const TextStyle(fontSize: 12, color: GlassColors.neutral),
            ),
          ],
        ),
        actions: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(right: 4),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: (urgent ? GlassColors.danger : GlassColors.primary).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                _clock(_remaining),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: urgent ? GlassColors.danger : GlassColors.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Danh sách câu hỏi',
            icon: const Icon(Icons.grid_view_rounded),
            onPressed: _openNavigator,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: QuestionPanel(
              key: ValueKey(q.number),
              question: q,
              selected: _answers[q.number],
              reveal: false,
              critical: widget.bank.isCritical(q.number),
              onSelect: (i) => setState(() => _answers[q.number] = i),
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
                    onPressed: _index == 0 ? null : () => setState(() => _index--),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: isLast ? _confirmSubmit : () => setState(() => _index++),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor: isLast ? GlassColors.success : GlassColors.primary,
                        foregroundColor: const Color(0xFF04121C),
                      ),
                      child: Text(
                        isLast ? 'Nộp bài' : 'Câu tiếp theo',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!isLast) TextButton(onPressed: _confirmSubmit, child: const Text('Nộp')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult(BuildContext context, LocalGrade grade) {
    final passed = grade.passed;
    final color = passed ? GlassColors.success : GlassColors.danger;
    final reasons = <String>[
      if (_timedOut) 'Hết thời gian làm bài.',
      if (grade.failedCritical) 'Sai hoặc bỏ trống câu điểm liệt.',
      if (grade.correct < grade.passScore) 'Cần đúng tối thiểu ${grade.passScore} câu, bạn đúng ${grade.correct} câu.',
    ];
    final review = [...grade.wrong, ...grade.unanswered];
    return Scaffold(
      appBar: AppBar(title: Text(widget.label)),
      body: ListView(
        padding: withBottomInset(context, const EdgeInsets.all(20)),
        children: [
          GlassCard(
            blur: 0,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: Column(
              children: [
                Icon(passed ? Icons.verified : Icons.cancel, size: 64, color: color),
                const SizedBox(height: 12),
                Text(
                  passed ? 'ĐẠT' : 'KHÔNG ĐẠT',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: color),
                ),
                const SizedBox(height: 6),
                Text(
                  '${grade.correct}/${grade.total} câu đúng',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  'Thời gian làm bài ${_clock(Duration(seconds: _usedSeconds))} · '
                  '${PracticeExamConfig.licenseCodes.contains(widget.config.licenseCode) ? 'Hạng ' : ''}${widget.config.licenseCode}',
                  style: const TextStyle(color: GlassColors.neutral, fontSize: 13),
                ),
                if (!passed && reasons.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  for (final r in reasons)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(r, textAlign: TextAlign.center, style: TextStyle(color: color)),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (review.isNotEmpty)
            FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => StudySessionScreen(
                    title: 'Ôn lại câu sai',
                    bank: widget.bank,
                    store: widget.store,
                    numbers: review,
                  ),
                ),
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: GlassColors.primary,
                foregroundColor: const Color(0xFF04121C),
              ),
              icon: const Icon(Icons.replay),
              label: Text('Ôn lại ${review.length} câu sai'),
            ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: const Text('Đóng'),
          ),
          const SizedBox(height: 16),
          const LegalBasisNote(),
          const SizedBox(height: 8),
          const DisclaimerNote(examDisclaimer),
        ],
      ),
    );
  }
}

class _NavCell extends StatelessWidget {
  const _NavCell({
    required this.number,
    required this.answered,
    required this.current,
    required this.onTap,
  });

  final int number;
  final bool answered;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 44,
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: answered ? GlassColors.primary.withValues(alpha: 0.9) : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: current ? GlassColors.warning : Colors.white24,
            width: current ? 2 : 1,
          ),
        ),
        child: Text(
          '$number',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: answered ? const Color(0xFF04121C) : Colors.white,
          ),
        ),
      ),
    );
  }
}
