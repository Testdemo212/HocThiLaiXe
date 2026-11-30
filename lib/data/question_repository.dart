import 'package:supabase_flutter/supabase_flutter.dart';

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

  Future<QuestionDataStatus> checkConnection() async {
    late final SupabaseClient client;
    try {
      client = _client ?? Supabase.instance.client;
    } catch (_) {
      return const QuestionDataStatus(
        state: QuestionDataState.notConfigured,
        questionCount: 0,
        chapterCounts: {},
        message:
            'Supabase chưa được khởi tạo. Kiểm tra SUPABASE_URL và SUPABASE_ANON_KEY trong cấu hình build.',
      );
    }

    try {
      // Resolve the version by its public code first. The actual FK on
      // questions is dataset_version_id -> dataset_versions.id.
      final version = await client
          .from('dataset_versions')
          .select('id,version_code,is_active')
          .eq('version_code', datasetVersion)
          .maybeSingle();

      if (version == null) {
        return const QuestionDataStatus(
          state: QuestionDataState.datasetVersionMissing,
          questionCount: 0,
          chapterCounts: {},
          message:
              'Không tìm thấy phiên bản 2025_v1 trong dữ liệu mà ứng dụng được phép đọc. Cần xác minh bản ghi dataset_versions và policy SELECT cho role anon; hai trường hợp này không thể phân biệt chỉ từ kết quả rỗng của RLS.',
        );
      }

      if (version['is_active'] != true) {
        return const QuestionDataStatus(
          state: QuestionDataState.datasetVersionMissing,
          questionCount: 0,
          chapterCounts: {},
          message:
              'Đã tìm thấy 2025_v1 nhưng phiên bản chưa được đặt is_active = true.',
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

      // Filter by the real foreign-key column; there is no
      // questions.dataset_version column in the current schema.
      final rows = await client
          .from('questions')
          .select('question_number,chapter_number,is_critical')
          .eq('dataset_version_id', versionId);

      final counts = <int, int>{};
      for (final row in rows) {
        final chapter = row['chapter_number'];
        if (chapter is int) {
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
            ? 'Đã đọc được phiên bản 2025_v1 nhưng chưa đọc thấy câu hỏi. Bảng questions có thể chưa được nhập dữ liệu hoặc policy SELECT cho anon chưa cho phép đọc.'
            : 'Đã kết nối Supabase và đọc được dữ liệu câu hỏi 2025_v1.',
      );
    } on PostgrestException catch (error) {
      final detail = switch (error.code) {
        '42P01' || 'PGRST205' =>
          'Không tìm thấy bảng dữ liệu. Kiểm tra schema public và tên bảng.',
        '42501' =>
          'Supabase từ chối quyền đọc. Kiểm tra GRANT SELECT và policy RLS cho role anon.',
        '42703' =>
          'Truy vấn đang tham chiếu cột không tồn tại trong schema Supabase. Cần đối chiếu lại tên cột.',
        'PGRST116' =>
          'Truy vấn yêu cầu một bản ghi duy nhất nhưng dữ liệu trả về không duy nhất. Kiểm tra trùng version_code 2025_v1.',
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
}
