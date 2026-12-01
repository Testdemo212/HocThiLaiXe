import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/data/question_repository.dart';
import 'package:hocthilaixe_app/features/learn/screens/learn_screen.dart';

class _EmptyQuestionRepository extends QuestionRepository {
  @override
  Future<QuestionDataStatus> checkConnection() async {
    return const QuestionDataStatus(
      state: QuestionDataState.connectedNoQuestions,
      questionCount: 0,
      chapterCounts: {},
      message: 'Supabase đã kết nối nhưng chưa có dữ liệu câu hỏi.',
    );
  }
}

void main() {
  testWidgets(
    'shows Vietnamese display preview when the question dataset is empty',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: LearnScreen(repository: _EmptyQuestionRepository()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('XEM THỬ HIỂN THỊ NỘI DUNG'), findsOneWidget);
      expect(
        find.text('DỮ LIỆU MINH HỌA — KHÔNG PHẢI CÂU HỎI THI'),
        findsOneWidget,
      );
      expect(
        find.textContaining('khả năng hiển thị tiếng Việt'),
        findsOneWidget,
      );
      expect(find.text('Phương án minh họa A'), findsOneWidget);
      expect(find.text('Phương án minh họa D'), findsOneWidget);
    },
  );
}
