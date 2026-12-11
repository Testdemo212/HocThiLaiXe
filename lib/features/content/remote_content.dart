import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A rule or notice published by the app's administrators ("Quy định mới"),
/// always with the legal document it comes from.
@immutable
class ContentNotice {
  const ContentNotice({
    required this.id,
    required this.title,
    required this.body,
    required this.source,
    this.url = '',
    this.date = '',
  });

  final String id;
  final String title;
  final String body;

  /// Legal source, e.g. "Thông tư 108/2026/TT-BCA, Điều 4". Required.
  final String source;

  /// Link to the original document (https), optional.
  final String url;

  /// Date it applies from, as written by the admin (e.g. "01/03/2027").
  final String date;

  Map<String, dynamic> toJson() => {
        'id': id,
        't': title,
        'b': body,
        's': source,
        if (url.isNotEmpty) 'u': url,
        if (date.isNotEmpty) 'd': date,
      };

  static ContentNotice? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'], t = raw['t'], b = raw['b'], s = raw['s'];
    if (id is! String || t is! String || b is! String || s is! String) return null;
    if (id.isEmpty || t.trim().isEmpty || s.trim().isEmpty) return null;
    final u = raw['u'] is String ? raw['u'] as String : '';
    return ContentNotice(
      id: id,
      title: t.trim(),
      body: b.trim(),
      source: s.trim(),
      url: u.startsWith('https://') ? u : '',
      date: raw['d'] is String ? (raw['d'] as String).trim() : '',
    );
  }
}

/// What the admins published in `content/current` (see firestore.rules).
@immutable
class RemoteContent {
  const RemoteContent({this.version = 0, this.notices = const [], this.pricing = ''});

  static const maxNotices = 50;

  final int version;
  final List<ContentNotice> notices;

  /// Price text of the Pro plan shown on "Gói Pro" (set by admins), e.g.
  /// "49.000 ₫ / 6 tháng". Empty = not shown.
  final String pricing;

  static const empty = RemoteContent();

  Map<String, dynamic> toJson() => {
        'version': version,
        'notices': [for (final n in notices) n.toJson()],
        // The question bank is locked to the official set bundled in the app:
        // admins cannot add or change questions, answers or critical flags.
        'questions': const <Object>[],
        'pricing': pricing,
      };

  static RemoteContent fromJson(Map<String, dynamic>? data) {
    if (data == null) return empty;
    final version = data['version'];
    return RemoteContent(
      version: version is int ? version : 0,
      pricing: data['pricing'] is String ? (data['pricing'] as String).trim() : '',
      notices: [
        for (final raw in (data['notices'] is List ? data['notices'] as List : const []))
          if (ContentNotice.fromJson(raw) case final n?) n,
      ],
    );
  }
}

/// Reads `content/current` once per app start and keeps the last copy on the
/// phone. Notices show at once.
class ContentService {
  ContentService._();
  static final instance = ContentService._();

  static const _prefsKey = 'remote_content_v1';

  final ValueNotifier<RemoteContent> current = ValueNotifier(RemoteContent.empty);

  /// The copy saved by the previous start (used when building the bank).
  static Future<RemoteContent> cached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null) return RemoteContent.empty;
      return RemoteContent.fromJson(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    } catch (_) {
      return RemoteContent.empty;
    }
  }

  Future<void> loadCached() async => current.value = await cached();

  /// Fetches the published content; keeps the cached copy when offline.
  Future<void> refresh() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('content')
          .doc('current')
          .get()
          .timeout(const Duration(seconds: 15));
      final fresh = RemoteContent.fromJson(snap.data());
      if (fresh.version < current.value.version) return;
      current.value = fresh;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefsKey, jsonEncode(fresh.toJson()));
    } catch (_) {
      // Offline or Firebase not started: keep what we have.
    }
  }

  /// True when the signed-in account is listed in `admins/{uid}`.
  static Future<bool> isAdmin() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return false;
      final snap =
          await FirebaseFirestore.instance.collection('admins').doc(uid).get().timeout(const Duration(seconds: 15));
      return snap.exists;
    } catch (_) {
      return false;
    }
  }

  /// Publishes [content] as the next version (admins only, checked by the
  /// server rules). Returns null on success or a message.
  static Future<String?> publish(RemoteContent content) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return 'Cần đăng nhập bằng tài khoản quản trị.';
      final ref = FirebaseFirestore.instance.collection('content').doc('current');
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final now = await tx.get(ref);
        final version = (now.data()?['version'] as int?) ?? 0;
        tx.set(ref, {
          ...content.toJson(),
          'version': version + 1,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': uid,
        });
      }).timeout(const Duration(seconds: 20));
      await instance.refresh();
      return null;
    } on FirebaseException catch (e) {
      return e.code == 'permission-denied'
          ? 'Tài khoản này không có quyền quản trị, hoặc luật Firestore chưa được cập nhật.'
          : 'Không xuất bản được (${e.code}). Kiểm tra mạng rồi thử lại.';
    } catch (_) {
      return 'Không xuất bản được. Kiểm tra mạng rồi thử lại.';
    }
  }
}
