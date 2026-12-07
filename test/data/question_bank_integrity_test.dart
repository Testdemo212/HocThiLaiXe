import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the 600-question bank shipped in the app against the official PDF
/// (Cục CSGT, CV 2262/CSGT-P5): every prompt, option and answer must match the
/// extraction in tools/output/questions_extracted.json, whose answers are the
/// options underlined in the PDF. Nothing may be rewritten.
void main() {
  final bank = (jsonDecode(File('assets/questions/bank.json').readAsStringSync()) as List)
      .cast<Map<String, dynamic>>();
  final extracted = {
    for (final q in (jsonDecode(File('tools/output/questions_extracted.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>())
      q['question_number'] as int: q,
  };

  test('600 questions, numbered 1-600, chapters as in the official book', () {
    expect(bank.map((q) => q['n']).toList(), List.generate(600, (i) => i + 1));
    const ranges = {1: [1, 180], 2: [181, 205], 3: [206, 263], 4: [264, 300], 5: [301, 485], 6: [486, 600]};
    for (final q in bank) {
      final r = ranges[q['c']]!;
      expect(q['n'] as int, inInclusiveRange(r[0], r[1]), reason: 'câu ${q['n']} sai chương');
    }
  });

  test('prompts, options and answers equal the PDF extraction', () {
    for (final q in bank) {
      final e = extracted[q['n']]!;
      final n = q['n'];
      expect((q['p'] as String).trim(), (e['prompt'] as String).trim(), reason: 'câu $n: đề bài');
      final options = [for (final o in e['options'] as List) ((o as Map)['text'] as String).trim()];
      expect([for (final o in q['o'] as List) (o as String).trim()], options, reason: 'câu $n: phương án');
      expect(e['correct_indexes'], [(q['a'] as int) + 1], reason: 'câu $n: đáp án');
    }
  });

  test('the 60 critical questions are exactly Phụ lục III of CV 2262', () {
    final critical = (jsonDecode(File('assets/questions/critical.json').readAsStringSync()) as List).cast<int>();
    final expected = <int>[
      for (var i = 19; i <= 28; i++) i, 30, 32, 34, 35, 47, 48, 52, 53, 55, 58,
      for (var i = 63; i <= 68; i++) i, for (var i = 70; i <= 74; i++) i, for (var i = 85; i <= 93; i++) i,
      97, 98, 102, 117, 163, 165, 167, 197, 198, 206, 215, 226, 234, 245, 246, 252, 253, 254, 255, 260,
    ];
    expect(expected.length, 60);
    expect(critical.toSet(), expected.toSet());
    expect(critical.length, 60);
  });

  test('every sa hình question (chương VI) has its picture', () {
    final index = (jsonDecode(File('assets/questions/index.json').readAsStringSync()) as Map).cast<String, dynamic>();
    for (var n = 486; n <= 600; n++) {
      final files = (index['$n'] as List?)?.cast<String>() ?? const [];
      expect(files, isNotEmpty, reason: 'câu $n thiếu hình');
      for (final f in files) {
        expect(File('assets/questions/$f').existsSync(), isTrue, reason: 'thiếu file $f');
      }
    }
  });
}
