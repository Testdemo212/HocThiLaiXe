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

  Future<void> _publish() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xuất bản?'),
        content: Text(
          '${_notices.length} quy định sẽ gửi tới mọi người dùng. '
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
    final error = await widget.publish(RemoteContent(notices: _notices, pricing: _pricing.text.trim()));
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
            const DisclaimerNote(
              'Bộ câu hỏi, đáp án, câu điểm liệt, số câu, thời gian và điểm đạt bị khóa theo văn bản chính thức '
              'và chỉ thay đổi khi phát hành bản app mới theo văn bản nhà nước. Màn quản trị không sửa được.',
              icon: Icons.lock_rounded,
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
