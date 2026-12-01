import 'dart:convert';

import 'package:flutter/services.dart';

/// Illustrations extracted from the official 600-question PDF and bundled as
/// assets. `assets/questions/index.json` maps a question number to its files.
class QuestionImages {
  QuestionImages._();

  static Map<int, List<String>>? _cache;

  static Future<Map<int, List<String>>> _load() async {
    final cached = _cache;
    if (cached != null) return cached;
    final result = <int, List<String>>{};
    try {
      final raw = await rootBundle.loadString('assets/questions/index.json');
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        decoded.forEach((key, value) {
          final number = int.tryParse(key.toString());
          if (number != null && value is List) {
            result[number] = [
              for (final file in value) 'assets/questions/$file',
            ];
          }
        });
      }
    } catch (_) {
      // Missing manifest: questions are shown without illustrations.
    }
    return _cache = result;
  }

  static Future<List<String>> forQuestion(int questionNumber) async {
    final map = await _load();
    return map[questionNumber] ?? const <String>[];
  }
}
