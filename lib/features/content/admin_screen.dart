import 'package:flutter/material.dart';

import '../../core/layout.dart';
import '../../core/theme/glass_theme.dart';
import '../../core/widgets/common.dart';
import '../../data/offline_bank.dart';
import 'remote_content.dart';

/// "Quản trị nội dung": admins (accounts listed in `admins/{uid}`) publish
/// new rules ("Quy định mới") and add or correct questions without a new app
/// release. Every entry must name its legal source. Nothing is saved on the
/// server until "Xuất bản".
class AdminScreen extends StatefulWidget {
  const AdminScreen({
    super.key,
    required this.bank,
    required this.initial,
    required this.publish,
    this.grantPro,
  });

  /// The bundled bank, to show what a question number holds today.
  final OfflineBank bank;
  final RemoteContent initial;
  final Future<String?> Function(RemoteContent content) publish;

  /// Activates Pro for an account until a date (null in tests).
  final Future<String?> Function(String uid, DateTime until)? grantPro;

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  late List<ContentNotice> _notices = [...widget.initial.notices];
  late List<QuestionPatch> _questions = [...widget.initial.questions];
  late final _pricing = TextEditingController(text: widget.initial.pricing);
  final _proUid = TextEditingController();
  int _proMonths = 6;

  @override
  void dispose() {
    _pricing.dispose();
    _proUid.dispose();
    super.dispose();
  }

  Future<void> _grant() async {
    final uid = _proUid.text.trim();
    if (uid.length < 10) return _say('Nhập mã tài khoản (người dùng xem ở Cá nhân → Dữ liệu trên máy).');
    final now = DateTime.now();
    final until = DateTime(now.year, now.month + _proMonths, now.day, 23, 59);
    setState(() => _busy = true);
    final error = await widget.grantPro!(uid, until);
    if (!mounted) return;
    setState(() => _busy = false);
    _say(error ?? 'Đã kích hoạt Pro đến ${until.day}/${until.month}/${until.year}.');
  }

  bool _dirty = false;
  bool _busy = false;

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _editNotice([ContentNotice? old]) async {
    final n = await showDialog<ContentNotice>(context: context, builder: (_) => _NoticeDialog(old: old));
    if (n == null) return;
    setState(() {
      _notices = [
        for (final x in _notices)
          if (x.id != n.id) x,
        n
      ];
      _dirty = true;
    });
  }

  Future<void> _editQuestion([QuestionPatch? old]) async {
    final q = await showDialog<QuestionPatch>(
      context: context,
      builder: (_) => _QuestionDialog(old: old, bank: widget.bank),
    );
    if (q == null) return;
    setState(() {
      _questions = [
        for (final x in _questions)
          if (x.number != q.number) x,
        q
      ]..sort((a, b) => a.number.compareTo(b.number));
      _dirty = true;
    });
  }

  Future<void> _publish() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xuất bản?'),
        content: Text(
          '${_notices.length} quy định và ${_questions.length} câu hỏi sẽ gửi tới mọi người dùng. '
          'Thông báo hiện ngay; câu hỏi áp dụng từ lần mở ứng dụng sau. '
          'Chỉ xuất bản nội dung đã đối chiếu văn bản chính thức.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xuất bản')),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    final error =
        await widget.publish(RemoteContent(notices: _notices, questions: _questions, pricing: _pricing.text.trim()));
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (error == null) _dirty = false;
    });
    _say(error ?? 'Đã xuất bản.');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
      child: Scaffold(
        appBar: AppBar(title: const Text('Quản trị nội dung')),
        body: ListView(
          padding: withBottomInset(context, const EdgeInsets.all(16)),
          children: [
            const DisclaimerNote(
              'Mỗi quy định và câu hỏi phải ghi rõ văn bản gốc (số hiệu, điều, phụ lục). '
              'Không đăng nội dung chưa đối chiếu văn bản chính thức.',
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(child: SectionTitle('Quy định mới', icon: Icons.campaign_rounded)),
                TextButton.icon(
                  key: const ValueKey('admin-add-notice'),
                  onPressed: _editNotice,
                  icon: const Icon(Icons.add),
                  label: const Text('Thêm'),
                ),
              ],
            ),
            if (_notices.isEmpty) const Text('Chưa có.', style: TextStyle(color: GlassColors.neutral)),
            for (final n in _notices)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(n.title),
                subtitle: Text('Căn cứ: ${n.source}', maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () => _editNotice(n),
                trailing: IconButton(
                  tooltip: 'Xóa',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => setState(() {
                    _notices = [
                      for (final x in _notices)
                        if (x.id != n.id) x
                    ];
                    _dirty = true;
                  }),
                ),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(child: SectionTitle('Câu hỏi bổ sung / sửa', icon: Icons.quiz_rounded)),
                TextButton.icon(
                  key: const ValueKey('admin-add-question'),
                  onPressed: _editQuestion,
                  icon: const Icon(Icons.add),
                  label: const Text('Thêm'),
                ),
              ],
            ),
            if (_questions.isEmpty) const Text('Chưa có.', style: TextStyle(color: GlassColors.neutral)),
            for (final q in _questions)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(radius: 18, child: Text('${q.number}', style: const TextStyle(fontSize: 11))),
                title: Text(q.prompt, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  '${widget.bank.byNumber(q.number) == null ? 'Câu mới' : 'Sửa câu có sẵn'}'
                  '${q.critical ? ' · điểm liệt' : ''} · ${q.source}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => _editQuestion(q),
                trailing: IconButton(
                  tooltip: 'Xóa',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => setState(() {
                    _questions = [
                      for (final x in _questions)
                        if (x.number != q.number) x
                    ];
                    _dirty = true;
                  }),
                ),
              ),
            const SizedBox(height: 14),
            const SectionTitle('Giá gói Pro', icon: Icons.sell_rounded),
            TextField(
              controller: _pricing,
              maxLength: 200,
              onChanged: (_) => setState(() => _dirty = true),
              decoration: const InputDecoration(hintText: 'Ví dụ: 49.000 ₫ / 6 tháng (hiện ở màn Gói Pro)'),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const ValueKey('admin-publish'),
              onPressed: _busy || !_dirty ? null : _publish,
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              icon: const Icon(Icons.cloud_upload_rounded),
              label: Text(_dirty ? 'Xuất bản' : 'Không có thay đổi'),
            ),
            if (widget.grantPro != null) ...[
              const SizedBox(height: 28),
              const SectionTitle('Kích hoạt gói Pro', icon: Icons.workspace_premium_rounded),
              const SizedBox(height: 6),
              const Text(
                'Sau khi người dùng thanh toán, nhập mã tài khoản của họ (họ xem ở Cá nhân → Dữ liệu trên máy).',
                style: TextStyle(color: GlassColors.neutral, fontSize: 12.5),
              ),
              TextField(
                key: const ValueKey('pro-uid'),
                controller: _proUid,
                decoration: const InputDecoration(labelText: 'Mã tài khoản'),
              ),
              DropdownButton<int>(
                value: _proMonths,
                items: [
                  for (final m in const [1, 3, 6, 12, 24]) DropdownMenuItem(value: m, child: Text('$m tháng')),
                ],
                onChanged: (v) => setState(() => _proMonths = v ?? 6),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : _grant,
                icon: const Icon(Icons.verified_rounded),
                label: const Text('Kích hoạt Pro'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _NoticeDialog extends StatefulWidget {
  const _NoticeDialog({this.old});
  final ContentNotice? old;

  @override
  State<_NoticeDialog> createState() => _NoticeDialogState();
}

class _NoticeDialogState extends State<_NoticeDialog> {
  late final _title = TextEditingController(text: widget.old?.title);
  late final _body = TextEditingController(text: widget.old?.body);
  late final _source = TextEditingController(text: widget.old?.source);
  late final _url = TextEditingController(text: widget.old?.url);
  late final _date = TextEditingController(text: widget.old?.date);
  String? _error;

  @override
  void dispose() {
    for (final c in [_title, _body, _source, _url, _date]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    final url = _url.text.trim();
    if (_title.text.trim().isEmpty || _source.text.trim().isEmpty) {
      return setState(() => _error = 'Cần tiêu đề và văn bản căn cứ.');
    }
    if (url.isNotEmpty && !url.startsWith('https://')) {
      return setState(() => _error = 'Đường dẫn phải bắt đầu bằng https://');
    }
    Navigator.pop(
      context,
      ContentNotice(
        id: widget.old?.id ?? 'n${DateTime.now().millisecondsSinceEpoch}',
        title: _title.text.trim(),
        body: _body.text.trim(),
        source: _source.text.trim(),
        url: url,
        date: _date.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.old == null ? 'Thêm quy định' : 'Sửa quy định'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                key: const ValueKey('notice-title'),
                controller: _title,
                maxLength: 120,
                decoration: const InputDecoration(labelText: 'Tiêu đề')),
            TextField(
                controller: _body,
                minLines: 3,
                maxLines: 8,
                maxLength: 1500,
                decoration: const InputDecoration(labelText: 'Nội dung')),
            TextField(
                key: const ValueKey('notice-source'),
                controller: _source,
                maxLength: 200,
                decoration:
                    const InputDecoration(labelText: 'Văn bản căn cứ (bắt buộc)', hintText: 'Thông tư …, Điều …')),
            TextField(
                controller: _date,
                maxLength: 20,
                decoration: const InputDecoration(labelText: 'Áp dụng từ ngày', hintText: '01/03/2027')),
            TextField(
                controller: _url,
                maxLength: 300,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(labelText: 'Đường dẫn văn bản gốc (https)')),
            if (_error != null) Text(_error!, style: const TextStyle(color: GlassColors.danger)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(key: const ValueKey('notice-save'), onPressed: _save, child: const Text('Lưu')),
      ],
    );
  }
}

class _QuestionDialog extends StatefulWidget {
  const _QuestionDialog({this.old, required this.bank});
  final QuestionPatch? old;
  final OfflineBank bank;

  @override
  State<_QuestionDialog> createState() => _QuestionDialogState();
}

class _QuestionDialogState extends State<_QuestionDialog> {
  late final _number = TextEditingController(text: widget.old?.number.toString());
  late final _prompt = TextEditingController(text: widget.old?.prompt);
  late final _source = TextEditingController(text: widget.old?.source);
  late final List<TextEditingController> _options = [
    for (var i = 0; i < 4; i++)
      TextEditingController(text: (widget.old?.options.length ?? 0) > i ? widget.old!.options[i] : ''),
  ];
  late int _chapter = widget.old?.chapter ?? 1;
  late int _answer = widget.old?.answer ?? 0;
  late bool _critical = widget.old?.critical ?? false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_number, _prompt, _source, ..._options]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Fills the form from the question the app ships with that number.
  void _loadExisting() {
    final n = int.tryParse(_number.text.trim());
    final q = n == null ? null : widget.bank.byNumber(n);
    if (q == null) return setState(() => _error = 'Chưa có câu số này: đây sẽ là câu mới.');
    setState(() {
      _error = null;
      _prompt.text = q.prompt;
      _chapter = q.chapter;
      _answer = q.answer;
      _critical = widget.bank.isCritical(q.number);
      for (var i = 0; i < 4; i++) {
        _options[i].text = i < q.options.length ? q.options[i] : '';
      }
    });
  }

  void _save() {
    // Keep the gaps between filled options (only trailing blanks are dropped),
    // so "A, C filled" is refused instead of shifting the answer.
    final raw = [for (final c in _options) c.text.trim()];
    while (raw.isNotEmpty && raw.last.isEmpty) {
      raw.removeLast();
    }
    final options = raw;
    final patch = QuestionPatch.fromJson({
      'n': int.tryParse(_number.text.trim()),
      'c': _chapter,
      'p': _prompt.text,
      'o': options,
      'a': _answer,
      'k': _critical,
      's': _source.text,
    });
    if (patch == null) {
      return setState(() => _error =
          'Kiểm tra lại: số câu, nội dung, 2–4 phương án liền nhau, đáp án nằm trong các phương án, văn bản căn cứ.');
    }
    Navigator.pop(context, patch);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.old == null ? 'Thêm / sửa câu hỏi' : 'Sửa câu ${widget.old!.number}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('q-number'),
                    controller: _number,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Số câu'),
                  ),
                ),
                TextButton(onPressed: _loadExisting, child: const Text('Lấy câu có sẵn')),
              ],
            ),
            DropdownButton<int>(
              isExpanded: true,
              value: _chapter,
              items: [
                for (final e in OfflineBank.chapterShortNames.entries)
                  DropdownMenuItem(
                      value: e.key, child: Text('Chương ${e.key}: ${e.value}', overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (v) => setState(() => _chapter = v ?? 1),
            ),
            TextField(
                key: const ValueKey('q-prompt'),
                controller: _prompt,
                minLines: 2,
                maxLines: 6,
                decoration: const InputDecoration(labelText: 'Nội dung câu hỏi')),
            for (var i = 0; i < 4; i++)
              Row(
                children: [
                  Radio<int>(value: i, groupValue: _answer, onChanged: (v) => setState(() => _answer = v ?? 0)),
                  Expanded(
                    child: TextField(
                      key: ValueKey('q-option-$i'),
                      controller: _options[i],
                      decoration:
                          InputDecoration(labelText: 'Phương án ${BankQuestion.labels[i]}${i >= 2 ? ' (nếu có)' : ''}'),
                    ),
                  ),
                ],
              ),
            const Text('Chọn nút tròn ở phương án đúng.', style: TextStyle(color: GlassColors.neutral, fontSize: 12)),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _critical,
              onChanged: (v) => setState(() => _critical = v ?? false),
              title: const Text('Câu điểm liệt'),
            ),
            TextField(
                key: const ValueKey('q-source'),
                controller: _source,
                maxLength: 200,
                decoration: const InputDecoration(labelText: 'Văn bản căn cứ (bắt buộc)')),
            if (_error != null) Text(_error!, style: const TextStyle(color: GlassColors.danger)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(key: const ValueKey('q-save'), onPressed: _save, child: const Text('Lưu')),
      ],
    );
  }
}
