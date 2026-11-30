import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../data/models/driving_question.dart';
import '../../../data/question_repository.dart';

class ExamConfiguration {
  const ExamConfiguration({
    required this.code,
    required this.title,
    required this.questionCount,
    required this.durationMinutes,
    required this.passScore,
  });

  final String code;
  final String title;
  final int questionCount;
  final int durationMinutes;
  final int passScore;

  static const values = <ExamConfiguration>[
    ExamConfiguration(
      code: 'B',
      title: 'Hạng B',
      questionCount: 50,
      durationMinutes: 33,
      passScore: 45,
    ),
    ExamConfiguration(
      code: 'C1',
      title: 'Hạng C1',
      questionCount: 60,
      durationMinutes: 40,
      passScore: 54,
    ),
    ExamConfiguration(
      code: 'C',
      title: 'Hạng C',
      questionCount: 70,
      durationMinutes: 47,
      passScore: 63,
    ),
    ExamConfiguration(
      code: 'D1',
      title: 'Hạng D1',
      questionCount: 80,
      durationMinutes: 53,
      passScore: 72,
    ),
    ExamConfiguration(
      code: 'D2',
      title: 'Hạng D2',
      questionCount: 80,
      durationMinutes: 53,
      passScore: 72,
    ),
    ExamConfiguration(
      code: 'D',
      title: 'Hạng D',
      questionCount: 80,
      durationMinutes: 53,
      passScore: 72,
    ),
  ];
}

class TheoryExamScreen extends StatefulWidget {
  const TheoryExamScreen({
    super.key,
    required this.configuration,
    required this.questions,
    required this.repository,
  });

  final ExamConfiguration configuration;
  final List<DrivingQuestion> questions;
  final QuestionRepository repository;

  @override
  State<TheoryExamScreen> createState() => _TheoryExamScreenState();
}

class _TheoryExamScreenState extends State<TheoryExamScreen> {
  final Map<int, int> _answers = {};
  late final int _initialSeconds;
  late int _remainingSeconds;
  late final DateTime _startedAt;
  Timer? _timer;
  int _currentIndex = 0;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _initialSeconds = widget.configuration.durationMinutes * 60;
    _remainingSeconds = _initialSeconds;
    _startedAt = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _finishing) return;
      if (_remainingSeconds <= 1) {
        setState(() => _remainingSeconds = 0);
        _finish();
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _timeLabel {
    final minutes = _remainingSeconds ~/ 60;
    final seconds = _remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _confirmSubmit() async {
    final unanswered = widget.questions.length - _answers.length;
    final shouldSubmit = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nộp bài thi?'),
        content: Text(
          unanswered == 0
              ? 'Bạn đã trả lời toàn bộ câu hỏi. Xác nhận nộp bài.'
              : 'Còn $unanswered câu chưa trả lời. Xác nhận nộp bài?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Tiếp tục làm'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Nộp bài'),
          ),
        ],
      ),
    );
    if (shouldSubmit == true) await _finish();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    _timer?.cancel();

    var correctCount = 0;
    var failedCritical = false;
    for (var i = 0; i < widget.questions.length; i++) {
      final question = widget.questions[i];
      final isCorrect = _answers[i] == question.correctOption;
      if (isCorrect) {
        correctCount++;
      } else if (question.isCritical) {
        failedCritical = true;
      }
    }

    final passed = correctCount >= widget.configuration.passScore &&
        !failedCritical;
    final timeSpent = (DateTime.now().difference(_startedAt).inSeconds)
        .clamp(0, _initialSeconds);

    var historySaved = true;
    try {
      await widget.repository.savePracticeResult(
        licenseCode: widget.configuration.code,
        score: correctCount,
        totalQuestions: widget.questions.length,
        passed: passed,
        failedCritical: failedCritical,
        timeSpentSeconds: timeSpent,
      );
    } catch (_) {
      historySaved = false;
    }

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => TheoryExamResultScreen(
          configuration: widget.configuration,
          questions: widget.questions,
          answers: Map<int, int>.from(_answers),
          correctCount: correctCount,
          failedCritical: failedCritical,
          passed: passed,
          historySaved: historySaved,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final question = widget.questions[_currentIndex];
    final progress = (_currentIndex + 1) / widget.questions.length;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.configuration.title),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                _timeLabel,
                style: TextStyle(
                  color: _remainingSeconds <= 300
                      ? GlassColors.warning
                      : GlassColors.primary,
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [],
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(value: progress, minHeight: 3),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Câu ${_currentIndex + 1}/${widget.questions.length}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                if (question.isCritical)
                  const Chip(
                    label: Text('CÂU ĐIỂM LIỆT'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  question.prompt,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (question.imageUrl != null &&
                    question.imageUrl!.startsWith('https://')) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      question.imageUrl!,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                          const SizedBox.shrink(),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                ...List.generate(question.options.length, (index) {
                  return Card(
                    color: _answers[_currentIndex] == index
                        ? GlassColors.primary.withValues(alpha: 0.16)
                        : Colors.white.withValues(alpha: 0.04),
                    child: RadioListTile<int>(
                      value: index,
                      groupValue: _answers[_currentIndex],
                      onChanged: (value) {
                        if (value == null) return;
                        setState(() => _answers[_currentIndex] = value);
                      },
                      title: Text(
                        '${String.fromCharCode(65 + index)}. '
                        '${question.options[index]}',
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _currentIndex == 0
                          ? null
                          : () => setState(() => _currentIndex--),
                      child: const Text('Câu trước'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: _currentIndex == widget.questions.length - 1
                          ? _confirmSubmit
                          : () => setState(() => _currentIndex++),
                      child: Text(
                        _currentIndex == widget.questions.length - 1
                            ? 'Nộp bài'
                            : 'Câu tiếp',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class TheoryExamResultScreen extends StatelessWidget {
  const TheoryExamResultScreen({
    super.key,
    required this.configuration,
    required this.questions,
    required this.answers,
    required this.correctCount,
    required this.failedCritical,
    required this.passed,
    required this.historySaved,
  });

  final ExamConfiguration configuration;
  final List<DrivingQuestion> questions;
  final Map<int, int> answers;
  final int correctCount;
  final bool failedCritical;
  final bool passed;
  final bool historySaved;

  @override
  Widget build(BuildContext context) {
    final wrongQuestions = <int>[
      for (var i = 0; i < questions.length; i++)
        if (answers[i] != questions[i].correctOption) i,
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kết quả thi thử'),
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          GlassCard(
            child: Column(
              children: [
                Icon(
                  passed ? Icons.verified : Icons.assignment_late,
                  size: 64,
                  color: passed ? GlassColors.success : GlassColors.warning,
                ),
                const SizedBox(height: 12),
                Text(
                  passed ? 'ĐẠT' : 'CHƯA ĐẠT',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color:
                        passed ? GlassColors.success : GlassColors.warning,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$correctCount / ${questions.length} câu đúng',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Điều kiện đạt: ${configuration.passScore} câu',
                  style: const TextStyle(color: Colors.white70),
                ),
                if (failedCritical)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      'Không đạt do trả lời sai câu điểm liệt.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: GlassColors.warning),
                    ),
                  ),
                if (!historySaved)
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      'Kết quả chưa đồng bộ lịch sử. Hãy đăng nhập và thử lại khi có kết nối.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Câu cần xem lại: ${wrongQuestions.length}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...wrongQuestions.map((index) {
            final question = questions[index];
            return GlassCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Câu ${question.questionNumber}'
                    '${question.isCritical ? ' · ĐIỂM LIỆT' : ''}',
                    style: const TextStyle(
                      color: GlassColors.warning,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(question.prompt),
                  const SizedBox(height: 8),
                  Text(
                    'Đáp án đúng: ${String.fromCharCode(65 + question.correctOption)}. '
                    '${question.options[question.correctOption]}',
                    style: const TextStyle(
                      color: GlassColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if ((question.explanation ?? '').trim().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(question.explanation!),
                    ),
                ],
              ),
            );
          }),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Navigator.of(context)
                .popUntil((route) => route.isFirst),
            child: const Text('Về màn hình chính'),
          ),
        ],
      ),
    );
  }
}
