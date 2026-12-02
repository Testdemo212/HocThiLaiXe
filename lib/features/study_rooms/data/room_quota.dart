import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/room_logic.dart';

/// Daily limit of room games, kept on the device. It is an on-device
/// convenience for offline play, not an anti-abuse measure: clearing the app's
/// data resets it. A server-enforced limit is needed once real multiplayer
/// rooms exist.
class RoomQuota {
  RoomQuota(this._prefs);

  static const _dateKey = 'room_quota_date';
  static const _usedKey = 'room_quota_used';

  final SharedPreferences _prefs;

  static Future<RoomQuota> open() async => RoomQuota(await SharedPreferences.getInstance());

  @visibleForTesting
  static RoomQuota forTest(SharedPreferences prefs) => RoomQuota(prefs);

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Games used on the day of [now]. A new day starts again from 0.
  int usedOn(DateTime now) {
    if (_prefs.getString(_dateKey) != dayKey(now)) return 0;
    return _prefs.getInt(_usedKey) ?? 0;
  }

  int remainingOn(DateTime now, {int limit = RoomRules.defaultDailyLimit}) =>
      max(0, limit - usedOn(now));

  /// Uses one game. Returns false, changing nothing, when none is left.
  Future<bool> consume(DateTime now, {int limit = RoomRules.defaultDailyLimit}) async {
    final used = usedOn(now);
    if (used >= limit) return false;
    await _prefs.setString(_dateKey, dayKey(now));
    await _prefs.setInt(_usedKey, used + 1);
    return true;
  }
}
