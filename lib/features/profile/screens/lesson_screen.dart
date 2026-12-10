import 'package:flutter/material.dart';

import '../../../core/layout.dart';
import '../../../core/theme/glass_theme.dart';
import '../../../data/offline_bank.dart';
import '../../practice/data/study_store.dart';
import '../../practice/screens/exam_launcher.dart';

/// Reads question numbers typed by the learner: "12, 45-50 7".
/// Numbers outside 1..[max] are ignored; a range is capped at 100 numbers.
List<int> parseQuestionNumbers(String text, {int max = 600}) {
  final out = <int>[];
  for (final part in text.split(RegExp(r'[,;\s]+'))) {
    if (part.isEmpty) continue;
    final range = RegExp(r'^(\d+)-(\d+)$').firstMatch(part);
    if (range != null) {
      var a = int.parse(range.group(1)!);
      var b = int.parse(range.group(2)!);
      if (a > b) (a, b) = (b, a);
      for (var n = a; n <= b && n - a < 100; n++) {
        if (n >= 1 && n <= max && !out.contains(n)) out.add(n);
      }
      continue;
    }
    final n = int.tryParse(part);
    if (n != null && n >= 1 && n <= max && !out.contains(n)) out.add(n);
  }
  return out;
}

/// One-field text dialog. It owns its controller, so the field stays valid
/// while the dialog animates closed.
Future<String?> showTextPrompt(
  BuildContext context, {
  required String title,
  String initial = '',
  String? label,
  String? hint,
  int maxLength = 60,
  int maxLines = 1,
  String action = 'Lưu',
  bool upperCase = false,
  Key? fieldKey,
}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _TextPrompt(
        title: title,
        initial: initial,
        label: label,
        hint: hint,
        maxLength: maxLength,
        maxLines: maxLines,
        action: action,
        upperCase: upperCase,
        fieldKey: fieldKey,
      ),
    );

class _TextPrompt extends StatefulWidget {
  const _TextPrompt({
    required this.title,
    required this.initial,
    required this.label,
    required this.hint,
    required this.maxLength,
    required this.maxLines,
    required this.action,
    required this.upperCase,
    required this.fieldKey,
  });
  final String title;
  final String initial;
  final String? label;
  final String? hint;
  final int maxLength;
  final int maxLines;
  final String action;
  final bool upperCase;
  final Key? fieldKey;

  @override
  State<_TextPrompt> createState() => _TextPromptState();
}

class _TextPromptState extends State<_TextPrompt> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: widget.fieldKey,
        controller: _controller,
        autofocus: true,
        maxLength: widget.maxLength,
        minLines: widget.maxLines > 1 ? 3 : 1,
        maxLines: widget.maxLines,
        textCapitalization: widget.upperCase ? TextCapitalization.characters : TextCapitalization.sentences,
        decoration: InputDecoration(labelText: widget.label, hintText: widget.hint),
        onSubmitted: widget.maxLines == 1 ? (v) => Navigator.pop(context, v) : null,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(onPressed: () => Navigator.pop(context, _controller.text), child: Text(widget.action)),
      ],
    );
  }
}

/// Asks for a name and a note, then creates a lesson. [numbers] fills it
/// directly (from a study session); otherwise the learner may start it from
/// one of their own lists. Returns the new lesson, or null if cancelled.
Future<Lesson?> showCreateLessonDialog(
  BuildContext context, {
  required StudyStore store,
  List<int>? numbers,
}) {
  return showDialog<Lesson>(
    context: context,
    builder: (_) => _CreateLessonDialog(store: store, numbers: numbers),
  );
}

class _CreateLessonDialog extends StatefulWidget {
  const _CreateLessonDialog({required this.store, this.numbers});
  final StudyStore store;
  final List<int>? numbers;

  @override
  State<_CreateLessonDialog> createState() => _CreateLessonDialogState();
}

class _CreateLessonDialogState extends State<_CreateLessonDialog> {
  final _title = TextEditingController();
  final _note = TextEditingController();
  String _source = 'empty';

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  List<int> get _numbers {
    if (widget.numbers != null) return widget.numbers!;
    switch (_source) {
      case 'saved':
        return widget.store.bookmarks();
      case 'wrong':
        return widget.store.wrongNow();
      default:
        return const [];
    }
  }

  void _create() {
    final lesson = widget.store.createLesson(_title.text, note: _note.text.trim(), numbers: _numbers);
    if (lesson == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã có ${StudyStore.maxLessons} bài học. Xóa bớt bài cũ để tạo bài mới.')),
      );
      return;
    }
    Navigator.pop(context, lesson);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.store;
    final sources = <(String, String)>[
      ('empty', 'Chưa có câu, thêm sau'),
      ('saved', 'Câu đã lưu (${s.bookmarks().length})'),
      ('wrong', 'Câu sai (${s.wrongNow().length})'),
    ];
    return AlertDialog(
      title: const Text('Tạo bài học'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const ValueKey('lesson-title'),
              controller: _title,
              autofocus: true,
              maxLength: Lesson.maxTitle,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Tên bài học', hintText: 'Ví dụ: Biển cấm cần nhớ'),
            ),
            TextField(
              key: const ValueKey('lesson-note'),
              controller: _note,
              minLines: 2,
              maxLines: 5,
              maxLength: Lesson.maxNote,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Ghi chú (không bắt buộc)'),
            ),
            if (widget.numbers != null)
              Text('Gồm ${widget.numbers!.length} câu đang chọn.', style: const TextStyle(color: GlassColors.neutral))
            else ...[
              const SizedBox(height: 4),
              const Text('Lấy câu hỏi từ', style: TextStyle(fontWeight: FontWeight.w700)),
              for (final (value, label) in sources)
                RadioListTile<String>(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: value,
                  groupValue: _source,
                  onChanged: (v) => setState(() => _source = v ?? 'empty'),
                  title: Text(label),
                ),
              Text(
                widget.store.isPro
                    ? 'Gói Pro: bài học giữ tới khi bạn xóa.'
                    : 'Bản miễn phí: bài học tự xóa sau 48 giờ. Gói Pro giữ tới khi bạn xóa.',
                style: const TextStyle(color: GlassColors.neutral, fontSize: 12.5),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(onPressed: _create, child: const Text('Tạo')),
      ],
    );
  }
}

/// Bottom sheet "Thêm vào bài học" used from a study session.
Future<void> showAddToLessonSheet(BuildContext context, {required StudyStore store, required int number}) async {
  final messenger = ScaffoldMessenger.of(context);
  final picked = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: const Color(0xFF111B2E),
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.7),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Text('Thêm câu $number vào bài học',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            ListTile(
              leading: const Icon(Icons.add_circle_outline, color: GlassColors.primary),
              title: const Text('Tạo bài học mới'),
              onTap: () => Navigator.pop(context, ''),
            ),
            for (final l in store.lessons)
              ListTile(
                leading: Icon(
                  l.numbers.contains(number) ? Icons.check_circle : Icons.menu_book_rounded,
                  color: l.numbers.contains(number) ? GlassColors.success : const Color(0xFFA855F7),
                ),
                title: Text(l.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text('${l.numbers.length} câu'),
                onTap: () => Navigator.pop(context, l.id),
              ),
          ],
        ),
      ),
    ),
  );
  if (picked == null || !context.mounted) return;
  if (picked.isEmpty) {
    final lesson = await showCreateLessonDialog(context, store: store, numbers: [number]);
    if (lesson != null) {
      messenger.showSnackBar(SnackBar(content: Text('Đã tạo bài "${lesson.title}" với câu $number.')));
    }
    return;
  }
  final added = store.addToLesson(picked, [number]);
  final title = store.lessonById(picked)?.title ?? '';
  messenger.showSnackBar(SnackBar(
    content: Text(added > 0 ? 'Đã thêm câu $number vào "$title".' : 'Câu $number đã có trong "$title".'),
  ));
}

/// One lesson: rename it, write a note, add or remove questions, study it.
class LessonScreen extends StatelessWidget {
  const LessonScreen({super.key, required this.lessonId, required this.bank, required this.store});

  final String lessonId;
  final OfflineBank bank;
  final StudyStore store;

  Future<String?> _ask(
    BuildContext context, {
    required String title,
    required String initial,
    required String label,
    int maxLength = Lesson.maxTitle,
    int maxLines = 1,
    String? hint,
  }) =>
      showTextPrompt(
        context,
        title: title,
        initial: initial,
        label: label,
        maxLength: maxLength,
        maxLines: maxLines,
        hint: hint,
      );

  Future<void> _addQuestions(BuildContext context, Lesson lesson) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF111B2E),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Thêm câu hỏi', style: TextStyle(fontWeight: FontWeight.w800))),
            ListTile(
              leading: const Icon(Icons.pin_rounded),
              title: const Text('Nhập số câu'),
              subtitle: const Text('Ví dụ: 12, 45-50'),
              onTap: () => Navigator.pop(context, 'type'),
            ),
            ListTile(
              leading: const Icon(Icons.bookmark_rounded, color: Color(0xFFA855F7)),
              title: Text('Câu đã lưu (${store.bookmarks().length})'),
              onTap: () => Navigator.pop(context, 'saved'),
            ),
            ListTile(
              leading: const Icon(Icons.error_outline_rounded, color: Color(0xFFEF4444)),
              title: Text('Câu sai (${store.wrongNow().length})'),
              onTap: () => Navigator.pop(context, 'wrong'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    List<int> numbers;
    if (choice == 'type') {
      final text =
          await _ask(context, title: 'Nhập số câu', initial: '', label: 'Số câu', hint: '12, 45-50', maxLength: 200);
      if (text == null) return;
      numbers = [
        for (final n in parseQuestionNumbers(text, max: bank.questions.length))
          if (bank.byNumber(n) != null) n,
      ];
    } else {
      numbers = choice == 'saved' ? store.bookmarks() : store.wrongNow();
    }
    final added = store.addToLesson(lesson.id, numbers);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(added > 0 ? 'Đã thêm $added câu.' : 'Không có câu mới để thêm.')),
      );
    }
  }

  static String _when(int ms) {
    final t = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(t.hour)}:${two(t.minute)} ngày ${two(t.day)}/${two(t.month)}';
  }

  Future<void> _delete(BuildContext context, Lesson lesson) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa bài học?'),
        content: Text('Bài "${lesson.title}" và ghi chú của nó sẽ bị xóa. Tiến độ từng câu vẫn giữ nguyên.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    store.deleteLesson(lesson.id);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
      child: AnimatedBuilder(
        animation: store,
        builder: (context, _) {
          final lesson = store.lessonById(lessonId);
          if (lesson == null) {
            return Scaffold(appBar: AppBar(), body: const Center(child: Text('Bài học đã bị xóa.')));
          }
          final progress = store.chapterProgress(lesson.numbers);
          return Scaffold(
            appBar: AppBar(
              title: Text(lesson.title, overflow: TextOverflow.ellipsis),
              actions: [
                IconButton(
                  tooltip: 'Đổi tên bài học',
                  icon: const Icon(Icons.edit_rounded),
                  onPressed: () async {
                    final t =
                        await _ask(context, title: 'Đổi tên bài học', initial: lesson.title, label: 'Tên bài học');
                    if (t != null) store.updateLesson(lesson.id, title: t);
                  },
                ),
                IconButton(
                  tooltip: 'Xóa bài học',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(context, lesson),
                ),
              ],
            ),
            body: ListView(
              padding: withBottomInset(context, const EdgeInsets.all(16)),
              children: [
                if (lesson.keepUntil != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: GlassColors.warning.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: GlassColors.warning.withValues(alpha: 0.5)),
                    ),
                    child: Text(
                      'Bài này tự xóa lúc ${_when(lesson.keepUntil!)}. Gói Pro giữ bài học tới khi bạn xóa.',
                      style: const TextStyle(color: GlassColors.warning, fontSize: 13),
                    ),
                  ),
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.sticky_note_2_rounded, color: GlassColors.warning),
                          const SizedBox(width: 8),
                          const Expanded(child: Text('Ghi chú', style: TextStyle(fontWeight: FontWeight.w800))),
                          TextButton(
                            onPressed: () async {
                              final n = await _ask(
                                context,
                                title: 'Ghi chú',
                                initial: lesson.note,
                                label: 'Ghi chú của bạn',
                                maxLength: Lesson.maxNote,
                                maxLines: 8,
                              );
                              if (n != null) store.updateLesson(lesson.id, note: n.trim());
                            },
                            child: Text(lesson.note.isEmpty ? 'Viết ghi chú' : 'Sửa'),
                          ),
                        ],
                      ),
                      Text(
                        lesson.note.isEmpty ? 'Chưa có ghi chú. Ghi lại mẹo nhớ, điều hay nhầm…' : lesson.note,
                        style: TextStyle(
                          color: lesson.note.isEmpty ? GlassColors.neutral : null,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => openStudySession(
                          context,
                          bank: bank,
                          store: store,
                          title: lesson.title,
                          numbers: lesson.numbers,
                          emptyMessage: 'Bài học chưa có câu nào. Bấm "Thêm câu".',
                        ),
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        icon: const Icon(Icons.school_rounded),
                        label: const Text('Ôn bài này'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () => _addQuestions(context, lesson),
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                      icon: const Icon(Icons.playlist_add_rounded),
                      label: const Text('Thêm câu'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  '${lesson.numbers.length} câu · đúng ${progress.correct} · đang sai ${progress.wrong}',
                  style: const TextStyle(color: GlassColors.neutral),
                ),
                const SizedBox(height: 8),
                for (final n in lesson.numbers)
                  if (bank.byNumber(n) case final q?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(14),
                        child: ListTile(
                          dense: true,
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor: switch (store.statOf(n).lastCorrect) {
                              true => GlassColors.success.withValues(alpha: 0.25),
                              false => GlassColors.danger.withValues(alpha: 0.25),
                              null => Colors.white12,
                            },
                            child: Text('$n', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                          ),
                          title: Text(q.prompt, maxLines: 2, overflow: TextOverflow.ellipsis),
                          trailing: IconButton(
                            tooltip: 'Bỏ câu này khỏi bài',
                            icon: const Icon(Icons.remove_circle_outline),
                            onPressed: () => store.removeFromLesson(lesson.id, n),
                          ),
                          onTap: () => openStudySession(
                            context,
                            bank: bank,
                            store: store,
                            title: lesson.title,
                            numbers: lesson.numbers,
                            startIndex: lesson.numbers.indexOf(n),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}
