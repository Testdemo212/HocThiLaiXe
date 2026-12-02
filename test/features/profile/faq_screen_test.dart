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
    const question = 'Câu điểm liệt là gì? Làm sai thì sao?';
    expect(find.text(question), findsOneWidget);

    // The list is lazy: the disclaimer section sits below the visible questions.
    await tester.scrollUntilVisible(
      find.text('Tuyên bố từ chối trách nhiệm'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Tuyên bố từ chối trách nhiệm'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(question),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('KHÔNG ĐẠT'), findsNothing);
    await tester.tap(find.text(question));
    await tester.pumpAndSettle();
    expect(find.textContaining('KHÔNG ĐẠT'), findsOneWidget);
  });
}
