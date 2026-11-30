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
  QuestionRepository({SupabaseClient? client})
      : _client = client;

  final SupabaseClient? _client;
  static const datasetVersion = '2025_v1';

  Future<QuestionDataStatus> checkConnection() async {
    SupabaseClient client;
    try {
      client = _client ?? Supabase.instance.client;
    } catch (_) {
      return const QuestionDataStatus(
        state: QuestionDataState.notConfigured,
        questionCount: 0,
        chapterCounts: {},
        message: 'Supabase chưa được khởi tạo. Kiểm tra SUPABASE_URL và SUPABASE_ANON_KEY trong GitHub Actions.',
      );
    }

    try {
      final version = await client
          .from('dataset_versions')
          .select('version_code,is_active')
          .eq('version_code', datasetVersion)
          .maybeSingle();

      if (version == null || version['is_active'] != true) {
        return const QuestionDataStatus(
          state: QuestionDataState.datasetVersionMissing,
          questionCount: 0,
          chapterCounts: {},
          message: 'Không tìm thấy bản ghi 2025_v1 đang hoạt động hoặc tài khoản anon chưa được policy RLS cho phép đọc dataset_versions.',
        );
      }

      final rows = await client
          .from('questions')
          .select('question_number,chapter_number,is_critical')
          .eq('dataset_version', datasetVersion);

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
            ? 'Đã gọi được Supabase nhưng không đọc thấy câu hỏi 2025_v1. Bảng có thể đang trống hoặc policy RLS chưa cho phép SELECT.'
            : 'Đã kết nối Supabase và đọc được dữ liệu câu hỏi.',
      );
    } on PostgrestException catch (error) {
      final detail = (error.code == '42P01' || error.code == 'PGRST205')
          ? 'Không tìm thấy bảng dữ liệu. Cần tạo schema trước khi nhập câu hỏi.'
          : error.code == '42501'
              ? 'Supabase từ chối quyền đọc. Cần kiểm tra Row Level Security (RLS) và policy SELECT.'
              : 'Supabase trả lỗi truy vấn: ${error.message}';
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
