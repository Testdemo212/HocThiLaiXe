import 'package:flutter/material.dart';
import '../../../core/theme/glass_theme.dart';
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

  void _refresh() {
    setState(() {
      _statusFuture = _repository.checkConnection();
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async => _refresh(),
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
                  tooltip: 'Kiểm tra kết nối lại',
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
                        Expanded(child: Text('Đang kiểm tra kết nối Supabase...')),
                      ],
                    ),
                  );
                }

                final status = snapshot.data;
                if (status == null) {
                  return const GlassCard(
                    opacity: 0.15,
                    child: Text('Không nhận được trạng thái kết nối dữ liệu.'),
                  );
                }

                final connected = status.isConnected;
                final color = connected ? GlassColors.success : GlassColors.warning;
                final title = switch (status.state) {
                  QuestionDataState.notConfigured => 'Chưa cấu hình Supabase',
                  QuestionDataState.connectedNoQuestions => 'Đã kết nối · Chưa có câu hỏi',
                  QuestionDataState.connectedWithQuestions => 'Đã kết nối · Có dữ liệu câu hỏi',
                  QuestionDataState.datasetVersionMissing => 'Chưa có phiên bản 2025_v1',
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
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.85)),
                      ),
                      if (connected) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Dữ liệu 2025_v1: ${status.questionCount}/600 câu',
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
                final counts = snapshot.data?.chapterCounts ?? const <int, int>{};
                return Column(
                  children: List.generate(6, (index) {
                    final chapter = index + 1;
                    final expected = _expectedChapterCounts[index];
                    final actual = counts[chapter] ?? 0;
                    return GlassCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: GlassColors.primary.withValues(alpha: 0.2),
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
                        subtitle: Text('Đã có $actual / $expected câu'),
                        trailing: const Icon(Icons.lock_outline),
                      ),
                    );
                  }),
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              'Chưa nhập dữ liệu câu hỏi thì các chương chỉ hiển thị số lượng thực tế đang có; ứng dụng không tự tạo hoặc thay đổi đáp án.',
              style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
