import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/learn/models/driving_question.dart';
import '../features/practice/models/question.dart';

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

  Future<Map<String, dynamic>?> _activeDataset(
    SupabaseClient client,
  ) async {
    return client
        .from('dataset_versions')
        .select('id,version_code,is_active')
        .eq('version_code', datasetVersion)
        .maybeSingle();
  }

  Future<QuestionDataStatus> checkConnection() async {
    final client = _supabase;
    if (client == null) {
      return const QuestionDataStatus(
        state: QuestionDataState.notConfigured,
        questionCount: 0,
        chapterCounts: {},
        message:
            'Supabase chưa được khởi tạo. Kiểm tra SUPABASE_URL và SUPABASE_ANON_KEY trong cấu hình build.',
      );
    }

    try {
      final version = await _activeDataset(client);
      if (version == null) {
        return const QuestionDataStatus(
          state: QuestionDataState.datasetVersionMissing,
          questionCount: 0,
          chapterCounts: {},
          message:
              'Không tìm thấy phiên bản 2025_v1 trong dữ liệu mà ứng dụng được phép đọc. Cần xác minh dataset_versions và policy SELECT cho role anon.',
        );
      }
      if (version['is_active'] != true) {
        return const QuestionDataStatus(
          state: QuestionDataState.datasetVersionMissing,
          questionCount: 0,
          chapterCounts: {},
          message: 'Đã tìm thấy 2025_v1 nhưng phiên bản chưa được kích hoạt.',
        );
      }

      final versionId = version['id'];
      if (versionId == null) {
        return const QuestionDataStatus(
          state: QuestionDataState.unavailable,
          questionCount: 0,
          chapterCounts: {},
          message: 'Bản ghi dataset_versions không có id hợp lệ.',
        );
      }

      final rows = await client
          .from('questions')
          .select('question_number,chapter_number,is_critical')
          .eq('dataset_version_id', versionId)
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
            ? 'Đã đọc được dataset 2025_v1 nhưng bảng questions chưa có bản ghi.'
            : 'Đã đọc được ${rows.length} câu hỏi từ dataset 2025_v1.',
      );
    } on PostgrestException catch (error) {
      final detail = switch (error.code) {
        '42P01' || 'PGRST205' =>
          'Không tìm thấy bảng dữ liệu. Kiểm tra schema public và tên bảng.',
        '42501' =>
          'Supabase từ chối quyền đọc. Kiểm tra GRANT SELECT và policy RLS cho role anon.',
        '42703' =>
          'Truy vấn đang tham chiếu cột không tồn tại trong schema Supabase.',
        'PGRST116' =>
          'Có nhiều hơn một bản ghi 2025_v1. Kiểm tra unique constraint của version_code.',
        _ => 'Supabase trả lỗi truy vấn ${error.code ?? 'unknown'}: ${error.message}',
      };
      return QuestionDataStatus(
        state: QuestionDataState.unavailable,
        questionCount: 0,
        chapterCounts: const {},
        message: detail,
      );
    } catch (error) {
      return QuestionDataStatus(
        state: QuestionDataState.unavailable,
        questionCount: 0,
        chapterCounts: const {},
        message: 'Không thể kiểm tra Supabase: $error',
      );
    }
  }

  /// Learning mode may reveal the answer for the specific lesson being studied.
  /// Exam mode uses [fetchExamQuestions], which deliberately excludes answer keys.
  Future<List<DrivingQuestion>> fetchLessonQuestions({
    int? chapterNumber,
  }) async {
    final client = _supabase;
    if (client == null) {
      throw const QuestionRepositoryException(
        'Supabase chưa được cấu hình.',
      );
    }

    final version = await _activeDataset(client);
    if (version == null || version['is_active'] != true) {
      throw const QuestionRepositoryException(
        'Dataset 2025_v1 chưa tồn tại hoặc chưa được kích hoạt.',
      );
    }

    final canReadAnswer = client.auth.currentSession != null;
    final lessonColumns = canReadAnswer
        ? 'id,question_number,chapter_number,prompt,options,correct_option,is_critical,image_url,explanation,tip,law_reference_note'
        : 'id,question_number,chapter_number,prompt,options,is_critical,image_url,explanation,tip,law_reference_note';

    var query = client
        .from('questions')
        .select(lessonColumns)
        .eq('dataset_version_id', version['id']);

    if (chapterNumber != null) {
      query = query.eq('chapter_number', chapterNumber);
    }

    final rows = await query
        .order('question_number', ascending: true)
        .range(0, 999);

    return rows
        .map((row) => DrivingQuestion.fromMap(row))
        .toList(growable: false);
  }

  /// Returns exam questions without the correct_option column.
  /// The server-side submit RPC remains the only exam grading authority.
  Future<List<Question>> fetchExamQuestions({
    required String licenseCode,
    int? chapterNumber,
  }) async {
    final client = _supabase;
    if (client == null) {
      throw const QuestionRepositoryException(
        'Supabase chưa được cấu hình.',
      );
    }

    final version = await _activeDataset(client);
    if (version == null || version['is_active'] != true) {
      throw const QuestionRepositoryException(
        'Dataset 2025_v1 chưa tồn tại hoặc chưa được kích hoạt.',
      );
    }

    var query = client
        .from('questions')
        .select(
          'id,question_number,chapter_number,prompt,options,is_critical,image_url,applicable_licenses',
        )
        .eq('dataset_version_id', version['id']);

    if (chapterNumber != null) {
      query = query.eq('chapter_number', chapterNumber);
    }

    final rows = await query
        .order('question_number', ascending: true)
        .range(0, 999);

    return rows.where((row) {
      final rawLicenses = row['applicable_licenses'];
      if (rawLicenses == null) return true;
      if (rawLicenses is List) {
        return rawLicenses.map((value) => value.toString()).contains(licenseCode);
      }
      return false;
    }).map((row) => Question.fromMap(row)).toList(growable: false);
  }
}

class QuestionRepositoryException implements Exception {
  const QuestionRepositoryException(this.message);
  final String message;

  @override
  String toString() => message;
}
