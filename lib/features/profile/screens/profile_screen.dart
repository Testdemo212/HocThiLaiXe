import 'package:firebase_auth/firebase_auth.dart';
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
import '../../practice/models/practice_exam_config.dart';
import '../../../core/security/app_integrity.dart';
import '../../commerce/pro_screen.dart';
import '../../commerce/pro_service.dart';
import '../../content/admin_screen.dart';
import '../../content/remote_content.dart';
import '../../study_rooms/data/room_service.dart';
import '../../study_rooms/screens/room_rules.dart';
import '../../sync/progress_sync.dart';
import '../../study_rooms/logic/room_logic.dart';
import '../../study_rooms/screens/room_lobby_screen.dart';
import 'legal_screen.dart';
import 'lesson_screen.dart';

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
      SnackBar(
          content: Text(outcome.ok ? (outcome.note ?? 'Đã xóa tài khoản.') : (outcome.message ?? 'Chưa xóa được.'))),
    );
  }

  Future<void> _startSolo(OfflineBank bank, StudyStore store, RoomRules rules) async {
    // Commercial rules: an account is needed, and each opening uses one of the
    // free openings unless the account is Pro.
    if (AuthService.instance.currentUser == null) {
      await _openLogin();
      if (!mounted || AuthService.instance.currentUser == null) return;
    }
    final blocked = await ProService.instance.useSoloOpen(store);
    if (!mounted) return;
    if (blocked != null) {
      if (blocked == paywallMessage) return _showPaywall();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(blocked)));
      return;
    }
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

  Future<void> _showPaywall() async {
    final go = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hết lượt miễn phí'),
        content: const Text(paywallMessage),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Để sau')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xem gói Pro')),
        ],
      ),
    );
    if (go == true && mounted) _openPro();
  }

  void _openPro() => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => ProScreen(uid: AuthService.instance.currentUser?.uid)),
      );

  @override
  Widget build(BuildContext context) {
    // Rebuilds on sign-in and sign-out, so the header never says "Khách"
    // while an account is signed in.
    return StreamBuilder<User?>(
      stream: AuthService.instance.userChanges,
      initialData: AuthService.instance.currentUser,
      builder: (context, _) => _buildFor(context, AuthService.instance.currentUser),
    );
  }

  Widget _buildFor(BuildContext context, User? user) {
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          if (!AppIntegrity.isOfficial)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: GlassColors.danger.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: GlassColors.danger.withValues(alpha: 0.6)),
              ),
              child: const Text(AppIntegrity.blockedMessage, style: TextStyle(height: 1.4)),
            ),
          _AccountHeader(user: user, opening: _isOpeningLogin, onLogin: _openLogin),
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
                      _ProCard(onOpen: _openPro),
                      const SizedBox(height: 12),
                      _FriendsRoomCard(
                        bank: bank,
                        store: store,
                        signedIn: user != null,
                        now: _today,
                        onLogin: _openLogin,
                      ),
                      const SizedBox(height: 12),
                      if (rules != null) ...[
                        _SoloCard(rules: rules, onStart: () => _startSolo(bank, store, rules)),
                        const SizedBox(height: 20),
                      ],
                      _LessonsSection(bank: bank, store: store),
                    ],
                  );
                },
              );
            },
          ),
          if (user != null) ...[
            const SizedBox(height: 20),
            const SectionTitle('Tài khoản', icon: Icons.account_circle_rounded),
            const SizedBox(height: 10),
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Đã đăng nhập: ${user.email ?? 'tài khoản học viên'}',
                    style: const TextStyle(color: GlassColors.neutral, height: 1.45),
                  ),
                  const SizedBox(height: 12),
                  _AdminEntry(uid: user.uid, data: _data),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isSigningOut ? null : _signOut,
                      icon: const Icon(Icons.logout),
                      label: const Text('Đăng xuất'),
                    ),
                  ),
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
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 4,
            children: [
              TextButton.icon(
                key: const ValueKey('open-terms'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const LegalScreen()),
                ),
                icon: const Icon(Icons.gavel_rounded, size: 18),
                label: const Text('Điều khoản sử dụng'),
              ),
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const LegalScreen(initialTab: 1)),
                ),
                icon: const Icon(Icons.privacy_tip_outlined, size: 18),
                label: const Text('Quyền riêng tư'),
              ),
            ],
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
          'Tiến độ ôn luyện, câu đã lưu, bài học của bạn, lịch sử thi và bài đang làm dở trên máy này '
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

/// Top of the tab: who is signed in. A guest sees one clear sign-in button
/// with what it is for; learning never needs it.
class _AccountHeader extends StatelessWidget {
  const _AccountHeader({required this.user, required this.opening, required this.onLogin});
  final User? user;
  final bool opening;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final u = user;
    final name = u?.displayName?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: u == null ? Colors.blueGrey : GlassColors.primary.withValues(alpha: 0.35),
              child: Icon(u == null ? Icons.person : Icons.verified_user_rounded, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Cá nhân', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                  Text(
                    u == null
                        ? 'Khách · dữ liệu lưu ngay trên máy'
                        : (name != null && name.isNotEmpty ? '$name · ${u.email ?? ''}' : (u.email ?? 'Đã đăng nhập')),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: GlassColors.neutral, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (u == null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: GlassColors.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: GlassColors.primary.withValues(alpha: 0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Đăng nhập để sao lưu tiến độ, bài học của bạn và thi phòng online cùng bạn bè. '
                  'Học và thi thử không cần tài khoản.',
                  style: TextStyle(height: 1.4, fontSize: 13),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  key: const ValueKey('header-login'),
                  onPressed: opening ? null : onLogin,
                  icon: const Icon(Icons.login),
                  label: const Text('Đăng nhập'),
                ),
              ],
            ),
          ),
        ] else
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Row(
              children: [
                Icon(Icons.cloud_done_rounded, size: 16, color: GlassColors.success),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Tiến độ và bài học được sao lưu vào tài khoản.',
                    style: TextStyle(color: GlassColors.success, fontSize: 12.5),
                  ),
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
            'Chấm theo cách của đề sát hạch: sai câu điểm liệt là không đạt. Kết quả chỉ để tự luyện tập.',
            style: const TextStyle(color: GlassColors.neutral, height: 1.45),
          ),
          const SizedBox(height: 6),
          const Text(
            'Cần đăng nhập. Mỗi lần bắt đầu dùng 1 lượt mở phòng (miễn phí ${ProService.freeOpens} lượt, '
            'tính chung với phòng online; gói Pro không giới hạn).',
            style: TextStyle(color: GlassColors.warning, fontSize: 12.5, height: 1.4),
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

/// Plan status and free openings left, with a way to "Gói Pro".
class _ProCard extends StatelessWidget {
  const _ProCard({required this.onOpen});
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ProStatus>(
      valueListenable: ProService.instance.status,
      builder: (context, s, _) => Material(
        color: Colors.transparent,
        child: InkWell(
          key: const ValueKey('pro-card'),
          borderRadius: BorderRadius.circular(18),
          onTap: onOpen,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(colors: [
                const Color(0xFF8B5CF6).withValues(alpha: 0.30),
                const Color(0xFF22D3EE).withValues(alpha: 0.18),
              ]),
              border: Border.all(color: const Color(0xFF8B5CF6).withValues(alpha: 0.6)),
            ),
            child: Row(
              children: [
                const Icon(Icons.workspace_premium_rounded, color: GlassColors.warning, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.isPro ? 'Gói Pro đang dùng' : 'Bản miễn phí',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                      Text(
                        !s.signedIn
                            ? 'Đăng nhập để có ${ProService.freeOpens} lượt mở phòng miễn phí.'
                            : s.isPro
                                ? 'Mở phòng không giới hạn, lưu vĩnh viễn.'
                                : s.known
                                    ? 'Còn ${s.freeLeft}/${ProService.freeOpens} lượt mở phòng miễn phí · lưu 48 giờ.'
                                    : 'Đang kiểm tra lượt miễn phí…',
                        style: const TextStyle(color: GlassColors.neutral, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Online friend room: create one (5 a day) or enter a friend's code.
class _FriendsRoomCard extends StatefulWidget {
  const _FriendsRoomCard({
    required this.bank,
    required this.store,
    required this.signedIn,
    required this.now,
    required this.onLogin,
  });
  final OfflineBank bank;
  final StudyStore store;
  final bool signedIn;
  final DateTime now;
  final Future<void> Function() onLogin;

  @override
  State<_FriendsRoomCard> createState() => _FriendsRoomCardState();
}

class _FriendsRoomCardState extends State<_FriendsRoomCard> {
  bool _busy = false;

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<RoomService?> _ready() async {
    if (!widget.signedIn) {
      await widget.onLogin();
      if (AuthService.instance.currentUser == null) return null;
    }
    final service = RoomService.instance;
    if (service == null) {
      _say('Phòng online chưa sẵn sàng trên bản này.');
      return null;
    }
    // After a fresh sign-in the backup (and the licence studied) may still be
    // arriving: wait for it so the dialog shows the licence the room will use.
    final uid = AuthService.instance.currentUser?.uid;
    final sync = ProgressSync.current;
    if (widget.store.roomName == null && mounted) {
      // First room: show the rules, then choose the name others will see
      // (never the e-mail).
      if (!await showRoomRules(context) || !mounted) return null;
      final name = await showTextPrompt(
        context,
        title: 'Tên hiển thị trong phòng thi',
        initial: service.suggestedName,
        label: 'Tên bạn bè sẽ thấy',
        hint: 'Ví dụ: Hùng lớp B2',
        maxLength: 30,
        action: 'Lưu tên',
        fieldKey: const ValueKey('room-nickname'),
      );
      if (name == null || name.trim().isEmpty) return null;
      widget.store.setRoomName(name);
    }
    if (uid != null && sync != null) {
      if (mounted) setState(() => _busy = true);
      final restored = await sync.restoredFor(uid).timeout(const Duration(seconds: 20), onTimeout: () => false);
      if (mounted) setState(() => _busy = false);
      if (!restored) {
        _say('Chưa tải xong dữ liệu sao lưu của tài khoản. Kiểm tra mạng rồi thử lại.');
        return null;
      }
    }
    return mounted ? service : null;
  }

  Future<void> _openLobby(RoomService service, String code) async {
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RoomLobbyScreen(code: code, bank: widget.bank, store: widget.store, backend: service),
      ),
    );
  }

  Future<void> _create() async {
    final service = await _ready();
    if (service == null || !mounted) return;
    final choice = await showDialog<(String, int?)>(
      context: context,
      builder: (_) => CreateRoomDialog(studying: widget.store.license, now: widget.now),
    );
    if (choice == null || !mounted) return;
    final (license, setNumber) = choice;
    setState(() => _busy = true);
    final outcome = await service.create(widget.store, widget.bank, widget.now, license: license, setNumber: setNumber);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!outcome.ok) return _say(outcome.message!);
    await _openLobby(service, outcome.code!);
  }

  Future<void> _join() async {
    final service = await _ready();
    if (service == null || !mounted) return;
    final code = await showTextPrompt(
      context,
      title: 'Nhập mã phòng',
      hint: 'Mã 6 ký tự bạn bè gửi',
      maxLength: roomCodeLength,
      action: 'Vào phòng',
      upperCase: true,
      fieldKey: const ValueKey('room-code'),
    );
    if (code == null || code.trim().isEmpty || !mounted) return;
    setState(() => _busy = true);
    final outcome = await service.join(code, widget.store);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!outcome.ok) return _say(outcome.message!);
    await _openLobby(service, outcome.code!);
  }

  @override
  Widget build(BuildContext context) {
    final locked = widget.store.roomLocked;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: GlassColors.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_rounded, color: GlassColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Phòng thi bạn bè (online) · Hạng ${widget.store.license}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Cùng một đề, xếp theo điểm rồi thời gian, từ 2 đến 10 người, chỉ để cùng luyện tập. '
            'Tạo phòng dùng 1 lượt mở phòng (miễn phí ${ProService.freeOpens} lượt; Pro không giới hạn); '
            'vào phòng của bạn bè không tốn lượt. Chỉ vào được phòng cùng hạng bạn đang ôn.',
            style: TextStyle(color: GlassColors.neutral, fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 6),
          Text(
            'Đúng dưới 50% ở phòng bạn bè: phòng tạm khóa với bạn cho tới khi bạn đạt một bài thi thử.',
            style: const TextStyle(color: GlassColors.warning, fontSize: 12.5, height: 1.4),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('room-rules-open'),
              onPressed: () => showRoomRules(context),
              icon: const Icon(Icons.rule_rounded, size: 18),
              label: const Text('Xem luật phòng thi'),
            ),
          ),
          if (locked) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: GlassColors.danger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_rounded, color: GlassColors.danger, size: 18),
                  SizedBox(width: 8),
                  Expanded(child: Text(roomLockedMessage, style: TextStyle(fontSize: 12.5, height: 1.4))),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('room-create'),
                  onPressed: _busy || locked ? null : _create,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Tạo phòng'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('room-join'),
                  onPressed: _busy || locked ? null : _join,
                  icon: const Icon(Icons.keyboard_rounded),
                  label: const Text('Nhập mã'),
                ),
              ),
            ],
          ),
          if (widget.signedIn && widget.store.roomName != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey('room-rename'),
                onPressed: () async {
                  final name = await showTextPrompt(
                    context,
                    title: 'Tên hiển thị trong phòng thi',
                    initial: widget.store.roomName!,
                    label: 'Tên bạn bè sẽ thấy',
                    maxLength: 30,
                    action: 'Lưu tên',
                  );
                  if (name != null) widget.store.setRoomName(name);
                },
                icon: const Icon(Icons.badge_outlined, size: 18),
                label: Text('Tên trong phòng: ${widget.store.roomName} · Đổi'),
              ),
            ),
          if (widget.signedIn && widget.store.lastRoom != null) ...[
            const SizedBox(height: 8),
            TextButton.icon(
              key: const ValueKey('room-back'),
              onPressed: _busy
                  ? null
                  : () async {
                      final service = await _ready();
                      final code = widget.store.lastRoom;
                      if (service != null && code != null) await _openLobby(service, code);
                    },
              icon: const Icon(Icons.meeting_room_rounded),
              label: Text('Quay lại phòng ${widget.store.lastRoom}'),
            ),
          ],
          if (!widget.signedIn) ...[
            const SizedBox(height: 6),
            const Text(
              'Cần đăng nhập để vào phòng online.',
              style: TextStyle(color: GlassColors.neutral, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Quản trị nội dung", shown only to accounts listed in `admins/{uid}`.
class _AdminEntry extends StatefulWidget {
  const _AdminEntry({required this.uid, required this.data});
  final String uid;
  final Future<(OfflineBank, StudyStore)> data;

  @override
  State<_AdminEntry> createState() => _AdminEntryState();
}

class _AdminEntryState extends State<_AdminEntry> {
  late Future<bool> _isAdmin = ContentService.isAdmin();

  @override
  void didUpdateWidget(_AdminEntry old) {
    super.didUpdateWidget(old);
    if (old.uid != widget.uid) _isAdmin = ContentService.isAdmin();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _isAdmin,
      builder: (context, snap) {
        if (snap.data != true) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.tonalIcon(
              onPressed: () async {
                final (bank, _) = await widget.data;
                if (!context.mounted) return;
                await Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AdminScreen(
                      bank: bank,
                      initial: ContentService.instance.current.value,
                      publish: ContentService.publish,
                      grantPro: ProService.grant,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.admin_panel_settings_rounded),
              label: const Text('Quản trị nội dung'),
            ),
          ),
        );
      },
    );
  }
}

/// The leader's choices for a new room: the licence of the exam and a random
/// exam or one of the 20 fixed sets. Returns (licence, set number or null).
class CreateRoomDialog extends StatefulWidget {
  const CreateRoomDialog({super.key, required this.studying, required this.now});
  final String studying;
  final DateTime now;

  @override
  State<CreateRoomDialog> createState() => _CreateRoomDialogState();
}

class _CreateRoomDialogState extends State<CreateRoomDialog> {
  late String _license = widget.studying;
  int? _set;

  @override
  Widget build(BuildContext context) {
    final config = PracticeExamConfig.forLicenseOn(_license, widget.now);
    return AlertDialog(
      title: const Text('Tạo phòng thi'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Hạng bằng của đề', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final code in PracticeExamConfig.licenseCodes)
                  ChoiceChip(
                    key: ValueKey('room-license-$code'),
                    label: Text(code),
                    selected: code == _license,
                    onSelected: (_) => setState(() => _license = code),
                  ),
              ],
            ),
            if (_license != widget.studying)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Hạng đang ôn của bạn sẽ chuyển từ ${widget.studying} sang $_license.',
                  style: const TextStyle(color: GlassColors.warning, fontSize: 12.5),
                ),
              ),
            const SizedBox(height: 12),
            const Text('Bộ đề', style: TextStyle(fontWeight: FontWeight.w700)),
            DropdownButton<int?>(
              key: const ValueKey('room-set'),
              isExpanded: true,
              value: _set,
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('Đề ngẫu nhiên')),
                for (var n = 1; n <= ExamBuilder.setCount; n++)
                  DropdownMenuItem<int?>(value: n, child: Text('Bộ đề số $n')),
              ],
              onChanged: (v) => setState(() => _set = v),
            ),
            if (config != null)
              Text(
                '${config.questionCount} câu · ${config.durationMinutes} phút · đạt từ ${config.passScore} câu. '
                'Bạn bè cần đang ôn hạng $_license mới vào được. Mỗi tài khoản tạo tối đa $maxRoomsPerDay phòng mỗi ngày.',
                style: const TextStyle(color: GlassColors.neutral, fontSize: 12.5, height: 1.4),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(
          key: const ValueKey('room-create-confirm'),
          onPressed: config == null ? null : () => Navigator.pop(context, (_license, _set)),
          child: const Text('Tạo phòng'),
        ),
      ],
    );
  }
}

/// "Bài học của tôi": lessons the learner names, annotates and keeps until
/// they delete them, plus the exam history.
class _LessonsSection extends StatelessWidget {
  const _LessonsSection({required this.bank, required this.store});
  final OfflineBank bank;
  final StudyStore store;

  Future<void> _create(BuildContext context) async {
    final lesson = await showCreateLessonDialog(context, store: store);
    if (lesson == null || !context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LessonScreen(lessonId: lesson.id, bank: bank, store: store)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lessons = store.lessons;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(
              child: SectionTitle('Bài học của tôi', icon: Icons.menu_book_rounded, color: Color(0xFFA855F7)),
            ),
            TextButton.icon(
              key: const ValueKey('lesson-create'),
              onPressed: () => _create(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tạo bài'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          store.isPro
              ? 'Tự đặt tên, viết ghi chú và gom câu cần nhớ. Gói Pro: bài học giữ tới khi bạn xóa. '
                  'Thêm câu khi đang học bằng nút có dấu cộng trên đầu trang.'
              : 'Tự đặt tên, viết ghi chú và gom câu cần nhớ. Bài học mới tự xóa sau 48 giờ; '
                  'gói Pro giữ tới khi bạn xóa. Thêm câu khi đang học bằng nút dấu cộng trên đầu trang.',
          style: TextStyle(color: GlassColors.neutral, fontSize: 12.5, height: 1.4),
        ),
        const SizedBox(height: 10),
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              if (lessons.isEmpty)
                GlassTile(
                  icon: Icons.add_circle_outline_rounded,
                  color: const Color(0xFFA855F7),
                  title: 'Tạo bài học đầu tiên',
                  subtitle: 'Ví dụ: "Biển cấm hay nhầm", "Ôn trước ngày thi"',
                  onTap: () => _create(context),
                ),
              for (final l in lessons) ...[
                GlassTile(
                  icon: Icons.menu_book_rounded,
                  color: const Color(0xFFA855F7),
                  title: l.title,
                  subtitle: l.note.isEmpty ? null : l.note.split('\n').first,
                  trailing: '${l.numbers.length} câu',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => LessonScreen(lessonId: l.id, bank: bank, store: store)),
                  ),
                ),
                const Divider(height: 1),
              ],
              if (lessons.isEmpty) const Divider(height: 1),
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
                      if (record.correct < record.passScore)
                        'Đúng ${record.correct} câu, cần từ ${record.passScore} câu.',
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
                '"Câu sai" ở tab Ôn luyện rồi thi tiếp.',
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
