import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/core/theme/glass_theme.dart';
import 'package:hocthilaixe_app/features/profile/screens/faq_screen.dart';

void main() {
  testWidgets('FAQ screen shows sections and expands an answer', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: GlassTheme.darkTheme, home: const FaqAndTermsScreen()),
    );

    expect(find.text('Câu hỏi thường gặp'), findsOneWidget);
    expect(find.text('Tuyên bố từ chối trách nhiệm'), findsOneWidget);

    const question = 'Câu điểm liệt là gì? Làm sai thì sao?';
    expect(find.textContaining('KHÔNG ĐẠT'), findsNothing);
    await tester.tap(find.text(question));
    await tester.pumpAndSettle();
    expect(find.textContaining('KHÔNG ĐẠT'), findsOneWidget);
  });
}
