import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/utilities/data/utility_links.dart';
import 'package:hocthilaixe_app/features/utilities/logic/exam_structure_config.dart';
import 'package:hocthilaixe_app/features/utilities/logic/news_feed.dart';
import 'package:hocthilaixe_app/features/utilities/screens/utilities_screen.dart';

const _feed = '''<rss version="2.0"><channel>
<item><title>CSGT xử phạt nồng độ cồn dịp cuối năm</title><description>Lực lượng CSGT ra quân.</description>
<link>https://a.example/bai-1</link><pubDate>Wed, 02 Dec 2026 14:41:00 +0700</pubDate></item>
<item><title>Thi sát hạch lái xe từ 01/03/2027 có gì mới</title><description>Cấu trúc đề thi.</description>
<link>https://a.example/bai-2</link><pubDate>Tue, 01 Dec 2026 08:00:00 +0700</pubDate></item>
</channel></rss>''';

NewsRepository fakeNews({bool offline = false}) => NewsRepository(
      sources: const [NewsSource('Báo thử', 'https://a.example/rss')],
      fetcher: (_) async {
        if (offline) throw Exception('offline');
        return _feed;
      },
    );

const _examStructureResponse = '''
[
  {"key": "license_C1_questions_legacy", "value": "35"},
  {"key": "license_C1_duration_legacy", "value": "22"},
  {"key": "license_C1_pass_legacy", "value": "32"},
  {"key": "license_C1_questions_supported", "value": "60"},
  {"key": "license_C1_duration_supported", "value": "40"},
  {"key": "license_C1_pass_supported", "value": "54"}
]
''';

ExamStructureRepository fakeExamStructure({bool offline = false}) => ExamStructureRepository(
      fetcher: (_, __) async {
        if (offline) throw const ExamStructureUnavailable();
        return _examStructureResponse;
      },
    );

void main() {
  late List<Uri> opened;
  Future<bool> opener(Uri uri) async {
    opened.add(uri);
    return true;
  }

  setUp(() => opened = []);

  Future<void> pump(
    WidgetTester tester, {
    String email = '',
    NewsRepository? news,
    ExamStructureRepository? examStructure,
  }) async {
    // Tall phone so every row is on screen; the 320x568 case has its own test.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 2200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: UtilitiesScreen(
          opener: opener,
          newsRepository: news ?? fakeNews(),
          examStructureRepository: examStructure ?? fakeExamStructure(),
          supportEmail: email,
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('shows brand, lookups, news, feedback and information in one place', (tester) async {
    await pump(tester);

    expect(find.text('Tiện ích'), findsOneWidget);
    expect(find.text('HocThiLaiXe.app (Phiên bản 1.0.0)'), findsOneWidget);
    expect(find.text('Cấu trúc đề thi theo hạng'), findsOneWidget);
    for (final link in lookupLinks) {
      expect(find.text(link.title), findsOneWidget);
    }
    expect(find.text('Tin giao thông'), findsOneWidget);
    expect(find.text('Tin sát hạch & đào tạo lái xe'), findsOneWidget);
    expect(find.text('Gửi góp ý, báo lỗi câu hỏi'), findsOneWidget);
    expect(find.text('Câu hỏi thường gặp & Trách nhiệm'), findsOneWidget);
    // Opening the tab never hits the network or the browser.
    expect(opened, isEmpty);
  });

  testWidgets('every lookup row opens its own address', (tester) async {
    await pump(tester);
    for (final link in lookupLinks) {
      await tester.tap(find.text(link.title));
      await tester.pump();
    }
    expect(opened.map((u) => u.toString()), lookupLinks.map((l) => l.url));
    expect(lookupLinks.every((l) => Uri.parse(l.url).scheme == 'https'), isTrue);
  });

  testWidgets('news lists matching headlines with their source and opens the original', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Tin giao thông'));
    await tester.pumpAndSettle();

    expect(find.text('CSGT xử phạt nồng độ cồn dịp cuối năm'), findsOneWidget);
    expect(find.textContaining('Báo thử'), findsWidgets);
    expect(find.textContaining('Đã đọc 1/1 nguồn'), findsOneWidget);

    await tester.tap(find.text('CSGT xử phạt nồng độ cồn dịp cuối năm'));
    await tester.pump();
    expect(opened.single.toString(), 'https://a.example/bai-1');
  });

  testWidgets('driver-training news shows only its own topic', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Tin sát hạch & đào tạo lái xe'));
    await tester.pumpAndSettle();

    expect(find.text('Thi sát hạch lái xe từ 01/03/2027 có gì mới'), findsOneWidget);
    expect(find.text('CSGT xử phạt nồng độ cồn dịp cuối năm'), findsNothing);
  });

  testWidgets('offline news explains itself and can retry', (tester) async {
    await pump(tester, news: fakeNews(offline: true));
    await tester.tap(find.text('Tin giao thông'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Không tải được tin'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Không tải được tin'), findsOneWidget);
  });

  testWidgets('exam structure tile shows current and upcoming numbers for one licence', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Cấu trúc đề thi theo hạng'));
    await tester.pumpAndSettle();

    expect(find.text('Hạng C1'), findsOneWidget);
    expect(find.text('35 câu · 22 phút · đạt từ 32 câu'), findsOneWidget);
    expect(find.text('60 câu · 40 phút · đạt từ 54 câu'), findsOneWidget);
    // The rest of the tab, and opening it, never touched the network either.
    expect(opened, isEmpty);
  });

  testWidgets('exam structure tile explains itself when Supabase is unreachable, and can retry', (tester) async {
    await pump(tester, examStructure: fakeExamStructure(offline: true));
    await tester.tap(find.text('Cấu trúc đề thi theo hạng'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Không tải được dữ liệu'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Không tải được dữ liệu'), findsOneWidget);
  });

  testWidgets('without a support mailbox, feedback goes to the public issue page', (tester) async {
    await pump(tester);
    expect(find.text('Trang hỗ trợ của dự án'), findsOneWidget);

    await tester.tap(find.text('Gửi góp ý, báo lỗi câu hỏi'));
    await tester.pumpAndSettle();

    // Empty text is refused.
    await tester.tap(find.text('Gửi qua trang góp ý (GitHub)'));
    await tester.pump();
    expect(find.text('Hãy nhập nội dung trước khi gửi.'), findsOneWidget);
    expect(opened, isEmpty);

    await tester.tap(find.byKey(const ValueKey('kind-wrongQuestion')));
    await tester.enterText(find.byType(TextField), 'Câu 12 sai đáp án');
    await tester.tap(find.text('Gửi qua trang góp ý (GitHub)'));
    await tester.pump();

    expect(opened.single.host, 'github.com');
    expect(opened.single.queryParameters['title'], '[HocThiLaiXe.app] Báo lỗi câu hỏi');
    expect(opened.single.queryParameters['body'], contains('Câu 12 sai đáp án'));
  });

  testWidgets('with a support mailbox, feedback opens the mail app', (tester) async {
    await pump(tester, email: 'hotro@example.com');
    expect(find.text('Email hỗ trợ'), findsOneWidget);
    expect(find.text('hotro@example.com'), findsOneWidget);

    await tester.tap(find.text('Gửi góp ý, báo lỗi câu hỏi'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Ứng dụng rất hữu ích');
    await tester.tap(find.text('Gửi bằng email'));
    await tester.pump();

    expect(opened.single.scheme, 'mailto');
    expect(opened.single.path, 'hotro@example.com');
    expect(opened.single.queryParameters['body'], contains('Ứng dụng rất hữu ích'));
  });

  testWidgets('lays out on a 320x568 phone without overflow', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: UtilitiesScreen(
          opener: opener,
          newsRepository: fakeNews(),
          examStructureRepository: fakeExamStructure(),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    for (var i = 0; i < 5; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
