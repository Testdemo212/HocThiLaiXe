import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../data/question_repository.dart';
import 'theory_exam_screen.dart';

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final QuestionRepository _repository = QuestionRepository();
  String _selectedLicense = 'B';
  bool _loading = false;
  late Future<QuestionDataStatus> _statusFuture;

  ExamConfiguration get _configuration => ExamConfiguration.values
      .firstWhere((item) => item.code == _selectedLicense);

  @override
  void initState() {
    super.initState();
    _statusFuture = _repository.checkConnection();
  }

  Future<void> _startExam() async {
    if (_loading) return;
    setState(() => _loading = true);
    try {
      final questions = await _repository.createExamQuestions(
        licenseCode: _configuration.code,
        questionCount: _configuration.questionCount,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TheoryExamScreen(
            configuration: _configuration,
            questions: questions,
            repository: _repository,
          ),
        ),
      );
    } on QuestionRepositoryException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error.message),
            backgroundColor: GlassColors.warning,
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Không thể tạo đề thi: $error'),
            backgroundColor: GlassColors.warning,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final configuration = _configuration;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Ôn luyện lý thuyết',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Thi thử theo cấu trúc đề của hạng giấy phép đã chọn.',
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 22),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Chọn hạng giấy phép',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _selectedLicense,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    filled: true,
                  ),
                  items: ExamConfiguration.values
                      .map(
                        (item) => DropdownMenuItem(
                          value: item.code,
                          child: Text(item.title),
                        ),
                      )
                      .toList(),
                  onChanged: _loading
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _selectedLicense = value);
                          }
                        },
                ),
                const SizedBox(height: 18),
                _ExamFact(
                  label: 'Số câu',
                  value: '${configuration.questionCount}',
                ),
                _ExamFact(
                  label: 'Thời gian',
                  value: '${configuration.durationMinutes} phút',
                ),
                _ExamFact(
                  label: 'Điểm đạt',
                  value: '${configuration.passScore} câu đúng',
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _loading ? null : _startExam,
                    icon: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : const Icon(Icons.play_arrow),
                    label: Text(
                      _loading ? 'ĐANG TẠO ĐỀ...' : 'BẮT ĐẦU THI',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: GlassColors.primary,
                      foregroundColor: Colors.black,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FutureBuilder<QuestionDataStatus>(
            future: _statusFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const GlassCard(
                  opacity: 0.12,
                  child: LinearProgressIndicator(),
                );
              }
              final status = snapshot.data;
              if (status == null) {
                return const GlassCard(
                  opacity: 0.12,
                  child: Text('Chưa xác định được trạng thái bộ đề.'),
                );
              }
              final ready = status.questionCount >= configuration.questionCount;
              return GlassCard(
                opacity: 0.12,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      ready ? Icons.cloud_done : Icons.info_outline,
                      color: ready
                          ? GlassColors.success
                          : GlassColors.warning,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ngân hàng câu hỏi: ${status.questionCount}/600',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ready
                                ? 'Đã đủ tổng số câu để tạo đề. Ứng dụng vẫn kiểm tra số câu phù hợp theo hạng trước khi bắt đầu.'
                                : status.message ??
                                    'Chưa đủ dữ liệu để tạo đề thi.',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          const GlassCard(
            opacity: 0.12,
            child: Text(
              'Kết quả thi thử không có giá trị pháp lý thay thế kỳ sát hạch chính thức. Câu điểm liệt trả lời sai sẽ khiến bài thi không đạt.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: GlassColors.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExamFact extends StatelessWidget {
  const _ExamFact({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Colors.white70),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
