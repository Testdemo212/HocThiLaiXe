class DrivingQuestion {
  const DrivingQuestion({
    required this.id,
    required this.questionNumber,
    required this.chapterNumber,
    required this.prompt,
    required this.options,
    required this.correctOption,
    required this.isCritical,
    required this.applicableLicenses,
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
  final int correctOption;
  final bool isCritical;
  final List<String> applicableLicenses;
  final String? imageUrl;
  final String? explanation;
  final String? tip;
  final String? lawReferenceNote;

  bool get hasValidAnswer =>
      options.isNotEmpty && correctOption >= 0 && correctOption < options.length;

  factory DrivingQuestion.fromMap(Map<String, dynamic> row) {
    final rawOptions = row['options'];
    final options = rawOptions is List
        ? rawOptions.map((value) => value.toString()).toList(growable: false)
        : rawOptions is Map
            ? (rawOptions.entries.toList()
                  ..sort((a, b) => a.key.toString().compareTo(b.key.toString())))
                .map((entry) => entry.value.toString())
                .toList(growable: false)
            : const <String>[];

    final rawLicenses = row['applicable_licenses'];
    final licenses = rawLicenses is List
        ? rawLicenses.map((value) => value.toString()).toList(growable: false)
        : const <String>[];

    return DrivingQuestion(
      id: row['id']?.toString() ?? '',
      questionNumber: (row['question_number'] as num?)?.toInt() ?? 0,
      chapterNumber: (row['chapter_number'] as num?)?.toInt() ?? 0,
      prompt: row['prompt']?.toString() ?? '',
      options: options,
      correctOption: (row['correct_option'] as num?)?.toInt() ?? -1,
      isCritical: row['is_critical'] == true,
      applicableLicenses: licenses,
      imageUrl: row['image_url']?.toString(),
      explanation: row['explanation']?.toString(),
      tip: row['tip']?.toString(),
      lawReferenceNote: row['law_reference_note']?.toString(),
    );
  }
}
