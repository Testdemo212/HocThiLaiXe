import 'dart:convert';

import 'package:flutter/services.dart';

/// One question of the official 600-question bank, bundled with the app so
/// practice works without a network connection.
///
/// Prompt and options are copied verbatim from the official PDF. The correct
/// answer is the option underlined in that PDF (see
/// `docs/QUESTION_BANK_VALIDATION_REPORT.md`).
class BankQuestion {
  const BankQuestion({
    required this.number,
    required this.chapter,
    required this.prompt,
    required this.options,
    required this.answer,
  });

  final int number;
  final int chapter;
  final String prompt;
  final List<String> options;

  /// Zero-based index of the correct option.
  final int answer;

  static const labels = ['A', 'B', 'C', 'D'];

  String labelAt(int index) => labels[index];
  String get answerLabel => labels[answer];

  factory BankQuestion.fromJson(Map<String, dynamic> json) {
    final options = [for (final o in json['o'] as List) (o as String).trim()];
    final answer = json['a'] as int;
    if (options.length < 2 || options.length > labels.length) {
      throw FormatException('Câu ${json['n']} có ${options.length} phương án.');
    }
    if (answer < 0 || answer >= options.length) {
      throw FormatException('Câu ${json['n']} có đáp án ngoài phạm vi.');
    }
    return BankQuestion(
      number: json['n'] as int,
      chapter: json['c'] as int,
      prompt: (json['p'] as String).trim(),
      options: List.unmodifiable(options),
      answer: answer,
    );
  }
}

/// The bundled question bank plus the set of critical ("điểm liệt") questions.
class OfflineBank {
  OfflineBank(List<BankQuestion> questions, {Set<int> critical = const {}})
      : questions = List.unmodifiable(questions),
        critical = Set.unmodifiable(critical),
        _byNumber = {for (final q in questions) q.number: q};

  final List<BankQuestion> questions;

  /// Official critical-question numbers. Empty until the owner supplies the
  /// official list (the source PDF does not mark them).
  final Set<int> critical;
  final Map<int, BankQuestion> _byNumber;

  /// Official chapter titles of the 600-question PDF.
  static const chapterNames = <int, String>{
    1: 'Quy định chung và quy tắc giao thông đường bộ',
    2: 'Văn hóa giao thông, đạo đức người lái xe, phòng cháy chữa cháy, cứu hộ cứu nạn',
    3: 'Kỹ thuật lái xe',
    4: 'Cấu tạo và sửa chữa',
    5: 'Báo hiệu đường bộ',
    6: 'Giải thế sa hình và kỹ năng xử lý tình huống giao thông',
  };

  static const chapterShortNames = <int, String>{
    1: 'Quy định chung & quy tắc giao thông',
    2: 'Văn hóa & đạo đức người lái xe',
    3: 'Kỹ thuật lái xe',
    4: 'Cấu tạo & sửa chữa',
    5: 'Báo hiệu đường bộ',
    6: 'Giải sa hình & xử lý tình huống',
  };

  BankQuestion? byNumber(int number) => _byNumber[number];

  List<BankQuestion> inChapter(int chapter) => [
        for (final q in questions)
          if (q.chapter == chapter) q
      ];

  bool isCritical(int number) => critical.contains(number);

  List<BankQuestion> get criticalQuestions => [
        for (final q in questions)
          if (critical.contains(q.number)) q
      ];

  static OfflineBank parse(String bankJson, {String criticalJson = '[]'}) {
    final list = jsonDecode(bankJson) as List;
    final questions = [
      for (final item in list) BankQuestion.fromJson(Map<String, dynamic>.from(item as Map)),
    ];
    final critical = <int>{
      for (final n in jsonDecode(criticalJson) as List) n as int,
    };
    return OfflineBank(questions, critical: critical);
  }

  static OfflineBank? _cache;

  /// Set once at start-up to apply the admins' question updates (see
  /// lib/features/content/remote_content.dart) to the bundled bank.
  static Future<OfflineBank> Function(OfflineBank bundled)? postLoad;

  static Future<OfflineBank> load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final bank = await rootBundle.loadString('assets/questions/bank.json');
    String critical = '[]';
    try {
      critical = await rootBundle.loadString('assets/questions/critical.json');
    } catch (_) {
      // No official critical list bundled yet.
    }
    var loaded = parse(bank, criticalJson: critical);
    final hook = postLoad;
    if (hook != null) {
      try {
        loaded = await hook(loaded);
      } catch (_) {
        // A bad update never stops the bundled bank from working.
      }
    }
    return _cache = loaded;
  }
}
