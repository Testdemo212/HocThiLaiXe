import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/layout.dart';
import '../../../core/theme/glass_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../data/offline_bank.dart';
import '../../practice/data/study_store.dart';
import '../../practice/screens/exam_room_screen.dart';
import '../data/room_service.dart';
import '../logic/room_logic.dart';
import 'room_rules.dart';

/// Waiting room, exam and ranking of one online friend room.
class RoomLobbyScreen extends StatefulWidget {
  const RoomLobbyScreen({
    super.key,
    required this.code,
    required this.bank,
    required this.store,
    required this.backend,
  });

  final String code;
  final OfflineBank bank;
  final StudyStore store;
  final RoomBackend backend;

  @override
  State<RoomLobbyScreen> createState() => _RoomLobbyScreenState();
}

class _RoomLobbyScreenState extends State<RoomLobbyScreen> {
  // One subscription each for the whole screen: the server streams are
  // broadcast and do not replay the last value to a late listener.
  StreamSubscription<OnlineRoom?>? _roomSub;
  StreamSubscription<List<RoomResult>>? _resultsSub;
  OnlineRoom? _roomData;
  bool _roomLoaded = false;
  bool _roomFailed = false;
  List<RoomResult> _results = const [];
  int _resultRetries = 0;
  bool _examOpen = false;
  bool _autoOpened = false;
  bool _busy = false;
  bool _submittedHere = false;
  Timer? _ticker;

  String? get _me => widget.backend.uid;

  String? _setKey;
  int? _set;

  int? _setOf(OnlineRoom room) {
    final key = room.questions.join('-');
    if (key != _setKey) {
      _setKey = key;
      _set = room.setNumberIn(widget.bank);
    }
    return _set;
  }

  void _listenResults() {
    _resultsSub?.cancel();
    _resultsSub = widget.backend.watchResults(widget.code).listen(
      (r) {
        _resultRetries = 0;
        if (mounted) setState(() => _results = r);
      },
      onError: (Object _) {
        // For example read refused for a moment right after joining: retry.
        if (!mounted || _resultRetries >= 3) return;
        _resultRetries++;
        Future<void>.delayed(const Duration(seconds: 3), () {
          if (mounted) _listenResults();
        });
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _roomSub = widget.backend.watch(widget.code).listen(
      (room) {
        // Remember an open room so the learner can come back to it; forget
        // one that is gone, finished, or that they left.
        final me = widget.backend.uid;
        final keep = room != null && !room.finished && me != null && room.members.contains(me);
        widget.store
            .setLastRoom(keep ? widget.code : (widget.store.lastRoom == widget.code ? null : widget.store.lastRoom));
        if (mounted) {
          setState(() {
            _roomData = room;
            _roomLoaded = true;
            _roomFailed = false;
          });
        }
      },
      onError: (Object _) {
        if (mounted) setState(() => _roomFailed = true);
      },
    );
    _listenResults();
    // Re-evaluates "time is up" for the leader's finish button.
    _ticker = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _roomSub?.cancel();
    _resultsSub?.cancel();
    super.dispose();
  }

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _run(Future<RoomOutcome> Function() action, {String? done, bool popAfter = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final outcome = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!outcome.ok) {
      _say(outcome.message!);
      return;
    }
    if (done != null) _say(done);
    if (popAfter) Navigator.of(context).pop();
  }

  Future<void> _openExam(OnlineRoom room) async {
    if (_examOpen) return;
    final questions = [
      for (final n in room.questions)
        if (widget.bank.byNumber(n) case final q?) q,
    ];
    if (questions.length != room.questions.length) {
      _say('Bộ câu hỏi trên máy khác với đề của phòng. Hãy cập nhật ứng dụng bản mới nhất.');
      return;
    }
    _examOpen = true;
    final rules = RoomRules(config: room.config);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ExamRoomScreen(
          bank: widget.bank,
          store: widget.store,
          config: room.config,
          questions: questions,
          label: friendRoomLabel,
          deadline: room.deadline,
          onSubmitted: (record) async {
            _submittedHere = true;
            if (rules.isBelowHalf(record.correct)) widget.store.lockRooms();
            final outcome = await widget.backend.submit(room.code, record, room.minutes * 60);
            if (!outcome.ok) _say('Chưa gửi được kết quả lên phòng: ${outcome.message}');
          },
        ),
      ),
    );
    _examOpen = false;
    if (mounted) setState(() {});
  }

  Future<void> _confirm({
    required String title,
    required String body,
    required String action,
    required Future<void> Function() onYes,
  }) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Không')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    );
    if (ok == true) await onYes();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: GlassColors.bgGradient),
      child: Scaffold(
        appBar: AppBar(
          title: Text('Phòng ${widget.code}'),
          actions: [
            IconButton(
              key: const ValueKey('room-rules'),
              tooltip: 'Luật phòng thi',
              icon: const Icon(Icons.rule_rounded),
              onPressed: () => showRoomRules(context),
            ),
          ],
        ),
        body: _body(),
      ),
    );
  }

  Widget _body() {
    if (_roomFailed && _roomData == null) {
      return const _Centered('Không đọc được phòng. Kiểm tra mạng rồi mở lại.');
    }
    if (!_roomLoaded) return const _Centered('Đang mở phòng…');
    final room = _roomData;
    if (room == null) return const _Centered('Phòng đã bị trưởng phòng hủy.');
    final me = _me;
    if (me == null || !room.members.contains(me)) {
      return const _Centered('Bạn không còn ở trong phòng này.');
    }
    final results = _results;
    final mine = results.any((r) => r.uid == me) || _submittedHere;
    final deadline = room.deadline;
    final timeUp = deadline != null && DateTime.now().isAfter(deadline);
    if (room.running && !mine && !timeUp && !_autoOpened) {
      _autoOpened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openExam(room);
      });
    }
    return ListView(
      padding: withBottomInset(context, const EdgeInsets.all(16)),
      children: [
        _CodeCard(room: room, setNumber: _setOf(room)),
        const SizedBox(height: 12),
        if (room.waiting) ..._waiting(room, me) else ..._started(room, me, results, mine, timeUp),
        const SizedBox(height: 16),
        const DisclaimerNote(
          'Phòng thi bạn bè để luyện tập cùng nhau. Kết quả không có giá trị thay thế kỳ sát hạch chính thức.',
        ),
      ],
    );
  }

  List<Widget> _waiting(OnlineRoom room, String me) {
    final leader = room.leader == me;
    final session = RoomSession(roomId: room.code, leaderLicense: room.license);
    final blocked = session.startBlockedMessage(room.members.length);
    return [
      _MembersCard(room: room, me: me),
      const SizedBox(height: 12),
      if (leader) ...[
        FilledButton.icon(
          key: const ValueKey('room-start'),
          onPressed: _busy || blocked != null
              ? null
              : () => _confirm(
                    title: 'Bắt đầu thi?',
                    body:
                        'Mọi người trong phòng vào thi cùng lúc, cùng một đề. Sau khi bắt đầu không ai vào thêm được.',
                    action: 'Bắt đầu',
                    onYes: () => _run(() => widget.backend.start(room.code)),
                  ),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Text('Bắt đầu thi'),
        ),
        if (blocked != null) ...[
          const SizedBox(height: 6),
          Text(blocked, style: const TextStyle(color: GlassColors.warning, fontSize: 12.5)),
        ],
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: _busy
              ? null
              : () => _confirm(
                    title: 'Hủy phòng?',
                    body:
                        'Phòng bị xóa và mọi người trong phòng sẽ ra ngoài. Lượt tạo phòng hôm nay không được trả lại.',
                    action: 'Hủy phòng',
                    onYes: () => _run(() => widget.backend.delete(room.code), done: 'Đã hủy phòng.', popAfter: true),
                  ),
          style: TextButton.styleFrom(foregroundColor: GlassColors.danger),
          icon: const Icon(Icons.delete_outline),
          label: const Text('Hủy phòng'),
        ),
      ] else ...[
        const Text(
          'Đang chờ trưởng phòng bắt đầu. Khi bắt đầu, bài thi tự mở trên máy bạn.',
          style: TextStyle(color: GlassColors.neutral, height: 1.4),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed:
              _busy ? null : () => _run(() => widget.backend.leave(room.code), done: 'Đã rời phòng.', popAfter: true),
          icon: const Icon(Icons.logout),
          label: const Text('Rời phòng'),
        ),
      ],
    ];
  }

  List<Widget> _started(OnlineRoom room, String me, List<RoomResult> results, bool mine, bool timeUp) {
    final leader = room.leader == me;
    final everyoneDone = results.length >= room.members.length;
    final deadline = room.deadline;
    return [
      if (room.running && !mine && !timeUp)
        FilledButton.icon(
          onPressed: () => _openExam(room),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          icon: const Icon(Icons.edit_note_rounded),
          label: const Text('Vào làm bài'),
        )
      else if (room.running)
        Text(
          mine ? 'Bạn đã nộp bài. Kết quả cập nhật khi mọi người nộp.' : 'Đã hết giờ làm bài.',
          style: const TextStyle(color: GlassColors.neutral),
        )
      else
        const Text('Phòng đã kết thúc.', style: TextStyle(fontWeight: FontWeight.w700)),
      if (room.running && deadline != null && !timeUp) ...[
        const SizedBox(height: 6),
        Text(
          'Hết giờ lúc ${_hm(deadline)}.',
          style: const TextStyle(color: GlassColors.neutral, fontSize: 12.5),
        ),
      ],
      const SizedBox(height: 12),
      _Leaderboard(room: room, me: me, results: results),
      if (widget.store.roomLocked) ...[
        const SizedBox(height: 10),
        const Text(roomLockedMessage, style: TextStyle(color: GlassColors.warning, height: 1.4)),
      ],
      if (leader && room.running && (everyoneDone || timeUp)) ...[
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _busy ? null : () => _run(() => widget.backend.finish(room.code), done: 'Đã kết thúc phòng.'),
          icon: const Icon(Icons.flag_rounded),
          label: const Text('Kết thúc phòng'),
        ),
      ],
    ];
  }

  static String _hm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}

class _Centered extends StatelessWidget {
  const _Centered(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(text, textAlign: TextAlign.center),
        ),
      );
}

class _CodeCard extends StatelessWidget {
  const _CodeCard({required this.room, required this.setNumber});
  final OnlineRoom room;
  final int? setNumber;

  @override
  Widget build(BuildContext context) {
    final c = room.config;
    return GlassCard(
      blur: 0,
      child: Column(
        children: [
          const Text('Mã phòng', style: TextStyle(color: GlassColors.neutral)),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SelectableText(
                room.code,
                style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 6),
              ),
              IconButton(
                tooltip: 'Chép mã phòng',
                icon: const Icon(Icons.copy_rounded),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: room.code));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đã chép mã phòng. Gửi cho bạn cùng ôn để vào phòng.')),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${setNumber == null ? 'Đề ngẫu nhiên' : 'Bộ đề số $setNumber'} · Hạng ${c.licenseCode}\n'
            '${c.questionCount} câu · ${c.durationMinutes} phút · đạt từ ${c.passScore} câu',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          const Text(
            'Cùng một đề cho cả phòng. Người đạt xếp trước, rồi theo số câu đúng, bằng nhau thì ai nhanh hơn xếp trên.',
            textAlign: TextAlign.center,
            style: TextStyle(color: GlassColors.neutral, fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 8),
          const LegalBasisNote(),
        ],
      ),
    );
  }
}

class _MembersCard extends StatelessWidget {
  const _MembersCard({required this.room, required this.me});
  final OnlineRoom room;
  final String me;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Trong phòng ${room.members.length}/${RoomSession.maxMembers} người',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final uid in room.members)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(
                    uid == room.leader ? Icons.workspace_premium_rounded : Icons.person_rounded,
                    color: uid == room.leader ? GlassColors.warning : GlassColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${room.nameOf(uid)}${uid == me ? ' (bạn)' : ''}${uid == room.leader ? ' · trưởng phòng' : ''}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Leaderboard extends StatelessWidget {
  const _Leaderboard({required this.room, required this.me, required this.results});
  final OnlineRoom room;
  final String me;
  final List<RoomResult> results;

  static String _clock(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final ranked = rankResults(results, passScore: room.pass);
    final waiting = [
      for (final uid in room.members)
        if (!results.any((r) => r.uid == uid)) uid,
    ];
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.leaderboard_rounded, color: GlassColors.warning),
              SizedBox(width: 8),
              Text('Kết quả luyện tập', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 8),
          if (ranked.isEmpty) const Text('Chưa ai nộp bài.', style: TextStyle(color: GlassColors.neutral)),
          for (final (place, r) in ranked)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text('$place', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${room.nameOf(r.uid)}${r.uid == me ? ' (bạn)' : ''}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: r.uid == me ? FontWeight.w800 : FontWeight.w500),
                        ),
                        Text(
                          r.passed(room.pass)
                              ? 'Đạt'
                              : r.failedCritical
                                  ? 'Không đạt · sai câu điểm liệt'
                                  : 'Không đạt',
                          style: TextStyle(
                            fontSize: 12,
                            color: r.passed(room.pass) ? GlassColors.success : GlassColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text('${r.correct}/${room.questions.length}', style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(width: 10),
                  Text(_clock(r.seconds), style: const TextStyle(color: GlassColors.neutral)),
                ],
              ),
            ),
          if (waiting.isNotEmpty && room.running) ...[
            const Divider(height: 18),
            Text(
              'Đang làm: ${waiting.map(room.nameOf).join(', ')}',
              style: const TextStyle(color: GlassColors.neutral, fontSize: 12.5),
            ),
          ],
        ],
      ),
    );
  }
}
