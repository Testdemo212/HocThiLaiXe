import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../core/security/app_integrity.dart';
import '../practice/data/study_store.dart';

/// Commercial rules (12/2026), checked again by firestore.rules:
/// - "Thi đua một mình" and online rooms need an account.
/// - Every account may open [freeOpens] rooms for free, solo and online
///   together (`usage/{uid}.used`). After that, opening a room needs Pro.
///   Joining a friend's room stays free.
/// - Saved questions and "Bài học của tôi" are kept 48 hours; Pro keeps them
///   until the learner deletes them.
/// - Pro (`premium/{uid}.until`) is granted by an admin for now; Google Play
///   Billing replaces this once the app is on Google Play (its policy requires
///   Play's billing for in-app digital features).
@immutable
class ProStatus {
  const ProStatus({this.signedIn = false, this.proUntil, this.used = 0, this.known = false});

  final bool signedIn;
  final DateTime? proUntil;

  /// Free room openings already used.
  final int used;

  /// False until read from the server at least once for this account.
  final bool known;

  bool get isPro => proUntil != null && proUntil!.isAfter(DateTime.now());
  int get freeLeft => (ProService.freeOpens - used).clamp(0, ProService.freeOpens);
  bool get canOpen => isPro || freeLeft > 0;
}

class ProService {
  ProService._();
  static final instance = ProService._();

  static const freeOpens = 2;

  /// False during the trial on Galaxy Store: nothing is sold, prices are not
  /// shown, and Pro is only granted for free by an admin.
  static const salesOpen = false;
  static const _timeout = Duration(seconds: 15);

  final ValueNotifier<ProStatus> status = ValueNotifier(const ProStatus());
  StreamSubscription<User?>? _sub;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Follows the signed-in account and keeps [status] and the store's Pro
  /// date up to date.
  void start(StudyStore store) {
    try {
      _sub ??= FirebaseAuth.instance.userChanges().listen((user) => refresh(store, user?.uid));
    } catch (_) {
      // Firebase not started: everything stays free and local.
    }
  }

  Future<void> refresh(StudyStore store, String? uid) async {
    if (uid == null) {
      status.value = const ProStatus();
      store.setProUntil(null);
      return;
    }
    try {
      final premium = await _db.collection('premium').doc(uid).get().timeout(_timeout);
      final usage = await _db.collection('usage').doc(uid).get().timeout(_timeout);
      final until = premium.data()?['until'];
      final proUntil = until is Timestamp ? until.toDate() : null;
      status.value = ProStatus(
        signedIn: true,
        proUntil: proUntil,
        used: (usage.data()?['used'] as num?)?.toInt() ?? 0,
        known: true,
      );
      store.setProUntil(proUntil);
    } catch (_) {
      // Offline: keep the last known Pro date on the phone.
      status.value = ProStatus(signedIn: true, proUntil: store.proUntil);
    }
  }

  /// Uses one free opening for "Thi đua một mình" (Pro uses none). Returns
  /// null when the exam may start, otherwise a message for the learner.
  Future<String?> useSoloOpen(StudyStore store) async {
    if (!AppIntegrity.isOfficial) return AppIntegrity.blockedMessage;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return 'Cần đăng nhập để thi đua một mình.';
    await refresh(store, uid);
    final s = status.value;
    if (s.isPro) return null;
    if (!s.known) return 'Cần có mạng để mở lượt thi. Kiểm tra kết nối rồi thử lại.';
    if (s.freeLeft <= 0) return paywallMessage;
    try {
      final ref = _db.collection('usage').doc(uid);
      await _db.runTransaction((tx) async {
        final now = await tx.get(ref);
        final used = (now.data()?['used'] as num?)?.toInt() ?? 0;
        if (used >= freeOpens) throw const _NoFreeLeft();
        tx.set(ref, {'used': used + 1, 'updatedAt': FieldValue.serverTimestamp()});
      }).timeout(_timeout);
      status.value = ProStatus(signedIn: true, proUntil: s.proUntil, used: s.used + 1, known: true);
      return null;
    } on _NoFreeLeft {
      return paywallMessage;
    } catch (_) {
      return 'Chưa mở được lượt thi. Kiểm tra mạng rồi thử lại.';
    }
  }

  /// Admin: grants Pro to [uid] until [until] (server rules allow admins only).
  static Future<String?> grant(String uid, DateTime until) async {
    final me = FirebaseAuth.instance.currentUser?.uid;
    if (me == null) return 'Cần đăng nhập bằng tài khoản quản trị.';
    try {
      await FirebaseFirestore.instance.collection('premium').doc(uid.trim()).set({
        'until': Timestamp.fromDate(until),
        'plan': 'pro',
        'grantedBy': me,
        'grantedAt': FieldValue.serverTimestamp(),
      }).timeout(_timeout);
      return null;
    } on FirebaseException catch (e) {
      return e.code == 'permission-denied'
          ? 'Tài khoản này không có quyền quản trị, hoặc luật Firestore chưa được cập nhật.'
          : 'Chưa cấp được gói. Kiểm tra mạng rồi thử lại.';
    } catch (_) {
      return 'Chưa cấp được gói. Kiểm tra mạng rồi thử lại.';
    }
  }
}

const paywallMessage = 'Bạn đã dùng hết ${ProService.freeOpens} lượt mở phòng miễn phí. '
    'Ứng dụng đang thử nghiệm, chưa bán gói Pro: liên hệ trong mục Gói Pro nếu bạn cần thêm lượt.';

class _NoFreeLeft implements Exception {
  const _NoFreeLeft();
}
