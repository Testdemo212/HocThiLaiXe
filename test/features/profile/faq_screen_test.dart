import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/core/legal_sources.dart';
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
    // Fully inside the list viewport (not half under the app bar) before tapping.
    await tester.ensureVisible(find.text(question));
    await tester.pumpAndSettle();
    await tester.tap(find.text(question));
    await tester.pumpAndSettle();
    // The opened answer may sit just below the fold of the lazy list.
    await tester.scrollUntilVisible(
      find.textContaining('KHÔNG ĐẠT'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('KHÔNG ĐẠT'), findsOneWidget);
  });

  testWidgets('legal sources are listed with the review date and open the original', (tester) async {
    Uri? opened;
    await tester.pumpWidget(
      MaterialApp(
        theme: GlassTheme.darkTheme,
        home: FaqAndTermsScreen(opener: (uri) async {
          opened = uri;
          return true;
        }),
      ),
    );

    final first = legalSources.first;
    expect(first.title, contains('2262/CSGT-P5'));
    await tester.scrollUntilVisible(
      find.text(first.title),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Căn cứ pháp lý'), findsOneWidget);

    await tester.tap(find.text(first.title));
    await tester.pump();
    expect(opened, Uri.parse(first.url));

    // The review date note sits below the list of sources (the list is lazy).
    final note = find.textContaining('Thông tin pháp lý rà soát ngày $legalReviewedOn');
    await tester.scrollUntilVisible(
      note,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(note, findsOneWidget);
  });

  testWidgets('the disclaimer states independence and the review date',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: GlassTheme.darkTheme, home: const FaqAndTermsScreen()),
    );
    expect(
      FaqAndTermsScreen.disclaimerPoints.first,
      contains('KHÔNG phải ứng dụng chính thức'),
    );
    expect(
      FaqAndTermsScreen.disclaimerPoints.any((p) => p.contains(legalReviewedOn)),
      isTrue,
    );
  });
}
