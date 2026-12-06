import 'package:flutter/material.dart';

import '../../../core/theme/glass_theme.dart';
import '../../../core/widgets/common.dart';
import '../../../data/offline_bank.dart';
import '../../auth/data/auth_service.dart';
import '../../auth/screens/login_screen.dart';
import '../../practice/data/study_store.dart';
import '../../practice/logic/exam_builder.dart';
import '../../practice/screens/exam_history_screen.dart';
import '../../practice/screens/exam_launcher.dart';
import '../../study_rooms/logic/room_logic.dart';

/// Tab 3, "Cá nhân": solo competition exam under room scoring rules, saved
/// lessons and history, help, and the optional account. Signing in is never
/// needed for learning or practising; it is only needed to enter an online room.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.bank, this.store, this.now});

  /// Injectable for tests; default to the bundled bank and the shared store.
  final OfflineBank? bank;
  final StudyStore? store;
  final DateTime? now;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final Future<(OfflineBank, StudyStore)> _data = _load();
  bool _isSigningOut = false;
  bool _isOpeningLogin = false;

  Future<(OfflineBank, StudyStore)> _load() async {
    final b = widget.bank ?? await OfflineBank.load();
    final s = widget.store ?? StudyStore.instance ?? await StudyStore.open();
    return (b, s);
  }

  DateTime get _today => widget.now ?? DateTime.now();

  Future<void> _openLogin() async {
    if (_isOpeningLogin) return;
    _isOpeningLogin = true;
    try {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } finally {
      _isOpeningLogin = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _signOut() async {
    setState(() => _isSigningOut = true);
    final outcome = await AuthService.instance.signOut();
    if (!mounted) return;
    setState(() => _isSigningOut = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(outcome.ok ? 'Đã đăng xuất tài khoản.' : (outcome.message ?? 'Không thể đăng xuất.'))),
    );
  }

  bool _isDeleting = false;

  Future<void> _deleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa tài khoản?'),
        content: const Text(
          'Tài khoản đăng nhập và bản sao lưu tiến độ trên máy chủ sẽ bị xóa vĩnh viễn, không lấy lại được. '
          'Dữ liệu ôn luyện trên máy này vẫn giữ; muốn xóa luôn, dùng nút "Xóa dữ liệu ôn luyện trên máy".',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa tài khoản'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _isDeleting = true);
    final outcome = await AuthService.instance.deleteAccount();
    if (!mounted) return;
    setState(() => _isDeleting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(outcome.ok ? (outcome.note ?? 'Đã xóa tài khoản.') : (outcome.message ?? 'Chưa xóa được.'))),
    );
  }

  Future<void> _startSolo(OfflineBank bank, StudyStore store, RoomRules rules) async {
    final startedAt = DateTime.now();
    await launchExam(
      context,
      bank: bank,
      store: store,
      questions: ExamBuilder.random(
        bank,
        rules.config,
        lastSeen: store.lastSeenAt,
        timesTaken: store.timesTakenOf,
        avoid: store.examSignatures,
      ),
      config: rules.config,
      label: roomExamLabel,
    );
    if (!mounted) return;
    // The exam room records a result only when the exam was submitted.
    final history = store.history;
    if (history.isEmpty) return;
    final record = history.first;
    if (record.label != roomExamLabel || record.at.isBefore(startedAt)) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _SoloResultDialog(rules: rules, record: record),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _Header(email: user?.email),
          const SizedBox(height: 16),
          FutureBuilder<(OfflineBank, StudyStore)>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Text('Không đọc được bộ câu hỏi đi kèm ứng dụng.');
              }
              final data = snapshot.data;
              // Static placeholder: IndexedStack keeps hidden tabs alive, so an
              // animated spinner would keep frames scheduled forever.
              if (data == null) return const Text('Đang tải dữ liệu…');
              final (bank, store) = data;
              return AnimatedBuilder(
                animation: store,
                builder: (context, _) {
                  final rules = RoomRules.forLicenseOn(store.license, _today);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (rules != null) ...[
                        _SoloCard(rules: rules, onStart: () => _startSolo(bank, store, rules)),
                        const SizedBox(height: 12),
                      ],
                      const _FriendsRoomCard(),
                      const SizedBox(height: 20),
                      _SavedSection(bank: bank, store: store),
                    ],
                  );
                },
              );
            },
          ),
          const SizedBox(height: 20),
          const SectionTitle('Tài khoản', icon: Icons.account_circle_rounded),
          const SizedBox(height: 10),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user == null
                      ? 'Học, thi thử và thi đua một mình không cần tài khoản. '
                          'Chỉ cần đăng nhập khi vào phòng thi online cùng bạn bè.'
                      : 'Đã đăng nhập: ${user.email ?? 'tài khoản học viên'}',
                  style: const TextStyle(color: GlassColors.neutral, height: 1.45),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: user == null
                      ? OutlinedButton.icon(
                          onPressed: _isOpeningLogin ? null : _openLogin,
                          icon: const Icon(Icons.login),
                          label: const Text('Đăng nhập'),
                        )
                      : OutlinedButton.icon(
                          onPressed: _isSigningOut ? null : _signOut,
                          icon: const Icon(Icons.logout),
                          label: const Text('Đăng xuất'),
                        ),
                ),
                if (user != null) ...[
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: _isDeleting ? null : _deleteAccount,
                      style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
                      icon: const Icon(Icons.person_remove_outlined),
                      label: const Text('Xóa tài khoản'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Last on the page, under the account, so it is found on purpose.
          FutureBuilder<(OfflineBank, StudyStore)>(
            future: _data,
            builder: (context, snapshot) {
              final data = snapshot.data;
              if (data == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 20),
                child: _LocalDataCard(store: data.$2, uid: user?.uid),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Learning data lives on this phone. When signed in, per-question progress,
/// bookmarks and the licence are also backed up to the account (ProgressSync);
/// exam history stays on the phone only. Android asks on uninstall whether to
/// keep local data (android:hasFragileUserData); this card lets the learner
/// wipe it from inside the app at any time, after a confirmation popup.
class _LocalDataCard extends StatelessWidget {
  const _LocalDataCard({required this.store, required this.uid});
  final StudyStore store;

  /// The signed-in account, or null for a guest.
  final String? uid;

  bool get signedIn => uid != null;

  Future<void> _confirmAndWipe(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa dữ liệu trên máy?'),
        content: const Text(
          'Tiến độ ôn luyện, câu đã lưu, câu hay sai, lịch sử thi và bài đang làm dở trên máy này '
          'sẽ bị xóa và không lấy lại được. Nếu đang đăng nhập, bản sao lưu trên tài khoản cũng bị xóa theo '
          '(nếu đang mất mạng, bản sao lưu bị xóa ở lần có mạng kế tiếp). '
          'Bộ 600 câu hỏi và hạng đang ôn vẫn giữ nguyên.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa dữ liệu'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    store.resetAll(wipeCloudOf: uid);
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Đã xóa dữ liệu ôn luyện trên máy.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Dữ liệu trên máy', icon: Icons.phone_android_rounded, color: Color(0xFF94A3B8)),
        const SizedBox(height: 10),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                signedIn
                    ? 'Tiến độ từng câu, câu đã lưu và hạng đang ôn được sao lưu vào tài khoản khi bạn nộp bài '
                        'hoặc rời ứng dụng, nên cài lại và đăng nhập là lấy lại được. Lịch sử điểm thi chỉ lưu '
                        'trên máy này. Khi gỡ ứng dụng, Android sẽ hỏi bạn có muốn giữ lại dữ liệu trên máy hay không.'
                    : 'Tiến độ ôn luyện và lịch sử thi chỉ lưu trên máy này. Đăng nhập để sao lưu tiến độ vào tài '
                        'khoản. Khi gỡ ứng dụng, Android sẽ hỏi bạn có muốn giữ lại dữ liệu hay không.',
                style: const TextStyle(color: GlassColors.neutral, height: 1.45),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _confirmAndWipe(context),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Xóa dữ liệu ôn luyện trên máy'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.email});
  final String? email;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const CircleAvatar(
          radius: 24,
          backgroundColor: Colors.blueGrey,
          child: Icon(Icons.person, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Cá nhân', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
              Text(
                email ?? 'Khách · dữ liệu lưu ngay trên máy',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: GlassColors.neutral, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SoloCard extends StatelessWidget {
  const _SoloCard({required this.rules, required this.onStart});
  final RoomRules rules;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final c = rules.config;
    return GlassCard(
      blur: 0,
      opacity: 0.12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events_rounded, color: GlassColors.warning, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Thi đua một mình · Hạng ${c.licenseCode}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${c.questionCount} câu · ${c.durationMinutes} phút · đạt từ ${c.passScore} câu. '
            'Chấm như thi thật: sai câu điểm liệt là không đạt.',
            style: const TextStyle(color: GlassColors.neutral, height: 1.45),
          ),
          const SizedBox(height: 6),
          Text(
            'Dưới ${rules.halfThreshold} câu (50%) nghĩa là cần ôn thêm. Luật này chỉ áp dụng cho '
            'phòng thi bạn bè khi phòng mở; thi một mình không bị khóa.',
            style: const TextStyle(color: GlassColors.neutral, fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onStart,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Bắt đầu thi'),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Đổi hạng ở Trang chủ.',
            style: TextStyle(color: GlassColors.neutral, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _FriendsRoomCard extends StatelessWidget {
  const _FriendsRoomCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: GlassColors.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_rounded, color: GlassColors.primary),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Phòng thi bạn bè (online)',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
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
          const SizedBox(height: 8),
          const Text(
            'Cùng một đề, xếp hạng theo điểm rồi thời gian, từ 2 đến 10 người, 5 lượt mỗi ngày. '
            'Chỉ vào được phòng cùng hạng bạn đang ôn. Cần đăng nhập.',
            style: TextStyle(color: GlassColors.neutral, fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 10),
          const Row(
            children: [
              Expanded(
                child: OutlinedButton(onPressed: null, child: Text('Tạo phòng')),
              ),
              SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(onPressed: null, child: Text('Nhập mã')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SavedSection extends StatelessWidget {
  const _SavedSection({required this.bank, required this.store});
  final OfflineBank bank;
  final StudyStore store;

  @override
  Widget build(BuildContext context) {
    final summary = store.summary(bank.questions.length);
    final session = store.session;
    final saved = store.bookmarks();
    final wrong = store.wrongNow();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Bài đã lưu', icon: Icons.bookmarks_rounded, color: Color(0xFFA855F7)),
        const SizedBox(height: 4),
        Text(
          'Đã làm ${summary.answered}/${summary.total} câu · đúng ${summary.correct} · sai ${summary.wrong}',
          style: const TextStyle(color: GlassColors.neutral, fontSize: 13),
        ),
        const SizedBox(height: 10),
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              if (session != null && !session.finished) ...[
                GlassTile(
                  icon: Icons.play_circle_outline_rounded,
                  color: GlassColors.primary,
                  title: 'Tiếp tục: ${session.title}',
                  trailing: 'còn ${session.remaining}',
                  onTap: () => openStudySession(
                    context,
                    bank: bank,
                    store: store,
                    title: session.title,
                    numbers: session.numbers,
                    startIndex: session.index,
                    answers: session.answers,
                  ),
                ),
                const Divider(height: 1),
              ],
              GlassTile(
                icon: Icons.bookmark_rounded,
                color: const Color(0xFFA855F7),
                title: 'Câu đã lưu',
                subtitle: 'Câu lưu khi học được giữ 48 giờ',
                trailing: '${saved.length} câu',
                onTap: () => openStudySession(
                  context,
                  bank: bank,
                  store: store,
                  title: 'Câu đã lưu',
                  numbers: saved,
                  emptyMessage: 'Chưa có câu nào được lưu. Bấm biểu tượng đánh dấu khi học: câu được giữ 48 giờ để ôn lại.',
                ),
              ),
              const Divider(height: 1),
              GlassTile(
                icon: Icons.person_search_rounded,
                color: const Color(0xFF84CC16),
                title: 'Câu bạn hay sai',
                trailing: '${wrong.length} câu',
                onTap: () => openStudySession(
                  context,
                  bank: bank,
                  store: store,
                  title: 'Câu bạn hay sai',
                  numbers: wrong,
                  emptyMessage: 'Bạn chưa có câu nào đang sai. Hãy làm thêm vài câu nhé.',
                ),
              ),
              const Divider(height: 1),
              GlassTile(
                icon: Icons.history_rounded,
                color: const Color(0xFFF59E0B),
                title: 'Lịch sử điểm thi',
                trailing: '${store.history.length} bài',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => ExamHistoryScreen(store: store)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SoloResultDialog extends StatelessWidget {
  const _SoloResultDialog({required this.rules, required this.record});
  final RoomRules rules;
  final ExamRecord record;

  String get _clock {
    final s = record.seconds;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final below = rules.isBelowHalf(record.correct);
    return AlertDialog(
      title: const Text('Kết quả thi đua một mình'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${record.correct}/${record.total} câu · $_clock',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              record.passed
                  ? 'ĐẠT'
                  : [
                      'KHÔNG ĐẠT',
                      if (record.failedCritical) 'Câu điểm liệt bị sai hoặc bỏ trống.',
                      if (record.correct < record.passScore) 'Đúng ${record.correct} câu, cần từ ${record.passScore} câu.',
                    ].join('\n'),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: record.passed ? GlassColors.success : GlassColors.danger,
              ),
            ),
            if (below) ...[
              const SizedBox(height: 10),
              Text(
                'Bạn đúng dưới 50% số câu (dưới ${rules.halfThreshold} câu). Nên ôn lại mục '
                '"Câu bạn hay sai" rồi thi tiếp.',
                style: const TextStyle(color: GlassColors.warning, height: 1.4),
              ),
            ],
            const SizedBox(height: 10),
            const DisclaimerNote('Kết quả thi thử không có giá trị thay thế kỳ sát hạch chính thức.'),
          ],
        ),
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
      ],
    );
  }
}
