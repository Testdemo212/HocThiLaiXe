import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/offline_bank.dart';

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

/// A question added to, or corrected in, the bundled bank by an admin
/// (for example when the authority publishes a new or revised question).
@immutable
class QuestionPatch {
  const QuestionPatch({
    required this.number,
    required this.chapter,
    required this.prompt,
    required this.options,
    required this.answer,
    required this.critical,
    required this.source,
  });

  final int number;
  final int chapter;
  final String prompt;
  final List<String> options;
  final int answer;
  final bool critical;

  /// Legal source of the question text and answer. Required.
  final String source;

  BankQuestion toQuestion() =>
      BankQuestion(number: number, chapter: chapter, prompt: prompt, options: options, answer: answer);

  Map<String, dynamic> toJson() => {
        'n': number,
        'c': chapter,
        'p': prompt,
        'o': options,
        'a': answer,
        'k': critical,
        's': source,
      };

  /// Null for anything malformed: a broken patch is skipped, never shown.
  static QuestionPatch? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final n = raw['n'], c = raw['c'], p = raw['p'], o = raw['o'], a = raw['a'], s = raw['s'];
    if (n is! int || c is! int || p is! String || o is! List || a is! int || s is! String) return null;
    final options = [
      for (final x in o)
        if (x is String && x.trim().isNotEmpty) x.trim()
    ];
    if (n < 1 || n > 9999 || !OfflineBank.chapterNames.containsKey(c)) return null;
    if (p.trim().isEmpty || s.trim().isEmpty) return null;
    if (options.length != o.length || options.length < 2 || options.length > BankQuestion.labels.length) return null;
    if (a < 0 || a >= options.length) return null;
    return QuestionPatch(
      number: n,
      chapter: c,
      prompt: p.trim(),
      options: List.unmodifiable(options),
      answer: a,
      critical: raw['k'] == true,
      source: s.trim(),
    );
  }
}

/// What the admins published in `content/current` (see firestore.rules).
@immutable
class RemoteContent {
  const RemoteContent({this.version = 0, this.notices = const [], this.questions = const [], this.pricing = ''});

  static const maxNotices = 50;
  static const maxQuestions = 300;

  final int version;
  final List<ContentNotice> notices;
  final List<QuestionPatch> questions;

  /// Price text of the Pro plan shown on "Gói Pro" (set by admins), e.g.
  /// "49.000 ₫ / 6 tháng". Empty = not shown.
  final String pricing;

  static const empty = RemoteContent();

  Map<String, dynamic> toJson() => {
        'version': version,
        'notices': [for (final n in notices) n.toJson()],
        'questions': [for (final q in questions) q.toJson()],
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
      questions: [
        for (final raw in (data['questions'] is List ? data['questions'] as List : const []))
          if (QuestionPatch.fromJson(raw) case final q?) q,
      ],
    );
  }
}

/// The bank with the admins' patches applied: a patch replaces the question
/// with the same number (its picture, if any, stays) or adds a new one, and
/// sets whether it is a critical question.
OfflineBank applyPatches(OfflineBank bank, List<QuestionPatch> patches) {
  if (patches.isEmpty) return bank;
  final byNumber = {for (final q in bank.questions) q.number: q};
  final critical = {...bank.critical};
  for (final p in patches) {
    byNumber[p.number] = p.toQuestion();
    if (p.critical) {
      critical.add(p.number);
    } else {
      critical.remove(p.number);
    }
  }
  final list = byNumber.values.toList()..sort((a, b) => a.number.compareTo(b.number));
  return OfflineBank(list, critical: critical);
}

/// Reads `content/current` once per app start and keeps the last copy on the
/// phone. Question patches take effect from the next start, so an exam never
/// changes under the learner's feet; notices show at once.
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
