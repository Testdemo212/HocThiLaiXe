import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/practice_exam_config.dart';

/// Label of exams taken in an online friend room (history and lock rule).
const friendRoomLabel = 'Phòng thi bạn bè';

/// Label of the app's own traffic-sign practice test (not an official exam).
const signExamLabel = 'Đề thi biển báo';

/// Per-question practice statistics kept on the device.
@immutable
class QuestionStat {
  const QuestionStat({
    this.right = 0,
    this.wrong = 0,
    this.lastCorrect,
    this.bookmarked = false,
    this.lastSeen,
    this.taken = 0,
    this.savedUntil,
  });

  final int right;
  final int wrong;

  /// Result of the most recent attempt; null if never answered.
  final bool? lastCorrect;
  final bool bookmarked;

  /// When the question was last answered (milliseconds since epoch); null if
  /// never. Random exams use it to prefer questions not seen recently.
  final int? lastSeen;

  /// How many times the question was taken (answered, or shown in a submitted
  /// exam). Stored from this version on; older data falls back to [timesTaken].
  final int taken;

  /// End of the 48-hour keep for a question saved while studying
  /// (milliseconds since epoch). Null while [bookmarked] means kept for good
  /// (saved before the 48-hour rule existed, or earned as a reward).
  final int? savedUntil;

  /// Bookmarked and not yet past its 48-hour keep at [nowMs].
  bool savedAt(int nowMs) => bookmarked && (savedUntil == null || savedUntil! > nowMs);

  /// Times taken, estimated for data saved before [taken] existed.
  int get timesTaken {
    if (taken > 0) return taken;
    final answered = right + wrong;
    return answered > 0 ? answered : (lastSeen != null ? 1 : 0);
  }

  QuestionStat copyWith({
    int? right,
    int? wrong,
    bool? lastCorrect,
    bool? bookmarked,
    int? lastSeen,
    int? taken,
  }) =>
      QuestionStat(
        right: right ?? this.right,
        wrong: wrong ?? this.wrong,
        lastCorrect: lastCorrect ?? this.lastCorrect,
        bookmarked: bookmarked ?? this.bookmarked,
        lastSeen: lastSeen ?? this.lastSeen,
        taken: taken ?? this.taken,
        savedUntil: savedUntil,
      );

  Map<String, dynamic> toJson() => {
        'r': right,
        'w': wrong,
        if (lastCorrect != null) 'l': lastCorrect,
        if (bookmarked) 'b': true,
        if (lastSeen != null) 'ls': lastSeen,
        if (taken > 0) 'n': taken,
        if (bookmarked && savedUntil != null) 'bu': savedUntil,
      };

  factory QuestionStat.fromJson(Map<String, dynamic> json) => QuestionStat(
        right: (json['r'] as num?)?.toInt() ?? 0,
        wrong: (json['w'] as num?)?.toInt() ?? 0,
        lastCorrect: json['l'] as bool?,
        bookmarked: json['b'] == true,
        lastSeen: (json['ls'] as num?)?.toInt(),
        taken: (json['n'] as num?)?.toInt() ?? 0,
        savedUntil: json['b'] == true ? (json['bu'] as num?)?.toInt() : null,
      );
}

extension on QuestionStat {
  QuestionStat withKeep(int? until) => QuestionStat(
        right: right,
        wrong: wrong,
        lastCorrect: lastCorrect,
        bookmarked: bookmarked,
        lastSeen: lastSeen,
        taken: taken,
        savedUntil: bookmarked ? until : null,
      );
}

/// A finished mock exam.
@immutable
class ExamRecord {
  const ExamRecord({
    required this.at,
    required this.license,
    required this.label,
    required this.total,
    required this.correct,
    required this.passScore,
    required this.failedCritical,
    required this.timedOut,
    required this.seconds,
    required this.wrongNumbers,
    this.setNumber,
    this.signature,
  });

  final DateTime at;
  final String license;

  /// Human label, e.g. "Đề ngẫu nhiên" or "Bộ đề 3".
  final String label;
  final int total;
  final int correct;
  final int passScore;
  final bool failedCritical;
  final bool timedOut;
  final int seconds;
  final List<int> wrongNumbers;

  /// Number of the fixed set when the exam was taken from "Thi theo bộ đề".
  final int? setNumber;

  /// Sorted question numbers of the exam (see `ExamBuilder.signature`), used
  /// to avoid offering the same exam twice. Null in records saved before this
  /// field existed.
  final String? signature;

  bool get passed => correct >= passScore && !failedCritical;

  Map<String, dynamic> toJson() => {
        't': at.millisecondsSinceEpoch,
        'lic': license,
        'lb': label,
        'n': total,
        'c': correct,
        'p': passScore,
        'fc': failedCritical,
        'to': timedOut,
        's': seconds,
        'wr': wrongNumbers,
        if (setNumber != null) 'set': setNumber,
        if (signature != null) 'sig': signature,
      };

  factory ExamRecord.fromJson(Map<String, dynamic> json) => ExamRecord(
        at: DateTime.fromMillisecondsSinceEpoch((json['t'] as num).toInt()),
        license: json['lic'] as String,
        label: json['lb'] as String,
        total: (json['n'] as num).toInt(),
        correct: (json['c'] as num).toInt(),
        passScore: (json['p'] as num).toInt(),
        failedCritical: json['fc'] == true,
        timedOut: json['to'] == true,
        seconds: (json['s'] as num?)?.toInt() ?? 0,
        wrongNumbers: [for (final n in (json['wr'] as List? ?? const [])) (n as num).toInt()],
        setNumber: (json['set'] as num?)?.toInt(),
        signature: json['sig'] as String?,
      );
}

/// A practice session the learner can resume ("Đang làm").
@immutable
class SavedSession {
  const SavedSession({
    required this.title,
    required this.numbers,
    required this.index,
    required this.answers,
  });

  final String title;
  final List<int> numbers;
  final int index;

  /// question number -> chosen option index
  final Map<int, int> answers;

  int get remaining => numbers.where((n) => !answers.containsKey(n)).length;
  bool get finished => remaining == 0;

  Map<String, dynamic> toJson() => {
        'title': title,
        'nums': numbers,
        'i': index,
        'ans': {for (final e in answers.entries) '${e.key}': e.value},
      };

  factory SavedSession.fromJson(Map<String, dynamic> json) => SavedSession(
        title: json['title'] as String,
        numbers: [for (final n in json['nums'] as List) (n as num).toInt()],
        index: (json['i'] as num?)?.toInt() ?? 0,
        answers: {
          for (final e in ((json['ans'] as Map?) ?? const {}).entries)
            int.parse('${e.key}'): (e.value as num).toInt(),
        },
      );
}

@immutable
class ProgressSummary {
  const ProgressSummary({
    required this.total,
    required this.correct,
    required this.wrong,
    required this.doing,
  });

  final int total;

  /// Questions whose latest attempt was right.
  final int correct;

  /// Questions whose latest attempt was wrong.
  final int wrong;

  /// Questions left in an unfinished, saved session.
  final int doing;

  int get answered => correct + wrong;
  int get unseen => total - answered;
  double get percentDone => total == 0 ? 0 : answered / total;
}

/// A lesson the learner named and filled themselves ("Bài học của tôi"):
/// a title, a free note and a list of questions. Unlike "Câu đã lưu" (kept
/// 48 hours) it stays until the learner deletes it.
@immutable
class Lesson {
  const Lesson({
    required this.id,
    required this.title,
    this.note = '',
    this.numbers = const [],
    required this.updatedAt,
    this.keepUntil,
  });

  static const maxTitle = 60;
  static const maxNote = 2000;

  final String id;
  final String title;
  final String note;
  final List<int> numbers;

  /// Milliseconds since epoch of the last change; merges keep the newer copy.
  final int updatedAt;

  /// When a free account's lesson is deleted (48 hours after it was made);
  /// null = kept until the learner deletes it (Pro, or made before 12/2026).
  final int? keepUntil;

  bool aliveAt(int nowMs) => keepUntil == null || keepUntil! > nowMs;

  Lesson copyWith({
    String? title,
    String? note,
    List<int>? numbers,
    required int updatedAt,
    bool keepForever = false,
  }) =>
      Lesson(
        id: id,
        title: title ?? this.title,
        note: note ?? this.note,
        numbers: numbers ?? this.numbers,
        updatedAt: updatedAt,
        keepUntil: keepForever ? null : keepUntil,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        't': title,
        if (note.isNotEmpty) 'note': note,
        'q': numbers,
        'u': updatedAt,
        if (keepUntil != null) 'k': keepUntil,
      };

  static Lesson? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final title = raw['t'];
    if (id is! String || id.isEmpty || title is! String) return null;
    final note = raw['note'];
    return Lesson(
      id: id,
      title: _clip(title, maxTitle),
      note: note is String ? _clip(note, maxNote) : '',
      numbers: [
        for (final n in (raw['q'] is List ? raw['q'] as List : const []))
          if (n is num) n.toInt(),
      ],
      updatedAt: (raw['u'] as num?)?.toInt() ?? 0,
      keepUntil: (raw['k'] as num?)?.toInt(),
    );
  }

  static String _clip(String text, int max) => text.length <= max ? text : text.substring(0, max);
}

/// Everything the learner has done, persisted locally with shared_preferences.
/// Nothing here leaves the device.
class StudyStore extends ChangeNotifier {
  StudyStore._(this._prefs);

  static const _key = 'study_store_v1';
  static const maxHistory = 100;

  /// Shared instance, set by [open].
  static StudyStore? instance;

  final SharedPreferences _prefs;
  final Map<int, QuestionStat> _stats = {};
  final List<ExamRecord> _history = [];
  SavedSession? _session;
  final List<Lesson> _lessons = [];
  bool _roomLocked = false;
  String? _lastRoom;
  String? _roomName;
  int? _proUntil;
  /// Default licence for a new learner.
  static const defaultLicense = 'C1';
  String _license = defaultLicense;

  static Future<StudyStore> open() async {
    final store = StudyStore._(await SharedPreferences.getInstance());
    store._load();
    return instance = store;
  }

  /// For tests: build from an already prepared [SharedPreferences].
  @visibleForTesting
  static StudyStore forTest(SharedPreferences prefs) {
    final store = StudyStore._(prefs);
    store._load();
    return store;
  }

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final saved = data['license'];
      // A saved licence outside the covered list falls back to the default.
      _license = saved is String && PracticeExamConfig.licenseCodes.contains(saved)
          ? saved
          : defaultLicense;
      for (final e in ((data['stats'] as Map?) ?? const {}).entries) {
        _stats[int.parse('${e.key}')] =
            QuestionStat.fromJson(Map<String, dynamic>.from(e.value as Map));
      }
      for (final h in (data['history'] as List? ?? const [])) {
        _history.add(ExamRecord.fromJson(Map<String, dynamic>.from(h as Map)));
      }
      for (final raw in (data['lessons'] as List? ?? const [])) {
        final lesson = Lesson.fromJson(raw);
        if (lesson != null) _lessons.add(lesson);
      }
      _roomLocked = data['roomLocked'] == true;
      final lastRoom = data['lastRoom'];
      if (lastRoom is String && lastRoom.isNotEmpty) _lastRoom = lastRoom;
      final proUntil = data['proUntil'];
      if (proUntil is num) _proUntil = proUntil.toInt();
      final roomName = data['roomName'];
      if (roomName is String && roomName.isNotEmpty) _roomName = roomName;
      final wipe = data['wipeCloudOf'];
      _cloudWipeUid = wipe is String ? wipe : null;
      final s = data['session'];
      if (s is Map) {
        _session = SavedSession.fromJson(Map<String, dynamic>.from(s));
      }
    } catch (_) {
      // Corrupt data must never block the app: start from a clean slate.
      _stats.clear();
      _history.clear();
      _session = null;
      _lessons.clear();
    }
  }

  Future<void> _save() async {
    final data = {
      'license': _license,
      'stats': {for (final e in _stats.entries) '${e.key}': e.value.toJson()},
      'history': [for (final h in _history) h.toJson()],
      if (_session != null) 'session': _session!.toJson(),
      if (_lessons.isNotEmpty) 'lessons': [for (final l in _lessons) l.toJson()],
      if (_roomLocked) 'roomLocked': true,
      if (_lastRoom != null) 'lastRoom': _lastRoom,
      if (_roomName != null) 'roomName': _roomName,
      if (_proUntil != null) 'proUntil': _proUntil,
      if (_cloudWipeUid != null) 'wipeCloudOf': _cloudWipeUid,
    };
    await _prefs.setString(_key, jsonEncode(data));
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  /// What is backed up to the learner's account: the licence, the
  /// per-question statistics and the learner's own lessons (not the exam
  /// history or an unfinished session).
  Map<String, dynamic> cloudSnapshot() => {
        'license': _license,
        'stats': {for (final e in _stats.entries) '${e.key}': e.value.toJson()},
        'lessons': [for (final l in _lessons) l.toJson()],
      };

  /// Merges a backup made on another device into this one. Counts take the
  /// larger value (the same answers are never counted twice), the last-seen
  /// time the later one, the latest result comes from the side seen last, and
  /// a question stays bookmarked if either side bookmarked it. The licence of
  /// the backup is taken only when this device has nothing yet.
  void mergeCloud(Map<String, dynamic> data) {
    final remote = <int, QuestionStat>{};
    try {
      for (final e in ((data['stats'] as Map?) ?? const {}).entries) {
        final n = int.tryParse('${e.key}');
        if (n == null || e.value is! Map) continue;
        remote[n] = QuestionStat.fromJson(Map<String, dynamic>.from(e.value as Map));
      }
    } catch (_) {
      return; // A broken backup never touches local data.
    }
    final hadNothing = _stats.isEmpty && _history.isEmpty;
    for (final e in remote.entries) {
      final mine = _stats[e.key];
      final theirs = e.value;
      if (mine == null) {
        _stats[e.key] = theirs;
        continue;
      }
      final theirsNewer = (theirs.lastSeen ?? -1) > (mine.lastSeen ?? -1);
      _stats[e.key] = QuestionStat(
        right: mine.right > theirs.right ? mine.right : theirs.right,
        wrong: mine.wrong > theirs.wrong ? mine.wrong : theirs.wrong,
        lastCorrect: theirsNewer ? (theirs.lastCorrect ?? mine.lastCorrect) : (mine.lastCorrect ?? theirs.lastCorrect),
        bookmarked: mine.bookmarked || theirs.bookmarked,
        lastSeen: theirsNewer ? theirs.lastSeen : mine.lastSeen,
        taken: mine.timesTaken > theirs.timesTaken ? mine.timesTaken : theirs.timesTaken,
        savedUntil: _mergeKeep(mine, theirs),
      );
    }
    for (final raw in (data['lessons'] is List ? data['lessons'] as List : const [])) {
      final theirs = Lesson.fromJson(raw);
      if (theirs == null) continue;
      final i = _lessons.indexWhere((l) => l.id == theirs.id);
      if (i < 0) {
        if (_lessons.length < maxLessons) _lessons.add(theirs);
      } else if (theirs.updatedAt > _lessons[i].updatedAt) {
        _lessons[i] = theirs;
      }
    }
    final lic = data['license'];
    if (hadNothing && lic is String && PracticeExamConfig.licenseCodes.contains(lic)) {
      _license = lic;
    }
    _changed();
  }

  String get license => _license;
  set license(String value) {
    if (value == _license || !PracticeExamConfig.licenseCodes.contains(value)) return;
    _license = value;
    _changed();
  }

  QuestionStat statOf(int number) => _stats[number] ?? const QuestionStat();
  bool isBookmarked(int number) => statOf(number).savedAt(_nowMs);

  /// When [number] was last answered, or null if never. Used by random exams.
  int? lastSeenAt(int number) => _stats[number]?.lastSeen;

  /// How many times [number] was taken; 0 if never.
  int timesTakenOf(int number) => _stats[number]?.timesTaken ?? 0;
  List<ExamRecord> get history => List.unmodifiable(_history);

  /// Signatures of the random exams already taken, newest first, so a new
  /// random exam is never the same set of questions as a recent one.
  Set<String> get examSignatures => {
        for (final h in _history)
          if (h.signature != null && h.setNumber == null) h.signature!,
      };
  SavedSession? get session => _session;

  /// Records an answer to a question outside an exam or inside one.
  void record(int number, {required bool correct}) {
    final s = statOf(number);
    _stats[number] = s.copyWith(
      right: s.right + (correct ? 1 : 0),
      wrong: s.wrong + (correct ? 0 : 1),
      lastCorrect: correct,
      lastSeen: DateTime.now().millisecondsSinceEpoch,
      taken: s.timesTaken + 1,
    );
    _changed();
  }

  /// Records many answers at once (exam submission) with a single save.
  ///
  /// [seen] lists every question shown in the exam. A question left blank was
  /// still taken in that exam, so it gets the same "last seen" time without a
  /// right or wrong count. Otherwise it would count as never seen and come
  /// back first in the next random exam.
  void recordAll(Map<int, bool> results, {Iterable<int> seen = const []}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final n in seen) {
      if (results.containsKey(n)) continue;
      final s = statOf(n);
      _stats[n] = s.copyWith(lastSeen: now, taken: s.timesTaken + 1);
    }
    for (final e in results.entries) {
      final s = statOf(e.key);
      _stats[e.key] = s.copyWith(
        right: s.right + (e.value ? 1 : 0),
        wrong: s.wrong + (e.value ? 0 : 1),
        lastCorrect: e.value,
        lastSeen: now,
        taken: s.timesTaken + 1,
      );
    }
    _changed();
  }

  /// How long a question saved while studying is kept.
  static const saveKeep = Duration(hours: 48);

  /// Clock, replaceable in tests.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  int get _nowMs => clock().millisecondsSinceEpoch;

  /// Saves a question for [saveKeep] (48 hours), or removes it if it is
  /// currently saved. Saving again restarts the 48 hours.
  void toggleBookmark(int number) {
    final s = statOf(number);
    if (s.savedAt(_nowMs)) {
      _stats[number] = s.copyWith(bookmarked: false).withKeep(null);
    } else {
      _stats[number] = s.copyWith(bookmarked: true).withKeep(isPro ? null : _nowMs + saveKeep.inMilliseconds);
    }
    _changed();
  }

  /// Saves a question with no time limit (reward from an exam room).
  void savePermanently(int number) {
    _stats[number] = statOf(number).copyWith(bookmarked: true).withKeep(null);
    _changed();
  }

  /// When a saved question's 48 hours end; null if kept for good or not saved.
  DateTime? savedUntilOf(int number) {
    final s = statOf(number);
    if (!s.savedAt(_nowMs) || s.savedUntil == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(s.savedUntil!);
  }

  static int? _mergeKeep(QuestionStat a, QuestionStat b) {
    final forGood = (a.bookmarked && a.savedUntil == null) || (b.bookmarked && b.savedUntil == null);
    if (forGood) return null;
    final x = a.bookmarked ? a.savedUntil : null;
    final y = b.bookmarked ? b.savedUntil : null;
    if (x == null) return y;
    if (y == null) return x;
    return x > y ? x : y;
  }

  void addExam(ExamRecord record) {
    // Passing a full practice exam reopens friend rooms after a score under
    // 50%. A room exam or the short traffic-sign test does not count.
    if (record.passed && record.label != friendRoomLabel && record.label != signExamLabel) {
      _roomLocked = false;
    }
    _history.insert(0, record);
    if (_history.length > maxHistory) {
      _history.removeRange(maxHistory, _history.length);
    }
    _changed();
  }

  void clearHistory() {
    _history.clear();
    _changed();
  }

  void saveSession(SavedSession? session) {
    _session = session;
    _changed();
  }

  /// Wipes statistics, history and the saved session. Keeps the licence.
  /// Wipes everything learnt on this phone. With [wipeCloudOf] (the account
  /// signed in at the time) that account's backup must be emptied too. The
  /// account id is saved so that, even if the phone is offline now, the next
  /// sign-in to that same account overwrites the backup instead of merging the
  /// old progress back, while another account's backup is never touched.
  void resetAll({String? wipeCloudOf}) {
    _stats.clear();
    _history.clear();
    _session = null;
    _lessons.clear();
    _roomLocked = false;
    _lastRoom = null;
    _roomName = null;
    _proUntil = null;
    if (wipeCloudOf != null) _cloudWipeUid = wipeCloudOf;
    _changed();
  }

  String? _cloudWipeUid;

  /// Whether account [uid] still has a backup that a wipe on this phone has
  /// not reached yet.
  bool cloudWipePendingFor(String uid) => _cloudWipeUid == uid;

  /// Called once the emptied backup of [uid] has been written.
  void markCloudWiped(String uid) {
    if (_cloudWipeUid != uid) return;
    _cloudWipeUid = null;
    _save();
  }

  /// "Câu sai": questions whose latest attempt was wrong, the ones missed most
  /// often first. A question leaves the list as soon as it is answered right.
  List<int> wrongNow() {
    final list = [
      for (final e in _stats.entries)
        if (e.value.lastCorrect == false) e.key,
    ];
    list.sort((a, b) {
      final byWrong = _stats[b]!.wrong.compareTo(_stats[a]!.wrong);
      return byWrong != 0 ? byWrong : a.compareTo(b);
    });
    return list;
  }

  List<int> bookmarks() {
    final list = [
      for (final e in _stats.entries)
        if (e.value.savedAt(_nowMs)) e.key,
    ]..sort();
    return list;
  }

  // ---- Bài học của tôi ----

  static const maxLessons = 50;

  /// The learner's lessons, most recently changed first.
  List<Lesson> get lessons {
    final now = _nowMs;
    return [for (final l in _lessons) if (l.aliveAt(now)) l]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  Lesson? lessonById(String id) {
    for (final l in _lessons) {
      if (l.id == id) return l.aliveAt(_nowMs) ? l : null;
    }
    return null;
  }

  static String _cleanTitle(String title) {
    final t = title.trim();
    if (t.isEmpty) return 'Bài học không tên';
    return t.length <= Lesson.maxTitle ? t : t.substring(0, Lesson.maxTitle);
  }

  static List<int> _unique(Iterable<int> numbers) {
    final seen = <int>{};
    return [for (final n in numbers) if (seen.add(n)) n];
  }

  /// Creates a lesson, or returns null when [maxLessons] is reached.
  Lesson? createLesson(String title, {String note = '', Iterable<int> numbers = const []}) {
    _lessons.removeWhere((l) => !l.aliveAt(_nowMs));
    if (_lessons.length >= maxLessons) return null;
    final now = _nowMs;
    var id = 'l$now';
    while (lessonById(id) != null) {
      id = '${id}x';
    }
    final lesson = Lesson(
      id: id,
      title: _cleanTitle(title),
      note: note.length <= Lesson.maxNote ? note : note.substring(0, Lesson.maxNote),
      numbers: _unique(numbers),
      updatedAt: now,
      keepUntil: isPro ? null : now + saveKeep.inMilliseconds,
    );
    _lessons.add(lesson);
    _changed();
    return lesson;
  }

  void updateLesson(String id, {String? title, String? note}) {
    final i = _lessons.indexWhere((l) => l.id == id);
    if (i < 0) return;
    _lessons[i] = _lessons[i].copyWith(
      title: title == null ? null : _cleanTitle(title),
      note: note == null ? null : (note.length <= Lesson.maxNote ? note : note.substring(0, Lesson.maxNote)),
      updatedAt: _nowMs,
    );
    _changed();
  }

  /// Adds questions to a lesson; returns how many were new to it.
  int addToLesson(String id, Iterable<int> numbers) {
    final i = _lessons.indexWhere((l) => l.id == id);
    if (i < 0) return 0;
    final before = _lessons[i].numbers;
    final merged = _unique([...before, ...numbers]);
    final added = merged.length - before.length;
    if (added == 0) return 0;
    _lessons[i] = _lessons[i].copyWith(numbers: merged, updatedAt: _nowMs);
    _changed();
    return added;
  }

  void removeFromLesson(String id, int number) {
    final i = _lessons.indexWhere((l) => l.id == id);
    if (i < 0) return;
    _lessons[i] = _lessons[i].copyWith(
      numbers: [for (final n in _lessons[i].numbers) if (n != number) n],
      updatedAt: _nowMs,
    );
    _changed();
  }

  void deleteLesson(String id) {
    final before = _lessons.length;
    _lessons.removeWhere((l) => l.id == id);
    if (_lessons.length != before) _changed();
  }

  // ---- Phòng thi bạn bè: khóa sau khi đúng dưới 50% ----

  /// True after a friend-room exam scored under half: the learner cannot open
  /// or join a friend room until they pass a practice exam on this phone.
  bool get roomLocked => _roomLocked;

  /// Code of the friend room this phone last opened, to get back into it.
  String? get lastRoom => _lastRoom;

  void setLastRoom(String? code) {
    if (_lastRoom == code) return;
    _lastRoom = code;
    _changed();
  }

  // ---- Gói Pro ----

  /// End of the account's Pro plan, as last read from the server (kept on the
  /// phone so it still applies offline). Null = free.
  DateTime? get proUntil => _proUntil == null ? null : DateTime.fromMillisecondsSinceEpoch(_proUntil!);

  bool get isPro => _proUntil != null && _proUntil! > _nowMs;

  /// Sets the plan read from the server. Becoming Pro keeps every saved
  /// question and lesson for good.
  void setProUntil(DateTime? until) {
    final ms = until?.millisecondsSinceEpoch;
    if (ms == _proUntil) return;
    _proUntil = ms;
    if (isPro) {
      final now = _nowMs;
      for (var i = 0; i < _lessons.length; i++) {
        if (_lessons[i].keepUntil != null && _lessons[i].aliveAt(now)) {
          _lessons[i] = _lessons[i].copyWith(updatedAt: now, keepForever: true);
        }
      }
      for (final e in _stats.entries.toList()) {
        if (e.value.savedAt(now) && e.value.savedUntil != null) {
          _stats[e.key] = e.value.withKeep(null);
        }
      }
    }
    _changed();
  }

  /// Nickname shown to the other members of a friend room (kept on this
  /// phone only). Null until the learner chooses one.
  String? get roomName => _roomName;

  void setRoomName(String name) {
    final n = name.trim();
    final clipped = n.length <= 30 ? n : n.substring(0, 30);
    if (clipped.isEmpty || clipped == _roomName) return;
    _roomName = clipped;
    _changed();
  }

  void lockRooms() {
    if (_roomLocked) return;
    _roomLocked = true;
    _changed();
  }

  ProgressSummary summary(int totalQuestions) {
    var correct = 0;
    var wrong = 0;
    for (final s in _stats.values) {
      if (s.lastCorrect == true) correct++;
      if (s.lastCorrect == false) wrong++;
    }
    return ProgressSummary(
      total: totalQuestions,
      correct: correct,
      wrong: wrong,
      doing: _session?.remaining ?? 0,
    );
  }

  /// Progress of one chapter: (correct, wrong, total) by latest attempt.
  ({int correct, int wrong, int total}) chapterProgress(Iterable<int> numbers) {
    var correct = 0;
    var wrong = 0;
    var total = 0;
    for (final n in numbers) {
      total++;
      final last = statOf(n).lastCorrect;
      if (last == true) correct++;
      if (last == false) wrong++;
    }
    return (correct: correct, wrong: wrong, total: total);
  }
}
