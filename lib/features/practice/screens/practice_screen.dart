import 'package:flutter/material.dart';
import '../../../core/theme/glass_theme.dart';
import '../../../data/question_repository.dart';
import '../models/practice_exam_config.dart';

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final QuestionRepository _repository = QuestionRepository();
  late Future<QuestionDataStatus> _status;

  @override
  void initState() {
    super.initState();
    _status = _repository.checkConnection();
  }

  Future<void> _refresh() async {
    setState(() => _status = _repository.checkConnection());
    await _status;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Ôn luyện và thi thử',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('Cấu hình bài thi theo hạng giấy phép lái xe.',
                style: TextStyle(color: GlassColors.neutral)),
            const SizedBox(height: 18),
            FutureBuilder<QuestionDataStatus>(
              future: _status,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const GlassCard(
                    child: Row(children: [
                      SizedBox(width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2)),
                      SizedBox(width: 12),
                      Expanded(child: Text('Đang kiểm tra dữ liệu câu hỏi...')),
                    ]),
                  );
                }
                final data = snapshot.data;
                final connected = data?.isConnected == true;
                return GlassCard(
                  opacity: 0.13,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(connected ? Icons.cloud_done : Icons.cloud_off,
                            color: connected ? GlassColors.success : GlassColors.warning),
                        const SizedBox(width: 9),
                        Expanded(child: Text(
                          connected ? 'Đã kết nối Supabase' : 'Chưa xác minh được dữ liệu',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        )),
                        IconButton(
                          tooltip: 'Kiểm tra lại',
                          onPressed: _refresh,
                          icon: const Icon(Icons.refresh),
                        ),
                      ]),
                      Text(data?.message ?? 'Không nhận được trạng thái dữ liệu.',
                          style: const TextStyle(color: GlassColors.neutral, fontSize: 12)),
                      if (data != null) ...[
                        const SizedBox(height: 8),
                        Text('Số bản ghi nhìn thấy: ${data.questionCount}/600',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 18),
            const Text('CẤU TRÚC ĐỀ THI',
                style: TextStyle(color: GlassColors.neutral, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            for (final config in PracticeExamConfig.supported)
              GlassCard(
                margin: const EdgeInsets.only(bottom: 10),
                opacity: 0.10,
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: GlassColors.primary.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(config.licenseCode,
                          style: const TextStyle(color: GlassColors.primary,
                              fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Hạng ${config.licenseCode}',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text('${config.questionCount} câu · ${config.durationMinutes} phút · Đạt ${config.passScore} câu',
                              style: const TextStyle(color: GlassColors.neutral, fontSize: 12)),
                        ],
                      ),
                    ),
                    const Icon(Icons.lock_outline, color: GlassColors.warning),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            const GlassCard(
              opacity: 0.12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(Icons.lock_clock, color: GlassColors.warning),
                    SizedBox(width: 8),
                    Expanded(child: Text('Chức năng bắt đầu thi đang được khóa an toàn',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                  ]),
                  SizedBox(height: 8),
                  Text(
                    'Repository hiện mới xác minh số lượng bản ghi. Chưa có hợp đồng dữ liệu nội dung câu hỏi và dịch vụ chấm điểm phía máy chủ được xác nhận. Ứng dụng không tạo câu hỏi mẫu và không tải đáp án chuẩn xuống thiết bị.',
                    style: TextStyle(color: GlassColors.neutral, fontSize: 12, height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Kết quả này KHÔNG PHẢI là chứng nhận sát hạch chính thức của cơ quan chức năng và KHÔNG có giá trị pháp lý.',
              textAlign: TextAlign.center,
              style: TextStyle(color: GlassColors.warning, fontSize: 12, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
