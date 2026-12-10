import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/security/app_integrity.dart';
import '../../../data/offline_bank.dart';
import '../../commerce/pro_service.dart';
import '../../practice/data/study_store.dart';
import '../../practice/logic/exam_builder.dart';
import '../../practice/models/practice_exam_config.dart';
import '../../sync/progress_sync.dart';
import '../logic/room_logic.dart';

/// One online room as stored in `rooms/{code}` (see firestore.rules).
class OnlineRoom {
  const OnlineRoom({
    required this.code,
    required this.leader,
    required this.license,
    required this.status,
    required this.members,
    required this.names,
    required this.questions,
    required this.minutes,
    required this.pass,
    this.startedAt,
  });

  final String code;
  final String leader;
  final String license;

  /// 'waiting', 'running' or 'finished'.
  final String status;
  final List<String> members;
  final Map<String, String> names;
  final List<int> questions;
  final int minutes;
  final int pass;

  final DateTime? startedAt;

  bool get waiting => status == 'waiting';
  bool get running => status == 'running';
  bool get finished => status == 'finished';

  /// Exam structure stored with the room, checked by the server rules against
  /// the legal table of the day the room was created.
  PracticeExamConfig get config => PracticeExamConfig(
        licenseCode: license,
        questionCount: questions.length,
        durationMinutes: minutes,
        passScore: pass,
      );

  /// Which of the 20 fixed sets this exam is, or null for a random exam.
  /// Worked out from the questions, so the room document stays as the server
  /// rules allow.
  int? setNumberIn(OfflineBank bank) {
    final key = questions.join('-');
    for (var n = 1; n <= ExamBuilder.setCount; n++) {
      if (ExamBuilder.fixedSet(bank, config, n).map((q) => q.number).join('-') == key) return n;
    }
    return null;
  }

  DateTime? get deadline => startedAt?.add(Duration(minutes: minutes));

  String nameOf(String uid) {
    final n = names[uid]?.trim();
    return n == null || n.isEmpty ? 'Học viên' : n;
  }

  static OnlineRoom? fromData(String code, Map<String, dynamic>? data) {
    if (data == null) return null;
    final started = data['startedAt'];
    return OnlineRoom(
      code: code,
      leader: '${data['leader'] ?? ''}',
      license: '${data['license'] ?? ''}',
      status: '${data['status'] ?? 'waiting'}',
      members: [for (final m in (data['members'] as List? ?? const [])) '$m'],
      names: {
        for (final e in ((data['names'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}',
      },
      questions: [
        for (final n in (data['questions'] as List? ?? const []))
          if (n is num) n.toInt(),
      ],
      minutes: (data['minutes'] as num?)?.toInt() ?? 0,
      pass: (data['pass'] as num?)?.toInt() ?? 0,
      startedAt: started is Timestamp ? started.toDate() : null,
    );
  }
}

/// Result of a room action: an error message for the learner, or the room code.
class RoomOutcome {
  const RoomOutcome.ok([this.code]) : message = null;
  const RoomOutcome.fail(this.message) : code = null;
  final String? code;
  final String? message;
  bool get ok => message == null;
}

/// What the room screens need from the server; a fake stands in for tests.
abstract class RoomBackend {
  String? get uid;
  Stream<OnlineRoom?> watch(String code);
  Stream<List<RoomResult>> watchResults(String code);
  Future<RoomOutcome> start(String code);
  Future<RoomOutcome> finish(String code);
  Future<RoomOutcome> leave(String code);
  Future<RoomOutcome> delete(String code);
  Future<RoomOutcome> submit(String code, ExamRecord record, int maxSeconds);
}

/// Online friend rooms on Cloud Firestore (free Spark plan: no server code,
/// every rule lives in firestore.rules). One room is one small document; the
/// exam is the list of question numbers inside it, so everybody gets the same
/// exam, and each member writes one result document once.
class RoomService implements RoomBackend {
  RoomService._(this._db, this._auth);

  static RoomService? _instance;

  /// Null when Firebase did not start (for example in widget tests).
  static RoomService? get instance {
    if (_instance != null) return _instance;
    try {
      return _instance = RoomService._(FirebaseFirestore.instance, FirebaseAuth.instance);
    } catch (_) {
      return null;
    }
  }

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;
  static const _timeout = Duration(seconds: 20);

  @override
  @override
  String? get uid => _auth.currentUser?.uid;

  /// Name other members see: the nickname the learner chose for rooms.
  /// Never derived from the e-mail address, which stays private.
  String _nameFor(StudyStore store) {
    final n = store.roomName?.trim();
    return n == null || n.isEmpty ? 'Học viên' : clipName(n);
  }

  /// Suggested nickname: the account's display name (Google), else empty.
  String get suggestedName => clipName(_auth.currentUser?.displayName?.trim() ?? '');

  DocumentReference<Map<String, dynamic>> _room(String code) => _db.collection('rooms').doc(code);

  /// The server checks the licence of the account's backup (`users/{uid}`)
  /// against the room's licence, so the backup must carry the licence the
  /// learner studies right now.
  ///
  /// Right after a sign-in the account's backup may still be on its way to
  /// the phone: writing before it is merged would replace the backup with the
  /// phone's data, so wait for it and refuse when it could not be read.
  Future<void> _syncLicence(String uid, StudyStore store) async {
    final sync = ProgressSync.current;
    if (sync != null) {
      final restored = await sync.restoredFor(uid).timeout(_timeout, onTimeout: () => false);
      if (!restored) throw const _NotRestored();
    }
    await FirestoreRemoteProgress(_db).write(uid, store.cloudSnapshot()).timeout(_timeout);
  }

  /// Creates a room. The leader chooses the licence of the room's exam
  /// ([license]) and either a random exam or one of the 20 fixed sets
  /// ([setNumber]) of that licence. The server only lets a leader open a room
  /// of the licence they study ("học C1 không thi D"), so choosing another
  /// licence here switches the licence the leader studies.
  Future<RoomOutcome> create(
    StudyStore store,
    OfflineBank bank,
    DateTime now, {
    required String license,
    int? setNumber,
  }) async {
    if (!AppIntegrity.isOfficial) return const RoomOutcome.fail(AppIntegrity.blockedMessage);
    final me = uid;
    if (me == null) return const RoomOutcome.fail('Cần đăng nhập để tạo phòng.');
    if (store.roomLocked) return const RoomOutcome.fail(roomLockedMessage);
    if (!PracticeExamConfig.licenseCodes.contains(license)) {
      return const RoomOutcome.fail('Hạng không hợp lệ.');
    }
    return _guard(() async {
      store.license = license;
      await _syncLicence(me, store);
      final quotaRef = _db.collection('roomQuota').doc(me);
      final quota = (await quotaRef.get().timeout(_timeout)).data();
      final today = utcDay(DateTime.now());
      final usedToday = quota != null && quota['day'] == today ? (quota['count'] as num?)?.toInt() ?? 0 : 0;
      if (usedToday >= maxRoomsPerDay) {
        return const RoomOutcome.fail('Hôm nay bạn đã tạo đủ $maxRoomsPerDay phòng. Mai tạo tiếp nhé.');
      }
      String? code;
      for (var i = 0; i < 6 && code == null; i++) {
        final candidate = newRoomCode();
        final existing = await _room(candidate).get().timeout(_timeout);
        if (!existing.exists) code = candidate;
      }
      if (code == null) return const RoomOutcome.fail('Chưa tạo được mã phòng. Vui lòng thử lại.');
      final session = RoomSession(roomId: code, leaderLicense: license);
      final config = session.rules(now)?.config;
      final exam = config == null
          ? null
          : setNumber == null
              ? session.questions(bank, now)
              : ExamBuilder.fixedSet(bank, config, setNumber);
      if (config == null || exam == null || exam.length != config.questionCount) {
        return const RoomOutcome.fail('Không dựng được đề cho hạng này.');
      }
      // Opening a room uses one of the free openings unless the account is
      // Pro; the server checks both in the same batch.
      final premium = (await _db.collection('premium').doc(me).get().timeout(_timeout)).data()?['until'];
      final isPro = premium is Timestamp && premium.toDate().isAfter(DateTime.now());
      final usageRef = _db.collection('usage').doc(me);
      final used = isPro ? 0 : ((await usageRef.get().timeout(_timeout)).data()?['used'] as num?)?.toInt() ?? 0;
      if (!isPro && used >= ProService.freeOpens) return const RoomOutcome.fail(paywallMessage);
      final batch = _db.batch()
        ..set(_room(code), {
          'leader': me,
          'license': license,
          'status': 'waiting',
          'members': [me],
          'names': {me: _nameFor(store)},
          'questions': [for (final q in exam) q.number],
          'minutes': config.durationMinutes,
          'pass': config.passScore,
          'createdAt': FieldValue.serverTimestamp(),
        })
        ..set(quotaRef, {'day': today, 'count': usedToday + 1, 'lastRoom': code});
      if (!isPro) batch.set(usageRef, {'used': used + 1, 'updatedAt': FieldValue.serverTimestamp()});
      await batch.commit().timeout(_timeout);
      unawaited(ProService.instance.refresh(store, me));
      return RoomOutcome.ok(code);
    });
  }

  Future<RoomOutcome> join(String rawCode, StudyStore store) async {
    if (!AppIntegrity.isOfficial) return const RoomOutcome.fail(AppIntegrity.blockedMessage);
    final me = uid;
    if (me == null) return const RoomOutcome.fail('Cần đăng nhập để vào phòng.');
    if (store.roomLocked) return const RoomOutcome.fail(roomLockedMessage);
    final code = normalizeRoomCode(rawCode);
    if (code.length != roomCodeLength) return const RoomOutcome.fail('Mã phòng gồm $roomCodeLength ký tự.');
    return _guard(() async {
      final room = OnlineRoom.fromData(code, (await _room(code).get().timeout(_timeout)).data());
      if (room == null) return RoomOutcome.fail('Không tìm thấy phòng $code.');
      if (room.members.contains(me)) return RoomOutcome.ok(code);
      if (!room.waiting) return const RoomOutcome.fail('Phòng đã bắt đầu thi hoặc đã kết thúc.');
      final blocked = RoomSession(roomId: code, leaderLicense: room.license).joinBlockedMessage(store.license);
      if (blocked != null) return RoomOutcome.fail(blocked);
      if (room.members.length >= RoomSession.maxMembers) {
        return RoomOutcome.fail('Phòng đã đủ ${RoomSession.maxMembers} người.');
      }
      await _syncLicence(me, store);
      await _room(code).update({
        'members': FieldValue.arrayUnion([me]),
        FieldPath(['names', me]): _nameFor(store),
      }).timeout(_timeout);
      return RoomOutcome.ok(code);
    });
  }

  @override
  Future<RoomOutcome> leave(String code) => _guard(() async {
        final me = uid;
        if (me == null) return const RoomOutcome.ok();
        await _room(code).update({
          'members': FieldValue.arrayRemove([me]),
          FieldPath(['names', me]): FieldValue.delete(),
        }).timeout(_timeout);
        return const RoomOutcome.ok();
      });

  @override
  Future<RoomOutcome> start(String code) => _guard(() async {
        await _room(code).update({
          'status': 'running',
          'startedAt': FieldValue.serverTimestamp(),
        }).timeout(_timeout);
        return const RoomOutcome.ok();
      });

  @override
  Future<RoomOutcome> finish(String code) => _guard(() async {
        await _room(code).update({'status': 'finished'}).timeout(_timeout);
        return const RoomOutcome.ok();
      });

  @override
  Future<RoomOutcome> delete(String code) => _guard(() async {
        await _room(code).delete().timeout(_timeout);
        return const RoomOutcome.ok();
      });

  @override
  Future<RoomOutcome> submit(String code, ExamRecord record, int maxSeconds) => _guard(() async {
        final me = uid;
        if (me == null) return const RoomOutcome.fail('Phiên đăng nhập đã hết. Kết quả chỉ lưu trên máy.');
        await _room(code).collection('results').doc(me).set({
          'correct': record.correct,
          'failedCritical': record.failedCritical,
          'seconds': record.seconds.clamp(0, maxSeconds),
          'submittedAt': FieldValue.serverTimestamp(),
        }).timeout(_timeout);
        return const RoomOutcome.ok();
      });

  @override
  Stream<OnlineRoom?> watch(String code) => _room(code).snapshots().map((s) => OnlineRoom.fromData(code, s.data()));

  @override
  Stream<List<RoomResult>> watchResults(String code) => _room(code).collection('results').snapshots().map((q) => [
        for (final d in q.docs)
          RoomResult(
            uid: d.id,
            correct: (d.data()['correct'] as num?)?.toInt() ?? 0,
            failedCritical: d.data()['failedCritical'] == true,
            seconds: (d.data()['seconds'] as num?)?.toInt() ?? 0,
          ),
      ]);

  Future<RoomOutcome> _guard(Future<RoomOutcome> Function() action) async {
    try {
      return await action();
    } on _NotRestored {
      return const RoomOutcome.fail('Chưa tải xong dữ liệu sao lưu của tài khoản. Kiểm tra mạng rồi thử lại.');
    } on FirebaseException catch (e) {
      return RoomOutcome.fail(roomErrorMessage(e.code));
    } on TimeoutException {
      return const RoomOutcome.fail('Mạng chậm hoặc mất kết nối. Kiểm tra mạng rồi thử lại.');
    } catch (_) {
      return const RoomOutcome.fail('Có lỗi khi kết nối phòng thi. Vui lòng thử lại.');
    }
  }
}

class _NotRestored implements Exception {
  const _NotRestored();
}

const roomLockedMessage = 'Bài thi phòng gần nhất của bạn đúng dưới 50%. Phòng thi bạn bè tạm khóa với bạn '
    'cho tới khi bạn ĐẠT một bài thi thử theo đề hạng (Đề ngẫu nhiên, Thi theo bộ đề hoặc Thi đua một mình).';

const maxRoomsPerDay = 5;
const roomCodeLength = 6;

/// No 0/O, 1/I/L: a code read aloud or typed from a screenshot stays exact.
const _codeAlphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

String newRoomCode([Random? random]) {
  final r = random ?? Random.secure();
  return String.fromCharCodes([
    for (var i = 0; i < roomCodeLength; i++) _codeAlphabet.codeUnitAt(r.nextInt(_codeAlphabet.length)),
  ]);
}

String normalizeRoomCode(String raw) => raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

/// Day number the server rules use for the daily room limit (UTC days).
int utcDay(DateTime t) => t.toUtc().millisecondsSinceEpoch ~/ 86400000;

String clipName(String name) => name.length <= 30 ? name : name.substring(0, 30);

String roomErrorMessage(String code) {
  switch (code) {
    case 'permission-denied':
      return 'Máy chủ từ chối thao tác này. Kiểm tra hạng đang ôn trùng với phòng, phòng chưa bắt đầu, '
          'và luật Firestore đã được cập nhật bản mới nhất.';
    case 'unavailable':
    case 'deadline-exceeded':
      return 'Mạng chậm hoặc mất kết nối. Kiểm tra mạng rồi thử lại.';
    case 'not-found':
      return 'Phòng không còn tồn tại.';
    case 'resource-exhausted':
      return 'Máy chủ đang quá tải hạn mức miễn phí trong ngày. Vui lòng thử lại sau.';
    default:
      return 'Có lỗi khi kết nối phòng thi. Vui lòng thử lại.';
  }
}
