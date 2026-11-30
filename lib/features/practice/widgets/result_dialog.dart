import 'package:flutter/material.dart';
import '../../../core/theme/glass_theme.dart';
import '../models/practice_exam_config.dart';

class ResultDialog extends StatelessWidget {
  const ResultDialog({
    super.key,
    required this.licenseCode,
    required this.result,
    required this.onClose,
  });

  final String licenseCode;
  final ExamResult result;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final passed = result.isPassed;
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: GlassCard(
        opacity: 0.16,
        blur: 20,
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                passed ? Icons.check_circle_outline : Icons.cancel_outlined,
                size: 62,
                color: passed ? GlassColors.success : GlassColors.danger,
              ),
              const SizedBox(height: 14),
              Text(
                passed ? 'ĐẠT YÊU CẦU' : 'KHÔNG ĐẠT',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                  color: passed ? GlassColors.success : GlassColors.danger,
                ),
              ),
              if (result.isTimeOut) ...[
                const SizedBox(height: 8),
                const Text('Bài thi đã kết thúc do hết thời gian.',
                    style: TextStyle(color: GlassColors.warning)),
              ],
              const SizedBox(height: 22),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Text(
                      '${result.correctCount} / ${result.totalQuestions}',
                      style: const TextStyle(fontSize: 38, fontWeight: FontWeight.bold),
                    ),
                    const Text('Số câu trả lời đúng',
                        style: TextStyle(color: GlassColors.neutral)),
                    const SizedBox(height: 8),
                    Text('Hạng ${licenseCode.toUpperCase()} · Yêu cầu đạt: ${result.passScore}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              if (result.failedCritical) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: GlassColors.danger.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: GlassColors.danger.withValues(alpha: 0.45)),
                  ),
                  child: const Text(
                    'Bài thi có câu hỏi điểm liệt không đạt yêu cầu.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: GlassColors.danger, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: GlassColors.warning.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: GlassColors.warning.withValues(alpha: 0.45)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.gavel, size: 18, color: GlassColors.warning),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Kết quả này KHÔNG PHẢI là chứng nhận sát hạch chính thức của cơ quan chức năng và KHÔNG có giá trị pháp lý.',
                        style: TextStyle(fontSize: 12, color: GlassColors.warning, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onClose,
                  child: const Text('ĐÓNG'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
