import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/driving_question.dart';

enum QuestionDataState {
  notConfigured,
  connectedNoQuestions,
  connectedWithQuestions,
  datasetVersionMissing,
  unavailable,
}

class QuestionDataStatus {
  const QuestionDataStatus({
    required this.state,
    required this.questionCount,
    required this.chapterCounts,
    this.message,
  });

  final QuestionDataState state;
  final int questionCount;
  final Map<int, int> chapterCounts;
  final String? message;

  bool get isConnected =>
      state == QuestionDataState.connectedNoQuestions ||
      state == QuestionDataState.connectedWithQuestions;
}

class QuestionRepository {
  QuestionRepository({SupabaseClient? client}) : _client = client;

  final SupabaseClient? _client;
  static const datasetVersion = '2025_v1';

  SupabaseClient? get _supabase {
    if (_client != null) return _client;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _activeDataset(SupabaseClient client) async {
    return client
        .from('dataset_versions')
        .select('id,version_code,is_active')
        .eq('version_code', datasetVersion)
        .maybeSingle();
  }

  Future<List<DrivingQuestion>> fetchQuestions({
    int? chapterNumber,
  }) async {
    final client = _supabase;
    if (client == null) {
      throw const QuestionRepositoryException(
        'Supabase chưa được cấu hình. Không thể tải bộ câu hỏi.',
      );
    }

    final version = await _activeDataset(client);
    if (version == null || version['is_active'] != true) {
      throw const QuestionRepositoryException(
        'Chưa có dataset 2025_v1 đang hoạt động trong dataset_versions.',
      );
    }

    var query = client
        .from('questions')
        .select(
          'id,dataset_version_id,question_number,chapter_number,prompt,options,'
          'correct_option,is_critical,applicable_licenses,image_url,explanation,'
          'tip,law_reference_note',
        )
        .eq('dataset_version_id', version['id']);

    if (chapterNumber != null) {
      query = query.eq('chapter_number', chapterNumber);
    }

    final rows = await query
        .order('question_number', ascending: true)
        .range(0, 999);

    return rows
        .map((row) => DrivingQuestion.fromMap(row))
        .where((question) =>
            question.questionNumber > 0 &&
            question.prompt.trim().isNotEmpty &&
            question.hasValidAnswer)
        .toList(growable: false);
  }

  Future<QuestionDataStatus> checkConnection() async {
    final client = _supabase;
    if (client == null) {
      return const QuestionDataStatus(
        state: QuestionDataState.notConfigured,
        questionCount: 0,
        chapterCounts: {},
        message:
            'Supabase chưa được khởi tạo. Kiểm tra SUPABASE_URL và SUPABASE_ANON_KEY.',
      );
    }

    try {
      final version = await _activeDataset(client);
      if (version == null || version['is_active'] != true) {
        return const QuestionDataStatus(
          state: QuestionDataState.datasetVersionMissing,
          questionCount: 0,
          chapterCounts: {},
          message: 'Không tìm thấy dataset 2025_v1 đang hoạt động.',
        );
      }

      final rows = await client
          .from('questions')
          .select('question_number,chapter_number')
          .eq('dataset_version_id', version['id'])
          .order('question_number', ascending: true)
          .range(0, 999);

      final counts = <int, int>{};
      for (final row in rows) {
        final chapter = (row['chapter_number'] as num?)?.toInt();
        if (chapter != null) {
          counts[chapter] = (counts[chapter] ?? 0) + 1;
        }
      }

      return QuestionDataStatus(
        state: rows.isEmpty
            ? QuestionDataState.connectedNoQuestions
            : QuestionDataState.connectedWithQuestions,
        questionCount: rows.length,
        chapterCounts: counts,
        message: rows.isEmpty
            ? 'Supabase đã kết nối và đọc được dataset, nhưng bảng questions chưa có câu hỏi.'
            : 'Đã đọc được ${rows.length} câu hỏi từ dataset 2025_v1.',
      );
    } on PostgrestException catch (error) {
      return QuestionDataStatus(
        state: QuestionDataState.unavailable,
        questionCount: 0,
        chapterCounts: const {},
        message: 'Lỗi Supabase [${error.code}]: ${error.message}',
      );
    } catch (error) {
      return QuestionDataStatus(
        state: QuestionDataState.unavailable,
        questionCount: 0,
        chapterCounts: const {},
        message: 'Không thể kiểm tra dữ liệu: $error',
      );
    }
  }

  Future<List<DrivingQuestion>> createExamQuestions({
    required String licenseCode,
    required int questionCount,
  }) async {
    final allQuestions = await fetchQuestions();
    final eligible = allQuestions.where((question) {
      return question.applicableLicenses.isEmpty ||
          question.applicableLicenses.contains(licenseCode);
    }).toList();

    if (eligible.length < questionCount) {
      throw QuestionRepositoryException(
        'Bộ đề $licenseCode hiện có ${eligible.length}/$questionCount câu phù hợp. '
        'Cần nhập đủ dữ liệu trước khi thi.',
      );
    }

    eligible.shuffle(Random.secure());
    return eligible.take(questionCount).toList(growable: false);
  }

  Future<void> savePracticeResult({
    required String licenseCode,
    required int score,
    required int totalQuestions,
    required bool passed,
    required bool failedCritical,
    required int timeSpentSeconds,
  }) async {
    final client = _supabase;
    final userId = client?.auth.currentUser?.id;
    if (client == null || userId == null) return;

    await client.from('practice_history').insert({
      'user_id': userId,
      'license_code': licenseCode,
      'score': score,
      'total_questions': totalQuestions,
      'passed': passed,
      'failed_critical': failedCritical,
      'time_spent_seconds': timeSpentSeconds,
    });
  }
}

class QuestionRepositoryException implements Exception {
  const QuestionRepositoryException(this.message);
  final String message;

  @override
  String toString() => message;
}
