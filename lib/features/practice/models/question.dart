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

    if (id == null ||
        number is! num ||
        chapter is! num ||
        prompt is! String ||
        prompt.trim().isEmpty ||
        (rawOptions is! Map && rawOptions is! List)) {
      throw const FormatException(
        'Dữ liệu câu hỏi không đúng cấu trúc yêu cầu.',
      );
    }

    final options = <String, String>{};
    if (rawOptions is Map) {
      for (final entry in rawOptions.entries) {
        if (entry.value is! String) {
          throw const FormatException('Phương án trả lời phải là chuỗi.');
        }
        final value = (entry.value as String).trim();
        if (value.isEmpty) continue;
        options[entry.key.toString()] = entry.value as String;
      }
    } else if (rawOptions is List) {
      for (var index = 0; index < rawOptions.length; index++) {
        final value = rawOptions[index];
        if (value is! String) {
          throw const FormatException('Phương án trả lời phải là chuỗi.');
        }
        if (value.trim().isEmpty) continue;
        options[String.fromCharCode(65 + index)] = value;
      }
    }

    if (options.length < 2 ||
        options.length > 6 ||
        options.keys.any((key) => !RegExp(r'^[A-F]$').hasMatch(key))) {
      throw const FormatException(
        'Danh sách phương án trả lời không hợp lệ.',
      );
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
      id: id.toString(),
      number: number.toInt(),
      chapterNumber: chapter.toInt(),
      prompt: prompt,
      options: Map.unmodifiable(options),
      isCritical: critical == true,
      imageUrl: image as String?,
    );
  }
}
