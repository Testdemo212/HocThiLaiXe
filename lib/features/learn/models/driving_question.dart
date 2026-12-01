import 'package:flutter/foundation.dart';

@immutable
class DrivingQuestion {
  const DrivingQuestion({
    required this.id,
    required this.questionNumber,
    required this.chapterNumber,
    required this.prompt,
    required this.options,
    this.correctOption,
    required this.isCritical,
    this.imageUrl,
    this.explanation,
    this.tip,
    this.lawReferenceNote,
  });

  final String id;
  final int questionNumber;
  final int chapterNumber;
  final String prompt;
  final List<String> options;
  final int? correctOption;
  final bool isCritical;
  final String? imageUrl;
  final String? explanation;
  final String? tip;
  final String? lawReferenceNote;

  bool get hasValidAnswer =>
      options.length >= 2 &&
      options.length <= 6 &&
      correctOption != null &&
      correctOption! >= 0 &&
      correctOption! < options.length;

  factory DrivingQuestion.fromMap(Map<String, dynamic> map) {
    final rawOptions = map['options'];
    late final List<String> options;

    if (rawOptions is List) {
      options = rawOptions.map((value) => value.toString()).toList();
    } else if (rawOptions is Map) {
      final entries = rawOptions.entries.toList()
        ..sort((a, b) => a.key.toString().compareTo(b.key.toString()));
      options = entries
          .map((entry) => entry.value.toString())
          .where((value) => value.trim().isNotEmpty)
          .toList();
    } else {
      throw const FormatException('Trường options phải là mảng hoặc object JSON.');
    }

    if (options.length < 2 ||
        options.length > 6 ||
        options.any((value) => value.trim().isEmpty)) {
      throw const FormatException('Danh sách phương án trả lời không hợp lệ.');
    }

    final id = map['id'];
    final number = map['question_number'];
    final chapter = map['chapter_number'];
    final prompt = map['prompt'];
    final correct = map['correct_option'];
    final critical = map['is_critical'];

    if (id == null ||
        number is! num ||
        chapter is! num ||
        prompt is! String ||
        prompt.trim().isEmpty ||
        (correct != null && correct is! num) ||
        (critical != null && critical is! bool)) {
      throw const FormatException('Bản ghi câu hỏi không đúng cấu trúc Supabase.');
    }

    return DrivingQuestion(
      id: id.toString(),
      questionNumber: number.toInt(),
      chapterNumber: chapter.toInt(),
      prompt: prompt,
      options: List.unmodifiable(options),
      correctOption: (correct as num?)?.toInt(),
      isCritical: critical == true,
      imageUrl: map['image_url']?.toString(),
      explanation: map['explanation']?.toString(),
      tip: map['tip']?.toString(),
      lawReferenceNote: map['law_reference_note']?.toString(),
    );
  }
}
