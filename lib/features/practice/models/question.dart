import 'package:flutter/foundation.dart';

@immutable
class Question {
  const Question({
    required this.id,
    required this.number,
    required this.chapterNumber,
    required this.prompt,
    required this.options,
    this.isCritical = false,
    this.imageUrl,
  });

  final String id;
  final int number;
  final int chapterNumber;
  final String prompt;
  final Map<String, String> options;
  final bool isCritical;
  final String? imageUrl;

  factory Question.fromMap(Map<String, dynamic> map) {
    final id = map['id'];
    final number = map['question_number'];
    final chapter = map['chapter_number'];
    final prompt = map['prompt'];
    final rawOptions = map['options'];
    if (id is! String || id.isEmpty ||
        number is! int || chapter is! int ||
        prompt is! String || prompt.trim().isEmpty ||
        rawOptions is! Map) {
      throw const FormatException('Dữ liệu câu hỏi không đúng cấu trúc yêu cầu.');
    }

    final options = <String, String>{};
    for (final entry in rawOptions.entries) {
      if (entry.key is! String || entry.value is! String ||
          (entry.value as String).trim().isEmpty) {
        throw const FormatException('Phương án trả lời không hợp lệ.');
      }
      options[entry.key as String] = entry.value as String;
    }
    if (options.length < 2 || options.keys.any((key) => !RegExp(r'^[A-F]$').hasMatch(key))) {
      throw const FormatException('Danh sách phương án trả lời không hợp lệ.');
    }

    final critical = map['is_critical'];
    if (critical != null && critical is! bool) {
      throw const FormatException('Trường is_critical phải là boolean.');
    }
    final image = map['image_url'];
    if (image != null && image is! String) {
      throw const FormatException('Trường image_url phải là chuỗi.');
    }

    return Question(
      id: id,
      number: number,
      chapterNumber: chapter,
      prompt: prompt,
      options: Map.unmodifiable(options),
      isCritical: critical as bool? ?? false,
      imageUrl: image as String?,
    );
  }
}
