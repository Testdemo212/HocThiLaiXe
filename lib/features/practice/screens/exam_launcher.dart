import 'package:flutter/material.dart';

import '../../../core/widgets/common.dart';
import '../../../data/offline_bank.dart';
import '../data/study_store.dart';
import '../models/practice_exam_config.dart';
import 'exam_room_screen.dart';
import 'study_session_screen.dart';

/// Shows the structure of the exam that applies today and, if the learner
/// agrees, opens the exam room.
Future<void> launchExam(
  BuildContext context, {
  required OfflineBank bank,
  required StudyStore store,
  required List<BankQuestion> questions,
  required PracticeExamConfig config,
  required String label,
  int? setNumber,
  String? note,
}) async {
  final start = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(label),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${note == null ? 'Hạng ' : ''}${config.licenseCode}: ${config.questionCount} câu, '
              '${config.durationMinutes} phút, đạt từ ${config.passScore} câu.'),
          if (note != null) ...[
            const SizedBox(height: 8),
            Text(note, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 8),
          const Text('Sai câu điểm liệt là không đạt. Câu bỏ trống tính là sai. '
              'Hết giờ, bài tự nộp với các câu đã làm. Đáp án chỉ hiện sau khi nộp bài.'),
          const SizedBox(height: 8),
          const LegalBasisNote(),
          const SizedBox(height: 8),
          const DisclaimerNote(examDisclaimer),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Để sau'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Bắt đầu'),
        ),
      ],
    ),
  );
  if (start != true || !context.mounted) return;
  await Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => ExamRoomScreen(
        bank: bank,
        store: store,
        config: config,
        questions: questions,
        label: label,
        setNumber: setNumber,
      ),
    ),
  );
}

/// Opens a study session over [numbers], or tells the learner why it is empty.
void openStudySession(
  BuildContext context, {
  required OfflineBank bank,
  required StudyStore store,
  required String title,
  required List<int> numbers,
  String emptyMessage = 'Chưa có câu hỏi nào trong mục này.',
  int startIndex = 0,
  Map<int, int> answers = const {},
}) {
  if (numbers.isEmpty) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(emptyMessage)));
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => StudySessionScreen(
        title: title,
        bank: bank,
        store: store,
        numbers: numbers,
        startIndex: startIndex,
        initialAnswers: answers,
      ),
    ),
  );
}
