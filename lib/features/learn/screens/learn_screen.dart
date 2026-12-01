import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../data/question_repository.dart';
import '../models/driving_question.dart';

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key, this.repository});

  final QuestionRepository? repository;

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  late final QuestionRepository _repository;
  late Future<QuestionDataStatus> _status;

  static const _expectedCounts = [180, 25, 58, 37, 185, 115];

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? QuestionRepository();
    _status = _repository.checkConnection();
  }

  Future<void> _refresh() async {
    setState(() => _status = _repository.checkConnection());
    await _status;
  }

  void _openChapter(int chapter) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChapterLearningScreen(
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
          padding: const EdgeInsets.all(18),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Bài học',
                    style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  tooltip: 'Tải lại dữ liệu',
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<QuestionDataStatus>(
              future: _status,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const GlassCard(
                    child: Row(
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        SizedBox(width: 10),
                        Expanded(child: Text('Đang tải dữ liệu Supabase...')),
                      ],
                    ),
                  );
                }
                final data = snapshot.data;
                if (data == null) {
                  return const GlassCard(
                    child: Text('Không nhận được trạng thái dữ liệu.'),
                  );
                }
                final color = data.isConnected
                    ? GlassColors.success
                    : GlassColors.warning;
                return GlassCard(
                  opacity: 0.13,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            data.isConnected
                                ? Icons.cloud_done
                                : Icons.cloud_off,
                            color: color,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              data.isConnected
                                  ? 'Kết nối Supabase'
                                  : 'Dữ liệu chưa sẵn sàng',
                              style: TextStyle(
                                color: color,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Text(
                        data.message ?? '',
                        style: const TextStyle(
                          color: GlassColors.neutral,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Bộ đề 2025_v1: ${data.questionCount}/600 câu',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                );
              },
            ),
            FutureBuilder<QuestionDataStatus>(
              future: _status,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting ||
                    (snapshot.data?.questionCount ?? 0) > 0) {
                  return const SizedBox.shrink();
                }
                return const _LessonDisplayPreview();
              },
            ),
            const SizedBox(height: 20),
            const Text(
              'LỘ TRÌNH 6 CHƯƠNG',
              style: TextStyle(
                color: GlassColors.neutral,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            FutureBuilder<QuestionDataStatus>(
              future: _status,
              builder: (context, snapshot) {
                final counts =
                    snapshot.data?.chapterCounts ?? const <int, int>{};
                return Column(
                  children: List.generate(6, (index) {
                    final chapter = index + 1;
                    final actual = counts[chapter] ?? 0;
                    final expected = _expectedCounts[index];
                    return GlassCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      opacity: 0.11,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        enabled: actual > 0,
                        onTap: actual > 0 ? () => _openChapter(chapter) : null,
                        leading: CircleAvatar(
                          backgroundColor:
                              GlassColors.primary.withValues(alpha: 0.15),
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
                        subtitle: Text('Đã nhập $actual/$expected câu'),
                        trailing: Icon(
                          actual > 0
                              ? Icons.chevron_right
                              : Icons.lock_outline,
                          color: actual > 0
                              ? GlassColors.primary
                              : GlassColors.neutral,
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
            const SizedBox(height: 8),
            const Text(
              'Chỉ hiển thị câu hỏi có trong ngân hàng dữ liệu. Đáp án gốc không bị tự tạo hoặc chỉnh sửa.',
              style: TextStyle(
                color: GlassColors.neutral,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonDisplayPreview extends StatelessWidget {
  const _LessonDisplayPreview();

  @override
  Widget build(BuildContext context) {
    const options = [
      'Phương án minh họa A',
      'Phương án minh họa B',
      'Phương án minh họa C',
      'Phương án minh họa D',
    ];

    return GlassCard(
      margin: const EdgeInsets.only(top: 14),
      opacity: 0.16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.visibility_outlined, color: GlassColors.primary),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'XEM THỬ HIỂN THỊ NỘI DUNG',
                  style: TextStyle(
                    color: GlassColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'DỮ LIỆU MINH HỌA — KHÔNG PHẢI CÂU HỎI THI',
            style: TextStyle(
              color: GlassColors.warning,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Đây là nội dung minh họa để kiểm tra khả năng hiển thị tiếng Việt, '
            'màu chữ, cỡ chữ và cách xuống dòng trên màn hình điện thoại.',
            style: TextStyle(fontWeight: FontWeight.w600, height: 1.5),
          ),
          const SizedBox(height: 10),
          ...List.generate(
            options.length,
            (index) => Card(
              color: Colors.white.withValues(alpha: 0.04),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 14,
                  child: Text(String.fromCharCode(65 + index)),
                ),
                title: Text(options[index]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ChapterLearningScreen extends StatefulWidget {
  const ChapterLearningScreen({
    super.key,
    required this.chapterNumber,
    required this.repository,
  });

  final int chapterNumber;
  final QuestionRepository repository;

  @override
  State<ChapterLearningScreen> createState() => _ChapterLearningScreenState();
}

class _ChapterLearningScreenState extends State<ChapterLearningScreen> {
  late Future<List<DrivingQuestion>> _questions;

  @override
  void initState() {
    super.initState();
    _questions = widget.repository.fetchLessonQuestions(
      chapterNumber: widget.chapterNumber,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Chương ${widget.chapterNumber}')),
      body: FutureBuilder<List<DrivingQuestion>>(
        future: _questions,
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
              child: Text('Chương này chưa có câu hỏi trong dataset.'),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: questions.length,
            itemBuilder: (context, index) =>
                _LessonQuestionCard(question: questions[index]),
          );
        },
      ),
    );
  }
}

class _LessonQuestionCard extends StatefulWidget {
  const _LessonQuestionCard({required this.question});
  final DrivingQuestion question;

  @override
  State<_LessonQuestionCard> createState() => _LessonQuestionCardState();
}

class _LessonQuestionCardState extends State<_LessonQuestionCard> {
  int? _selected;
  bool _showAnswer = false;

  @override
  Widget build(BuildContext context) {
    final question = widget.question;
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 12),
      opacity: 0.13,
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
            style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4),
          ),
          if (question.imageUrl != null &&
              question.imageUrl!.startsWith('https://')) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                question.imageUrl!,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ],
          const SizedBox(height: 10),
          ...List.generate(question.options.length, (index) {
            final isCorrect = question.correctOption != null && index == question.correctOption;
            final isSelected = _selected == index;
            final color = _showAnswer && isCorrect
                ? GlassColors.success.withValues(alpha: 0.16)
                : _showAnswer && isSelected
                    ? GlassColors.warning.withValues(alpha: 0.16)
                    : Colors.white.withValues(alpha: 0.04);
            return Card(
              color: color,
              child: RadioListTile<int>(
                value: index,
                groupValue: _selected,
                onChanged: _showAnswer
                    ? null
                    : (value) => setState(() => _selected = value),
                title: Text(
                  '${String.fromCharCode(65 + index)}. ${question.options[index]}',
                  style: const TextStyle(fontSize: 14),
                ),
                dense: true,
              ),
            );
          }),
          if (question.correctOption != null)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _showAnswer || _selected == null
                    ? null
                    : () => setState(() => _showAnswer = true),
                child: const Text('KIỂM TRA ĐÁP ÁN'),
              ),
            )
          else
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Bạn có thể xem câu hỏi miễn phí. Đăng nhập để kiểm tra đáp án và sử dụng các chức năng cá nhân.',
                style: TextStyle(color: GlassColors.neutral, fontSize: 12),
              ),
            ),
          if (_showAnswer && question.correctOption != null) ...[
            const SizedBox(height: 8),
            Text(
              'Đáp án đúng: ${String.fromCharCode(65 + question.correctOption!)}',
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
