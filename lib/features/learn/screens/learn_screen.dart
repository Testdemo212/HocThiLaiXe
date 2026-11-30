import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../data/models/driving_question.dart';
import '../../../data/question_repository.dart';

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  final QuestionRepository _repository = QuestionRepository();
  late Future<QuestionDataStatus> _statusFuture;

  static const List<int> _expectedChapterCounts = [180, 25, 58, 37, 185, 115];

  @override
  void initState() {
    super.initState();
    _statusFuture = _repository.checkConnection();
  }

  Future<void> _refresh() async {
    setState(() => _statusFuture = _repository.checkConnection());
    await _statusFuture;
  }

  void _openChapter(int chapter, int actualCount) {
    if (actualCount == 0) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChapterQuestionsScreen(
          chapterNumber: chapter,
          repository: _repository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Lộ trình ôn tập',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Tải lại dữ liệu',
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 18),
            FutureBuilder<QuestionDataStatus>(
              future: _statusFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const GlassCard(
                    opacity: 0.15,
                    child: Row(
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 12),
                        Expanded(child: Text('Đang tải trạng thái bộ đề...')),
                      ],
                    ),
                  );
                }

                final status = snapshot.data;
                if (status == null) {
                  return const GlassCard(
                    opacity: 0.15,
                    child: Text('Không nhận được trạng thái dữ liệu.'),
                  );
                }

                final connected = status.isConnected;
                final color =
                    connected ? GlassColors.success : GlassColors.warning;
                final title = switch (status.state) {
                  QuestionDataState.notConfigured => 'Chưa cấu hình Supabase',
                  QuestionDataState.connectedNoQuestions =>
                    'Supabase đã kết nối · Chưa nhập câu hỏi',
                  QuestionDataState.connectedWithQuestions =>
                    'Đã tải được bộ câu hỏi',
                  QuestionDataState.datasetVersionMissing =>
                    'Chưa có dataset 2025_v1 hoạt động',
                  QuestionDataState.unavailable => 'Không đọc được dữ liệu',
                };

                return GlassCard(
                  opacity: 0.15,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            connected ? Icons.cloud_done : Icons.cloud_off,
                            color: color,
                            size: 25,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        status.message ?? '',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      if (connected) ...[
                        const SizedBox(height: 12),
                        Text(
                          '2025_v1: ${status.questionCount}/600 câu',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'Cấu trúc bộ câu hỏi',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            FutureBuilder<QuestionDataStatus>(
              future: _statusFuture,
              builder: (context, snapshot) {
                final status = snapshot.data;
                final counts = status?.chapterCounts ?? const <int, int>{};
                return Column(
                  children: List.generate(6, (index) {
                    final chapter = index + 1;
                    final expected = _expectedChapterCounts[index];
                    final actual = counts[chapter] ?? 0;
                    final enabled = actual > 0;
                    return GlassCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        enabled: enabled,
                        onTap: enabled
                            ? () => _openChapter(chapter, actual)
                            : null,
                        leading: CircleAvatar(
                          backgroundColor:
                              GlassColors.primary.withValues(alpha: 0.2),
                          child: Text(
                            '$chapter',
                            style: const TextStyle(
                              color: GlassColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          'Chương $chapter',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text('Đã nhập $actual / $expected câu'),
                        trailing: Icon(
                          enabled ? Icons.chevron_right : Icons.lock_outline,
                          color: enabled ? GlassColors.primary : Colors.white38,
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              'Chỉ mở chương có dữ liệu thật từ Supabase. Nội dung và đáp án gốc không bị ứng dụng tự tạo hoặc chỉnh sửa.',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ChapterQuestionsScreen extends StatefulWidget {
  const ChapterQuestionsScreen({
    super.key,
    required this.chapterNumber,
    required this.repository,
  });

  final int chapterNumber;
  final QuestionRepository repository;

  @override
  State<ChapterQuestionsScreen> createState() =>
      _ChapterQuestionsScreenState();
}

class _ChapterQuestionsScreenState extends State<ChapterQuestionsScreen> {
  late Future<List<DrivingQuestion>> _questionsFuture;

  @override
  void initState() {
    super.initState();
    _questionsFuture =
        widget.repository.fetchQuestions(chapterNumber: widget.chapterNumber);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Chương ${widget.chapterNumber}')),
      body: FutureBuilder<List<DrivingQuestion>>(
        future: _questionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Không tải được câu hỏi: ${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          final questions = snapshot.data ?? const <DrivingQuestion>[];
          if (questions.isEmpty) {
            return const Center(
              child: Text('Chương này chưa có câu hỏi trong cơ sở dữ liệu.'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: questions.length,
            itemBuilder: (context, index) {
              final question = questions[index];
              return _LearningQuestionCard(
                key: ValueKey(question.id),
                question: question,
              );
            },
          );
        },
      ),
    );
  }
}

class _LearningQuestionCard extends StatefulWidget {
  const _LearningQuestionCard({super.key, required this.question});
  final DrivingQuestion question;

  @override
  State<_LearningQuestionCard> createState() => _LearningQuestionCardState();
}

class _LearningQuestionCardState extends State<_LearningQuestionCard> {
  int? _selectedOption;
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Câu ${question.questionNumber}',
                  style: const TextStyle(
                    color: GlassColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (question.isCritical)
                const Chip(
                  label: Text('ĐIỂM LIỆT'),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            question.prompt,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          if (question.imageUrl != null &&
              question.imageUrl!.startsWith('https://')) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                question.imageUrl!,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                    const SizedBox.shrink(),
              ),
            ),
          ],
          const SizedBox(height: 10),
          ...List.generate(question.options.length, (index) {
            final isCorrect = index == question.correctOption;
            final isSelected = index == _selectedOption;
            Color? tileColor;
            if (_revealed && isCorrect) {
              tileColor = GlassColors.success.withValues(alpha: 0.18);
            } else if (_revealed && isSelected && !isCorrect) {
              tileColor = GlassColors.warning.withValues(alpha: 0.18);
            }
            return Card(
              color: tileColor ?? Colors.white.withValues(alpha: 0.04),
              child: RadioListTile<int>(
                value: index,
                groupValue: _selectedOption,
                onChanged: _revealed
                    ? null
                    : (value) => setState(() => _selectedOption = value),
                title: Text(
                  question.options[index],
                  style: const TextStyle(fontSize: 14),
                ),
                dense: true,
              ),
            );
          }),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _revealed || _selectedOption == null
                      ? null
                      : () => setState(() => _revealed = true),
                  child: const Text('Kiểm tra đáp án'),
                ),
              ),
              if (_revealed)
                Icon(
                  _selectedOption == question.correctOption
                      ? Icons.check_circle
                      : Icons.info_outline,
                  color: _selectedOption == question.correctOption
                      ? GlassColors.success
                      : GlassColors.warning,
                ),
            ],
          ),
          if (_revealed) ...[
            const SizedBox(height: 8),
            Text(
              'Đáp án đúng: ${String.fromCharCode(65 + question.correctOption)}',
              style: const TextStyle(
                color: GlassColors.success,
                fontWeight: FontWeight.bold,
              ),
            ),
            if ((question.explanation ?? '').trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Giải thích: ${question.explanation}'),
              ),
            if ((question.tip ?? '').trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Mẹo ghi nhớ: ${question.tip}'),
              ),
            if ((question.lawReferenceNote ?? '').trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Căn cứ: ${question.lawReferenceNote}'),
              ),
          ],
        ],
      ),
    );
  }
}
