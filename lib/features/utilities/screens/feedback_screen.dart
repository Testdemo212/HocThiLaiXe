import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/brand.dart';
import '../../../core/theme/glass_theme.dart';
import '../../../core/url_opener.dart';
import '../logic/feedback_draft.dart';
import '../../../core/layout.dart';

/// Writes a feedback message and hands it to the mail app. When no support
/// mailbox is configured the same text opens a prefilled issue on the public
/// tracker. The app never sends anything by itself.
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({
    super.key,
    this.supportEmail = Brand.supportEmail,
    this.opener = openExternal,
  });

  final String supportEmail;
  final UrlOpener opener;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _controller = TextEditingController();
  FeedbackKind _kind = FeedbackKind.idea;

  bool get _hasMailbox => widget.supportEmail.trim().isNotEmpty;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  FeedbackDraft get _draft => FeedbackDraft(kind: _kind, message: _controller.text);

  void _toast(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _send() async {
    final draft = _draft;
    if (draft.isEmpty) {
      _toast('Hãy nhập nội dung trước khi gửi.');
      return;
    }
    final uri = draft.mailto(widget.supportEmail) ?? draft.issueUri();
    final ok = await widget.opener(uri);
    if (!ok && mounted) {
      _toast('Không mở được ứng dụng thư. Hãy sao chép nội dung và gửi thủ công.');
    }
  }

  Future<void> _copy() async {
    final draft = _draft;
    if (draft.isEmpty) {
      _toast('Chưa có nội dung để sao chép.');
      return;
    }
    await Clipboard.setData(ClipboardData(text: '${draft.subject}\n\n${draft.body}'));
    if (mounted) _toast('Đã sao chép nội dung.');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Góp ý & báo lỗi'), backgroundColor: Colors.transparent),
        body: ListView(
          padding: withBottomInset(context, const EdgeInsets.fromLTRB(16, 4, 16, 24)),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final kind in FeedbackKind.values)
                  ChoiceChip(
                    key: ValueKey('kind-${kind.name}'),
                    label: Text(kind.label),
                    selected: _kind == kind,
                    onSelected: (_) => setState(() => _kind = kind),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              minLines: 6,
              maxLines: 10,
              maxLength: 1000,
              decoration: InputDecoration(
                hintText: _kind == FeedbackKind.wrongQuestion
                    ? 'Ghi số câu hỏi và điều bạn thấy chưa đúng.'
                    : 'Nhập nội dung của bạn.',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _send,
              icon: Icon(_hasMailbox ? Icons.email_rounded : Icons.open_in_new_rounded),
              label: Text(_hasMailbox ? 'Gửi bằng email' : 'Gửi qua trang góp ý (GitHub)'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _copy,
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Sao chép nội dung'),
            ),
            const SizedBox(height: 12),
            Text(
              _hasMailbox
                  ? 'Ứng dụng thư của bạn sẽ mở với nội dung đã điền sẵn, bạn kiểm tra rồi bấm gửi. '
                      'Không có dữ liệu cá nhân nào được tự động đính kèm.'
                  : 'Chưa cấu hình email hỗ trợ nên nội dung sẽ mở trên trang góp ý công khai của dự án '
                      '(cần tài khoản GitHub). Bạn cũng có thể sao chép nội dung và gửi cách khác. '
                      'Không có dữ liệu cá nhân nào được tự động đính kèm.',
              style: const TextStyle(color: GlassColors.neutral, fontSize: 12.5, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
