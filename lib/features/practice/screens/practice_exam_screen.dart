import 'dart:async';

import 'package:flutter/material.dart';
import '../../../core/theme/glass_theme.dart';
import '../models/practice_exam_config.dart';
import '../models/question.dart';
import '../widgets/result_dialog.dart';

class PracticeExamScreen extends StatefulWidget {
  const PracticeExamScreen({
    super.key,
    required this.config,
    required this.questions,
    required this.submitter,
  });

  final PracticeExamConfig config;
  final List<Question> questions;
  final ExamSubmitter submitter;

  @override
  State<PracticeExamScreen> createState() => _PracticeExamScreenState();
}

class _PracticeExamScreenState extends State<PracticeExamScreen>
    with WidgetsBindingObserver {
  final Map<String, String> _answers = {};
  Timer? _ticker;
  late final Stopwatch _stopwatch;
  late final Duration _examDuration;
  int _secondsRemaining = 0;
  int _index = 0;
  bool _submitting = false;
  bool _submitted = false;
  bool _pendingTimeOut = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _examDuration = Duration(minutes: widget.config.durationMinutes);
    _stopwatch = Stopwatch();
    if (_hasValidQuestionSet) {
      _stopwatch.start();
      _updateClock();
      _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _updateClock());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _updateClock();
  }

  void _updateClock() {
    if (!mounted || _submitted || _submitting) return;
    final remaining = (_examDuration - _stopwatch.elapsed).inSeconds;
    final next = remaining > 0 ? remaining : 0;
    if (next != _secondsRemaining) {
      setState(() => _secondsRemaining = next);
    }
    if (next == 0) _submit(isTimeOut: true);
  }

  String _formatTime(int seconds) {
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    final remainder = (seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$remainder';
  }

  Future<void> _confirmSubmit() async {
    final unanswered = widget.questions.length - _answers.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nộp bài thi?'),
        content: Text(unanswered == 0
            ? 'Bạn xác nhận kết thúc và nộp bài?'
            : 'Còn $unanswered câu chưa trả lời. Bạn xác nhận nộp bài?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('TIẾP TỤC LÀM BÀI'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('NỘP BÀI'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _submit(isTimeOut: false);
  }

  Future<void> _submit({required bool isTimeOut}) async {
    if (_submitting || _submitted || !mounted) return;
    _ticker?.cancel();
    _pendingTimeOut = isTimeOut;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await widget.submitter(
        licenseCode: widget.config.licenseCode,
        answers: Map.unmodifiable(_answers),
        isTimeOut: isTimeOut,
      );
      if (!mounted) return;
      if (result.totalQuestions != widget.questions.length ||
          result.passScore != widget.config.passScore ||
          result.correctCount < 0 ||
          result.correctCount > result.totalQuestions) {
        throw const FormatException('Kết quả chấm thi không hợp lệ.');
      }
      setState(() {
        _submitted = true;
        _submitting = false;
      });
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => ResultDialog(
          licenseCode: widget.config.licenseCode,
          result: result,
          onClose: () {
            Navigator.of(dialogContext).pop();
            if (mounted) Navigator.of(context).pop(result);
          },
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'Không thể chấm và lưu kết quả. Vui lòng thử lại khi có kết nối.';
      });
      if (!isTimeOut) {
        _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _updateClock());
        _updateClock();
      }
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool get _hasValidQuestionSet => widget.questions.isNotEmpty &&
      widget.questions.length == widget.config.questionCount &&
      widget.questions.map((q) => q.id).toSet().length == widget.questions.length;

  @override
  Widget build(BuildContext context) {
    if (!_hasValidQuestionSet) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ôn luyện')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Không thể bắt đầu: bộ câu hỏi không đủ số lượng hoặc có dữ liệu trùng lặp.'),
          ),
        ),
      );
    }

    final question = widget.questions[_index];
    final sortedOptions = question.options.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final answered = _answers.length;
    final progress = answered / widget.questions.length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: GlassCard(
                  opacity: 0.14,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Câu ${_index + 1}/${widget.questions.length}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                      Icon(Icons.timer_outlined,
                          color: _secondsRemaining < 300 ? GlassColors.danger : GlassColors.warning),
                      const SizedBox(width: 7),
                      Text(
                        _formatTime(_secondsRemaining),
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: _secondsRemaining < 300 ? GlassColors.danger : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 5,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      color: GlassColors.primary,
                    ),
                    const SizedBox(height: 6),
                    Text('Đã trả lời $answered/${widget.questions.length} câu',
                        style: const TextStyle(color: GlassColors.neutral, fontSize: 12)),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (question.isCritical)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: GlassColors.danger.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: GlassColors.danger.withValues(alpha: 0.45)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: GlassColors.danger),
                            SizedBox(width: 8),
                            Expanded(child: Text('CÂU HỎI ĐIỂM LIỆT',
                                style: TextStyle(color: GlassColors.danger, fontWeight: FontWeight.bold))),
                          ],
                        ),
                      ),
                    GlassCard(
                      opacity: 0.14,
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Chương ${question.chapterNumber} · Câu ${question.number}',
                              style: const TextStyle(color: GlassColors.neutral, fontSize: 12)),
                          const SizedBox(height: 10),
                          if (question.imageUrl != null && question.imageUrl!.isNotEmpty) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                question.imageUrl!,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: Text('Không tải được hình ảnh câu hỏi.',
                                      style: TextStyle(color: GlassColors.warning)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          Text(question.prompt,
                              style: const TextStyle(fontSize: 17, height: 1.45, fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text('CHỌN MỘT ĐÁP ÁN',
                        style: TextStyle(color: GlassColors.neutral, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    for (final option in sortedOptions)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Semantics(
                          button: true,
                          selected: _answers[question.id] == option.key,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: _submitting ? null : () => setState(() => _answers[question.id] = option.key),
                            child: GlassCard(
                              opacity: _answers[question.id] == option.key ? 0.26 : 0.08,
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: _answers[question.id] == option.key
                                          ? GlassColors.primary
                                          : Colors.transparent,
                                      border: Border.all(
                                        color: _answers[question.id] == option.key
                                            ? GlassColors.primary
                                            : Colors.white54,
                                      ),
                                    ),
                                    child: Text(option.key,
                                        style: TextStyle(
                                          color: _answers[question.id] == option.key ? Colors.black : Colors.white,
                                          fontWeight: FontWeight.bold,
                                        )),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(child: Text(option.value,
                                      style: const TextStyle(fontSize: 15, height: 1.35))),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      Text(_error!, style: const TextStyle(color: GlassColors.danger)),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _submitting ? null : () => _submit(isTimeOut: _pendingTimeOut),
                        icon: const Icon(Icons.sync),
                        label: const Text('THỬ GỬI KẾT QUẢ LẠI'),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(
                  children: [
                    if (_index > 0)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _submitting ? null : () => setState(() => _index--),
                          child: const Text('QUAY LẠI'),
                        ),
                      ),
                    if (_index > 0) const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: _submitting
                            ? null
                            : _index < widget.questions.length - 1
                                ? () => setState(() => _index++)
                                : _confirmSubmit,
                        child: _submitting
                            ? const SizedBox(width: 18, height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(_index == widget.questions.length - 1 ? 'NỘP BÀI' : 'TIẾP THEO'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
