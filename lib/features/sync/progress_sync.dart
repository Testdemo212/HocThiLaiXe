import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';

import '../../core/security/app_integrity.dart';

import '../practice/data/study_store.dart';

/// Where an account's backup lives. Abstract so tests run without Firebase.
abstract class RemoteProgress {
  Future<Map<String, dynamic>?> read(String uid);
  Future<void> write(String uid, Map<String, dynamic> snapshot);
}

/// One document per account: `users/{uid}` holds the licence and the
/// per-question statistics; `userLessons/{uid}` holds the learner's own
/// lessons (see firestore.rules). The lessons live in their own document so a
/// problem there can never stop the progress backup.
class FirestoreRemoteProgress implements RemoteProgress {
  FirestoreRemoteProgress([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;
  String? _lastLessons;

  @override
  Future<Map<String, dynamic>?> read(String uid) async {
    final snap = await _db.collection('users').doc(uid).get();
    final data = snap.data();
    List<dynamic>? lessons;
    try {
      final l = await _db.collection('userLessons').doc(uid).get();
      final raw = l.data()?['lessons'];
      if (raw is List) lessons = raw;
    } catch (_) {
      // Not published yet or offline: progress still restores.
    }
    if (data == null && lessons == null) return null;
    return {...?data, if (lessons != null) 'lessons': lessons};
  }

  @override
  Future<void> write(String uid, Map<String, dynamic> snapshot) async {
    await _db.collection('users').doc(uid).set({
      'license': snapshot['license'],
      'stats': snapshot['stats'],
      'updatedAt': FieldValue.serverTimestamp(),
      'v': 1,
    });
    final lessons = snapshot['lessons'];
    if (lessons is! List) return;
    final encoded = jsonEncode(lessons);
    if (encoded == _lastLessons) return;
    try {
      await _db.collection('userLessons').doc(uid).set({
        'lessons': lessons,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      _lastLessons = encoded;
    } catch (_) {
      // Retried with the next backup.
    }
  }
}

/// Keeps the learner's progress on this phone and backs it up to their
/// account, so a new phone or a reinstall continues where they were (and
/// random exams keep avoiding questions already taken).
///
/// The phone stays the source of truth and works offline. To stay inside the
/// free Firestore quota the backup is written rarely: right after signing in,
/// when the app goes to the background, and after an exam is submitted, at
/// most once every [minInterval], and only when something changed.
class ProgressSync with WidgetsBindingObserver {
  ProgressSync({
    required this.store,
    required this.remote,
    required Stream<String?> uidChanges,
    this.minInterval = const Duration(minutes: 2),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now {
    _uidSub = uidChanges.listen(_onUid);
    _lastHistory = store.history.length;
    store.addListener(_onStoreChanged);
  }

  final StudyStore store;
  final RemoteProgress remote;
  final Duration minInterval;
  final DateTime Function() _clock;

  late final StreamSubscription<String?> _uidSub;
  String? _uid;
  String? _lastPushed;
  DateTime? _lastPushAt;
  int _lastHistory = 0;
  bool _busy = false;
  String? _restoreUid;
  Completer<bool>? _restore;

  /// The running sync of the app, if Firebase started.
  static ProgressSync? current;

  /// Completes when the backup of [uid] has been read and merged into this
  /// phone (true), or could not be read (false). Anything that writes the
  /// backup right after a sign-in must wait for it, or the phone's data
  /// (possibly empty) would overwrite the account's backup.
  Future<bool> restoredFor(String uid) {
    final r = _restore;
    if (_restoreUid != uid || r == null) return Future.value(false);
    return r.future;
  }

  /// Starts syncing with Firebase. Does nothing when Firebase is not ready.
  static ProgressSync? start(StudyStore store) {
    try {
      final sync = ProgressSync(
        store: store,
        remote: FirestoreRemoteProgress(),
        uidChanges: FirebaseAuth.instance.authStateChanges().map((u) => u?.uid),
      );
      WidgetsBinding.instance.addObserver(sync);
      return current = sync;
    } catch (_) {
      return null;
    }
  }

  Future<void> _onUid(String? uid) async {
    if (!AppIntegrity.isOfficial) uid = null;
    _uid = uid;
    _lastPushed = null;
    final restore = Completer<bool>();
    _restoreUid = uid;
    _restore = restore;
    if (uid == null) {
      restore.complete(false);
      return;
    }
    try {
      // After a wipe that has not reached the account yet, the old backup must
      // not come back: skip the merge, the push below overwrites it.
      final data = store.cloudWipePendingFor(uid) ? null : await remote.read(uid);
      if (data != null && _uid == uid) store.mergeCloud(data);
      if (!restore.isCompleted) restore.complete(_uid == uid);
    } catch (_) {
      // Offline or not allowed: keep working on the phone, retry later.
      if (!restore.isCompleted) restore.complete(false);
    }
    await push(force: true);
  }

  void _onStoreChanged() {
    // A submitted exam adds a history record: back up soon after it.
    final n = store.history.length;
    final examDone = n > _lastHistory;
    _lastHistory = n;
    final uid = _uid;
    if (uid != null && store.cloudWipePendingFor(uid)) {
      push(force: true);
    } else if (examDone) {
      push();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      push(force: true);
    }
  }

  /// Writes the backup if signed in, something changed and (unless [force])
  /// the last write is at least [minInterval] old.
  Future<void> push({bool force = false}) async {
    if (!AppIntegrity.isOfficial) return;
    final uid = _uid;
    if (uid == null || _busy) return;
    // Never back up before the account's backup has been merged in.
    if (_restore != null && !_restore!.isCompleted) return;
    final now = _clock();
    if (!force && _lastPushAt != null && now.difference(_lastPushAt!) < minInterval) return;
    final snapshot = store.cloudSnapshot();
    final encoded = jsonEncode(snapshot);
    final wiping = store.cloudWipePendingFor(uid);
    if (encoded == _lastPushed && !wiping) return;
    _busy = true;
    try {
      await remote.write(uid, snapshot);
      _lastPushed = encoded;
      _lastPushAt = now;
      // The written snapshot is the wiped state or newer: the old backup is gone.
      if (wiping) store.markCloudWiped(uid);
    } catch (_) {
      // Will try again on the next trigger.
    } finally {
      _busy = false;
    }
  }

  Future<void> dispose() async {
    store.removeListener(_onStoreChanged);
    await _uidSub.cancel();
    try {
      WidgetsBinding.instance.removeObserver(this);
    } catch (_) {}
  }
}
