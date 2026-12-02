import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../data/offline_bank.dart';
import '../../practice/data/study_store.dart';
import '../../practice/logic/exam_builder.dart';
import '../../practice/screens/exam_launcher.dart';
import '../data/room_access.dart';
import '../data/room_quota.dart';
import '../logic/room_logic.dart';

/// Tab 3, "Thi đua". Plays a timed exam against simulated opponents (bots),
/// entirely on the device: no account and no server. Rooms with real people
/// need a backend and are not available yet.
class StudyRoomsScreen extends StatelessWidget {
  const StudyRoomsScreen({super.key, this.bank, this.store, this.quota, this.access, this.now});

  /// Injectable for tests; default to the bundled bank and the shared stores.
  final OfflineBank? bank;
  final StudyStore? store;
  final RoomQuota? quota;
  final RoomAccess? access;
  final DateTime? now;

  Future<(OfflineBank, StudyStore, RoomQuota, RoomAccess)> _load() async {
    final b = bank ?? await OfflineBank.load();
    final s = store ?? StudyStore.instance ?? await StudyStore.open();
    final q = quota ?? await RoomQuota.open();
    final a = access ?? await RoomAccess.open();
    return (b, s, q, a);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          const Text('Lớp Thi Đua', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text(
            'Thi thử cùng bạn thi ảo ngay trên máy, không cần mạng hay đăng nhập.',
            style: TextStyle(color: GlassColors.neutral),
          ),
          const SizedBox(height: 16),
          FutureBuilder<(OfflineBank, StudyStore, RoomQuota, RoomAccess)>(
            future: _load(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Không đọc được bộ câu hỏi đi kèm ứng dụng.');
              }
              final data = snapshot.data;
              // Static placeholder: IndexedStack keeps hidden tabs alive, so an
              // animated spinner would keep frames scheduled forever.
              if (data == null) return const Text('Đang tải bộ câu hỏi…');
              return _BotRoomCard(
                bank: data.$1,
                store: data.$2,
                quota: data.$3,
                access: data.$4,
                now: now,
              );
            },
          ),
          const SizedBox(height: 14),
          const _MultiplayerCard(),
        ],
      ),
    );
  }
}

class _BotRoomCard extends StatefulWidget {
  const _BotRoomCard({
    required this.bank,
    required this.store,
    required this.quota,
    required this.access,
    this.now,
  });

  final OfflineBank bank;
  final StudyStore store;
  final RoomQuota quota;
  final RoomAccess access;
  final DateTime? now;

  @override
  State<_BotRoomCard> createState() => _BotRoomCardState();
}

class _BotRoomCardState extends State<_BotRoomCard> {
  DateTime get _today => widget.now ?? DateTime.now();

  Future<void> _start(RoomRules rules) async {
    final store = widget.store;
    final startedAt = DateTime.now();
    await launchExam(
      context,
      bank: widget.bank,
      store: store,
      questions: ExamBuilder.random(widget.bank, rules.config, lastSeen: store.lastSeenAt),
      config: rules.config,
      label: roomExamLabel,
    );
    if (!mounted) return;
    // The exam room records a result only when the exam was submitted.
    final history = store.history;
    if (history.isEmpty) return;
    final record = history.first;
    if (record.label != roomExamLabel || record.at.isBefore(startedAt)) return;

    await widget.quota.consume(_today, limit: rules.dailyLimit);
    // Under 50% closes the room until a practice exam of this class is passed.
    final belowHalf = rules.isBelowHalf(record.correct);
    if (belowHalf) await widget.access.lockAt(record.at, rules.config.licenseCode);
    if (!mounted) return;
    setState(() {});

    final you = RoomPlayer(
      name: 'Bạn',
      correct: record.correct,
      seconds: record.seconds,
      passed: record.passed,
      isYou: true,
    );
    final ranked = rankPlayers([you, ...simulateBots(rules.config, Random())]);
    await showDialog<void>(
      context: context,
      builder: (_) => _RankingDialog(rules: rules, ranked: ranked, you: you, locked: belowHalf),
    );
  }

  /// A practice exam (not a room game). Passing it lifts the lock.
  Future<void> _unlockExam(RoomRules rules) => launchExam(
        context,
        bank: widget.bank,
        store: widget.store,
        questions: ExamBuilder.random(widget.bank, rules.config, lastSeen: widget.store.lastSeenAt),
        config: rules.config,
        label: 'Đề ngẫu nhiên',
      );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final rules = RoomRules.forLicenseOn(widget.store.license, _today);
        if (rules == null) return const SizedBox.shrink();
        final config = rules.config;
        final remaining = widget.quota.remainingOn(_today, limit: rules.dailyLimit);
        final lock = widget.access.activeLock(widget.store.history);
        final lockRules = lock == null ? null : RoomRules.forLicenseOn(lock.license, _today);
        return GlassCard(
          blur: 0,
          opacity: 0.12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.smart_toy_rounded, color: GlassColors.primary, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Phòng thi với bạn thi ảo · Hạng ${config.licenseCode}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${config.questionCount} câu · ${config.durationMinutes} phút · đạt từ ${config.passScore} câu. '
                'Dưới ${rules.halfThreshold} câu (50%) thì phòng bị khóa. '
                'Số câu và cách chấm như thi thật. Xếp hạng theo điểm, bằng điểm thì ai làm nhanh hơn.',
                style: const TextStyle(color: GlassColors.neutral, height: 1.45),
              ),
              const SizedBox(height: 6),
              Text(
                'Lượt hôm nay: $remaining/${rules.dailyLimit}',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: remaining == 0 ? GlassColors.danger : GlassColors.success,
                ),
              ),
              const SizedBox(height: 12),
              if (lock != null) ...[
                _LockBanner(lock: lock, rules: lockRules ?? rules),
                const SizedBox(height: 10),
              ],
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: (remaining == 0 || lock != null) ? null : () => _start(rules),
                  icon: Icon(lock != null ? Icons.lock_rounded : Icons.meeting_room_rounded),
                  label: Text(
                    lock != null
                        ? 'Phòng đang khóa'
                        : remaining == 0
                            ? 'Hết lượt hôm nay'
                            : 'Tạo phòng thi',
                  ),
                ),
              ),
              if (lock != null && lockRules != null) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _unlockExam(lockRules),
                    icon: const Icon(Icons.shuffle_rounded),
                    label: Text('Thi thử hạng ${lockRules.config.licenseCode} để mở khóa'),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              const Text(
                'Đổi hạng ở Trang chủ. Lượt chỉ tính khi bạn nộp bài.',
                style: TextStyle(color: GlassColors.neutral, fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LockBanner extends StatelessWidget {
  const _LockBanner({required this.lock, required this.rules});

  final RoomLock lock;
  final RoomRules rules;

  @override
  Widget build(BuildContext context) {
    final config = rules.config;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: GlassColors.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GlassColors.warning.withValues(alpha: 0.4)),
      ),
      child: Text(
        'Lần thi phòng gần nhất dưới 50% nên phòng bị khóa. Làm một bài thi thử hạng '
        '${lock.license} đạt (từ ${config.passScore}/${config.questionCount} câu, không sai câu điểm liệt) '
        'ở Trang chủ hoặc Ôn luyện để mở lại.',
        style: const TextStyle(height: 1.45),
      ),
    );
  }
}

class _RankingDialog extends StatelessWidget {
  const _RankingDialog({
    required this.rules,
    required this.ranked,
    required this.you,
    required this.locked,
  });

  final RoomRules rules;
  final List<RoomPlayer> ranked;
  final RoomPlayer you;
  final bool locked;

  String _clock(int seconds) =>
      '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final winner = roomWinner(ranked);
    final total = rules.config.questionCount;
    final headline = winner == null
        ? 'Chưa ai đạt trong phòng này.'
        : winner.isYou
            ? 'Bạn đứng đầu phòng!'
            : '${winner.name} đứng đầu phòng.';
    return AlertDialog(
      title: const Text('Kết quả phòng thi'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(headline, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            for (var i = 0; i < ranked.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(width: 24, child: Text('${i + 1}')),
                    Expanded(
                      child: Text(
                        ranked[i].isYou ? '${ranked[i].name} (bạn)' : ranked[i].name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: ranked[i].isYou ? FontWeight.w800 : FontWeight.w500,
                        ),
                      ),
                    ),
                    Text('${ranked[i].correct}/$total · ${_clock(ranked[i].seconds)}'),
                    const SizedBox(width: 6),
                    Icon(
                      ranked[i].passed ? Icons.check_circle_rounded : Icons.cancel_rounded,
                      size: 18,
                      color: ranked[i].passed ? GlassColors.success : GlassColors.danger,
                    ),
                  ],
                ),
              ),
            if (locked) ...[
              const SizedBox(height: 10),
              Text(
                'Bạn làm đúng dưới ${rules.halfThreshold} câu (50%) nên phòng thi bị khóa. '
                'Làm một bài thi thử hạng ${rules.config.licenseCode} đạt để mở lại.',
                style: const TextStyle(color: GlassColors.warning),
              ),
            ],
            const SizedBox(height: 10),
            const Text(
              'Bạn thi ảo chỉ mô phỏng để so điểm. Kết quả không thay thế kỳ sát hạch chính thức.',
              style: TextStyle(fontSize: 12, color: GlassColors.neutral),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
      ],
    );
  }
}

class _MultiplayerCard extends StatelessWidget {
  const _MultiplayerCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: GlassColors.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.groups_rounded, color: GlassColors.warning),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Phòng bạn bè bằng mã phòng cần máy chủ, chưa kết nối. Khi mở, cũng áp dụng khóa dưới 50%.',
              style: TextStyle(color: GlassColors.neutral, fontSize: 12.5),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: GlassColors.warning.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Sắp ra mắt',
              style: TextStyle(
                color: GlassColors.warning,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
