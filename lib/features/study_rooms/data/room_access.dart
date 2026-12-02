import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../practice/data/study_store.dart';
import '../logic/room_logic.dart';

/// Why and when the room closed.
@immutable
class RoomLock {
  const RoomLock({required this.at, required this.license});

  /// When the exam that scored under 50% was submitted.
  final DateTime at;

  /// Licence class of that exam. A practice exam of the same class unlocks.
  final String license;
}

/// Room entry rule, kept on the device: a room game scored under 50% closes the
/// room. It reopens only after a practice exam of the same licence class is
/// passed (score reached and no critical question missed) later than the lock.
class RoomAccess {
  RoomAccess(this._prefs);

  static const _atKey = 'room_lock_at';
  static const _licenseKey = 'room_lock_license';

  final SharedPreferences _prefs;

  static Future<RoomAccess> open() async => RoomAccess(await SharedPreferences.getInstance());

  @visibleForTesting
  static RoomAccess forTest(SharedPreferences prefs) => RoomAccess(prefs);

  /// The latest lock ever set, even if a later pass has lifted it.
  RoomLock? get lock {
    final ms = _prefs.getInt(_atKey);
    final license = _prefs.getString(_licenseKey);
    if (ms == null || license == null) return null;
    return RoomLock(at: DateTime.fromMillisecondsSinceEpoch(ms), license: license);
  }

  Future<void> lockAt(DateTime at, String license) async {
    await _prefs.setInt(_atKey, at.millisecondsSinceEpoch);
    await _prefs.setString(_licenseKey, license);
  }

  /// A passed practice exam (not a room game) of the locked class, taken after
  /// the lock.
  static bool isLiftedBy(RoomLock lock, Iterable<ExamRecord> history) => history.any(
        (r) =>
            r.label != roomExamLabel &&
            r.license == lock.license &&
            r.passed &&
            r.at.isAfter(lock.at),
      );

  /// The lock still in force given [history], or null when the room is open.
  RoomLock? activeLock(Iterable<ExamRecord> history) {
    final current = lock;
    if (current == null || isLiftedBy(current, history)) return null;
    return current;
  }
}
