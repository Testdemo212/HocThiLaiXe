import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/profile/screens/faq_screen.dart';
import 'package:hocthilaixe_app/features/utilities/data/utility_links.dart';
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

void main() {
  late List<Uri> opened;
  Future<bool> opener(Uri uri) async {
    opened.add(uri);
    return true;
  }

  setUp(() => opened = []);

  Future<void> pump(WidgetTester tester, {String email = '', NewsRepository? news}) async {
    // Tall phone so every row is on screen; the 320x568 case has its own test.
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 2200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: UtilitiesScreen(opener: opener, newsRepository: news ?? fakeNews(), supportEmail: email),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('shows brand, news, questions, lookups and feedback on the page itself', (tester) async {
    await pump(tester);

    expect(find.text('Tiện ích'), findsOneWidget);
    expect(find.text('Học Thi GPLX (Phiên bản 1.0.0) · Phát triển bởi PYINCC'), findsOneWidget);
    // Headlines and answers are on the page, no extra screen needed.
    expect(find.text('CSGT xử phạt nồng độ cồn dịp cuối năm'), findsOneWidget);
    expect(find.textContaining('Báo thử'), findsWidgets);
    expect(find.text(FaqAndTermsScreen.faqs.first.question), findsOneWidget);
    for (final link in lookupLinks) {
      expect(find.text(link.title), findsOneWidget);
    }
    expect(find.text('Gửi góp ý, báo lỗi câu hỏi'), findsOneWidget);
    expect(find.text('Tất cả câu hỏi, căn cứ pháp lý & trách nhiệm'), findsOneWidget);
    // Nothing was opened just by looking.
    expect(opened, isEmpty);
  });

  testWidgets('a hidden tab does not fetch news', (tester) async {
    var fetches = 0;
    final repo = NewsRepository(
      sources: const [NewsSource('Báo thử', 'https://a.example/rss')],
      fetcher: (_) async {
        fetches++;
        return _feed;
      },
    );
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: TickerMode(enabled: false, child: UtilitiesScreen(opener: opener, newsRepository: repo)),
      ),
    ));
    await tester.pumpAndSettle();
    expect(fetches, 0);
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

  testWidgets('a headline opens the original article', (tester) async {
    await pump(tester);
    await tester.tap(find.text('CSGT xử phạt nồng độ cồn dịp cuối năm'));
    await tester.pump();
    expect(opened.single.toString(), 'https://a.example/bai-1');
  });

  testWidgets('driver-training news shows only its own topic', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Sát hạch & đào tạo'));
    await tester.pumpAndSettle();

    expect(find.text('Thi sát hạch lái xe từ 01/03/2027 có gì mới'), findsOneWidget);
    expect(find.text('CSGT xử phạt nồng độ cồn dịp cuối năm'), findsNothing);
  });

  testWidgets('offline news explains itself and can retry', (tester) async {
    await pump(tester, news: fakeNews(offline: true));
    expect(find.textContaining('Không tải được tin'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Không tải được tin'), findsOneWidget);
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
    expect(opened.single.queryParameters['title'], '[Học Thi GPLX] Báo lỗi câu hỏi');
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
      home: Scaffold(body: UtilitiesScreen(opener: opener, newsRepository: fakeNews())),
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
