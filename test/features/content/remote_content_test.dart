import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/data/offline_bank.dart';
import 'package:hocthilaixe_app/features/content/admin_screen.dart';
import 'package:hocthilaixe_app/features/content/notices_card.dart';
import 'package:hocthilaixe_app/features/content/remote_content.dart';

OfflineBank bank() => OfflineBank([
      for (var n = 1; n <= 5; n++)
        BankQuestion(number: n, chapter: 1, prompt: 'Câu $n', options: const ['A1', 'B1'], answer: 0),
    ], critical: const {
      2
    });

void main() {
  group('remote content', () {
    test('malformed entries are skipped, never shown', () {
      final c = RemoteContent.fromJson({
        'version': 3,
        'notices': [
          {'id': 'n1', 't': 'Quy định', 'b': 'Nội dung', 's': 'TT 108/2026', 'u': 'http://x'},
          {'id': 'n2', 't': 'Thiếu căn cứ', 'b': '', 's': ' '},
        ],
        'questions': [
          {
            'n': 3,
            'c': 1,
            'p': 'Sửa câu 3',
            'o': ['X', 'Y', 'Z'],
            'a': 2,
            'k': true,
            's': 'CV 2262'
          },
          {
            'n': 4,
            'c': 1,
            'p': 'Đáp án ngoài phạm vi',
            'o': ['X', 'Y'],
            'a': 5,
            's': 'CV'
          },
          {
            'n': 5,
            'c': 9,
            'p': 'Chương sai',
            'o': ['X', 'Y'],
            'a': 0,
            's': 'CV'
          },
          {
            'n': 6,
            'c': 1,
            'p': 'Có khoảng trống',
            'o': ['X', '', 'Z'],
            'a': 0,
            's': 'CV'
          },
          {
            'n': 7,
            'c': 1,
            'p': 'Thiếu căn cứ',
            'o': ['X', 'Y'],
            'a': 0,
            's': ''
          },
        ],
      });
      expect(c.version, 3);
      expect(c.notices.single.id, 'n1');
      expect(c.notices.single.url, isEmpty, reason: 'only https links are kept');
      expect(c.questions.single.number, 3);
    });

    test('patches replace or add questions and set the critical flag', () {
      final patched = applyPatches(bank(), const [
        QuestionPatch(
            number: 2, chapter: 1, prompt: 'Câu 2 mới', options: ['P', 'Q'], answer: 1, critical: false, source: 'CV'),
        QuestionPatch(
            number: 601, chapter: 5, prompt: 'Câu thêm', options: ['P', 'Q'], answer: 0, critical: true, source: 'CV'),
      ]);
      expect(patched.questions, hasLength(6));
      expect(patched.byNumber(2)!.prompt, 'Câu 2 mới');
      expect(patched.isCritical(2), isFalse);
      expect(patched.isCritical(601), isTrue);
      expect(patched.inChapter(5).single.number, 601);
      expect(applyPatches(bank(), const []).questions, hasLength(5));
    });
  });

  testWidgets('home shows new rules with their legal source; nothing when empty', (tester) async {
    final content = ValueNotifier(RemoteContent.empty);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: NoticesCard(content: content))));
    expect(find.text('Quy định mới'), findsNothing);
    content.value = const RemoteContent(version: 1, notices: [
      ContentNotice(
          id: 'n1',
          title: 'Cấu trúc đề mới',
          body: 'Hạng C1 60 câu',
          source: 'TT 108/2026, PL III',
          date: '01/03/2027'),
    ]);
    await tester.pump();
    expect(find.text('Quy định mới'), findsOneWidget);
    expect(find.text('Áp dụng từ 01/03/2027'), findsOneWidget);
    expect(find.text('Căn cứ: TT 108/2026, PL III'), findsOneWidget);
  });

  testWidgets('admin adds a question with a source and publishes it', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    RemoteContent? published;
    await tester.pumpWidget(MaterialApp(
      home: AdminScreen(
        bank: bank(),
        initial: RemoteContent.empty,
        publish: (c) async {
          published = c;
          return null;
        },
      ),
    ));
    await tester.tap(find.byKey(const ValueKey('admin-add-question')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('q-number')), '601');
    await tester.enterText(find.byKey(const ValueKey('q-prompt')), 'Câu hỏi mới theo văn bản');
    await tester.enterText(find.byKey(const ValueKey('q-option-0')), 'Đúng');
    await tester.enterText(find.byKey(const ValueKey('q-option-1')), 'Sai');
    // Without a legal source it is refused.
    await tester.tap(find.byKey(const ValueKey('q-save')));
    await tester.pump();
    expect(find.textContaining('văn bản căn cứ'), findsWidgets);
    await tester.enterText(find.byKey(const ValueKey('q-source')), 'Bộ câu hỏi mới, câu 601');
    await tester.tap(find.byKey(const ValueKey('q-save')));
    await tester.pumpAndSettle();
    expect(find.text('Câu hỏi mới theo văn bản'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('admin-publish')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xuất bản').last);
    await tester.pumpAndSettle();
    expect(published!.questions.single.number, 601);
    expect(published!.questions.single.source, 'Bộ câu hỏi mới, câu 601');
    expect(find.text('Đã xuất bản.'), findsOneWidget);
  });
}
