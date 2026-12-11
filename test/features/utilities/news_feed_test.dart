import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/utilities/logic/news_feed.dart';

const _feedA = '''<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0"><channel><title>A</title>
<item><title><![CDATA[CSGT xử phạt nồng độ cồn dịp cuối năm]]></title>
<description><![CDATA[<a href="x"><img src="y"></a>Lực lượng &amp; CSGT ra quân.]]></description>
<link>https://a.example/bai-1</link><pubDate>Wed, 02 Dec 2026 14:41:00 +0700</pubDate></item>
<item><title>Thi sát hạch lái xe từ 01/03/2027 có gì mới</title>
<description>Cấu trúc đề thi giấy phép lái xe</description>
<link>https://a.example/bai-2</link><pubDate>Tue, 01 Dec 2026 08:00:00 +0700</pubDate></item>
<item><title>Giá vàng hôm nay</title><description>không liên quan</description>
<link>https://a.example/bai-3</link><pubDate>Wed, 02 Dec 2026 10:00:00 +0700</pubDate></item>
<item><title></title><link>https://a.example/bai-4</link></item>
<item><title>Thiếu liên kết giao thông</title></item>
</channel></rss>''';

const _feedB = '''<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0"><channel><title>B</title>
<item><title><![CDATA[Cao tốc Bắc - Nam mở thêm đoạn mới]]></title>
<description><![CDATA[Tin giao thông]]></description>
<link><![CDATA[https://b.example/bai-1]]></link><pubDate>12/2/2026 1:41:00 PM</pubDate></item>
<item><title>CSGT xử phạt nồng độ cồn dịp cuối năm</title>
<description>Trùng liên kết với nguồn A</description>
<link>https://a.example/bai-1</link></item>
</channel></rss>''';

void main() {
  group('parseFeedDate', () {
    test('RFC 822 with a +0700 offset converts to UTC', () {
      expect(parseFeedDate('Wed, 02 Dec 2026 14:41:00 +0700'), DateTime.utc(2026, 12, 2, 7, 41));
    });

    test('short +07 and +07:00 offsets (Báo Xây dựng) are Vietnam time too', () {
      expect(parseFeedDate('Sun, 06 Dec 2026 00:30:01 +07'), DateTime.utc(2026, 12, 5, 17, 30, 1));
      expect(parseFeedDate('Sun, 06 Dec 2026 00:30:01 +07:00'), DateTime.utc(2026, 12, 5, 17, 30, 1));
    });

    test('sourceDomain shows the publisher address', () {
      expect(sourceDomain('https://www.vietnamnet.vn/bai-1.html'), 'vietnamnet.vn');
      expect(sourceDomain('https://baoxaydung.vn/a'), 'baoxaydung.vn');
    });

    test('month/day/year with AM/PM is read as Vietnam time', () {
      expect(parseFeedDate('12/2/2026 2:41:00 PM'), DateTime.utc(2026, 12, 2, 7, 41));
      expect(parseFeedDate('12/2/2026 12:05:00 AM'), DateTime.utc(2026, 12, 1, 17, 5));
    });

    test('unknown shapes give null instead of throwing', () {
      expect(parseFeedDate(null), isNull);
      expect(parseFeedDate('hôm qua'), isNull);
    });
  });

  group('parseRss', () {
    test('keeps valid items, strips HTML and CDATA, skips broken ones', () {
      final items = parseRss(_feedA, 'Báo A');
      expect(items.map((i) => i.link), [
        'https://a.example/bai-1',
        'https://a.example/bai-2',
        'https://a.example/bai-3',
      ]);
      expect(items.first.title, 'CSGT xử phạt nồng độ cồn dịp cuối năm');
      expect(items.first.summary, 'Lực lượng & CSGT ra quân.');
      expect(items.first.source, 'Báo A');
    });

    test('takes the article picture from enclosure, media or the first img', () {
      const feed = '''<rss version="2.0" xmlns:media="http://search.yahoo.com/mrss/"><channel>
<item><title>A</title><link>https://x.vn/a</link><enclosure url="https://cdn.x.vn/a.jpg" type="image/jpeg"/></item>
<item><title>B</title><link>https://x.vn/b</link><media:content url="https://cdn.x.vn/b.jpg"/></item>
<item><title>C</title><link>https://x.vn/c</link><description><![CDATA[<img src="https://cdn.x.vn/c.jpg?w=1&amp;s=2">C]]></description></item>
<item><title>D</title><link>https://x.vn/d</link><description><![CDATA[<img src="http://cdn.x.vn/d.jpg">D]]></description></item>
</channel></rss>''';
      final items = parseRss(feed, 'X');
      expect(items.map((i) => i.imageUrl), [
        'https://cdn.x.vn/a.jpg',
        'https://cdn.x.vn/b.jpg',
        'https://cdn.x.vn/c.jpg?w=1&s=2',
        null, // not https
      ]);
    });

    test('malformed XML yields an empty list', () {
      expect(parseRss('<rss><channel><item>', 'X'), isEmpty);
      expect(parseRss('không phải xml', 'X'), isEmpty);
    });

    test('long descriptions are shortened', () {
      final long = 'a' * 400;
      final items = parseRss(
        '<rss><channel><item><title>t</title><link>https://x.example/1</link>'
        '<description>$long</description></item></channel></rss>',
        'X',
      );
      expect(items.single.summary.length, lessThanOrEqualTo(180));
      expect(items.single.summary.endsWith('…'), isTrue);
    });
  });

  test('topic keywords separate traffic from driver training', () {
    expect(matchesTopic(NewsTopic.traffic, 'CSGT xử phạt nồng độ cồn'), isTrue);
    expect(matchesTopic(NewsTopic.traffic, 'Giá vàng hôm nay'), isFalse);
    // "xử phạt" alone is not traffic (seen on baochinhphu.vn, 08/12/2026).
    expect(matchesTopic(NewsTopic.traffic, 'Hình thức xử phạt khi vi phạm quy định về tiền lương'), isFalse);
    expect(matchesTopic(NewsTopic.traffic, 'Tai nạn lao động tại công trường'), isFalse);
    expect(matchesTopic(NewsTopic.traffic, 'Xử phạt tài xế xe ben chở quá tải'), isTrue);
    expect(matchesTopic(NewsTopic.training, 'Thi sát hạch lái xe từ 01/03/2027'), isTrue);
    expect(matchesTopic(NewsTopic.training, 'Cao tốc Bắc - Nam'), isFalse);
  });

  group('NewsRepository', () {
    NewsRepository repo(Map<String, String?> bodies) => NewsRepository(
          sources: [for (final url in bodies.keys) NewsSource('Nguồn', url)],
          fetcher: (uri) async {
            final body = bodies[uri.toString()];
            if (body == null) throw Exception('offline');
            return body;
          },
        );

    test('filters by topic, drops duplicate links and sorts newest first', () async {
      final result = await repo({
        'https://a.example/rss': _feedA,
        'https://b.example/rss': _feedB,
      }).load(NewsTopic.traffic);

      expect(result.items.map((i) => i.link), [
        'https://a.example/bai-1',
        'https://b.example/bai-1',
      ]);
      expect(result.reachedSources, 2);
      expect(result.totalSources, 2);

      final training = await repo({'https://a.example/rss': _feedA}).load(NewsTopic.training);
      expect(training.items.map((i) => i.link), ['https://a.example/bai-2']);
    });

    test('one failing source does not hide the others', () async {
      final result = await repo({
        'https://a.example/rss': _feedA,
        'https://down.example/rss': null,
      }).load(NewsTopic.traffic);
      expect(result.items, isNotEmpty);
      expect(result.reachedSources, 1);
      expect(result.totalSources, 2);
    });

    test('feeds are read once for both topics; force reads again', () async {
      var calls = 0;
      final repo = NewsRepository(
        sources: const [NewsSource('Báo A', 'https://a.example/rss')],
        fetcher: (_) async {
          calls++;
          return _feedA;
        },
      );
      await repo.load(NewsTopic.traffic);
      await repo.load(NewsTopic.training);
      await repo.load(NewsTopic.traffic);
      expect(calls, 1);
      await repo.load(NewsTopic.traffic, force: true);
      expect(calls, 2);
    });

    test('every source failing raises NewsUnavailable', () async {
      await expectLater(
        repo({'https://down.example/rss': null}).load(NewsTopic.traffic),
        throwsA(isA<NewsUnavailable>()),
      );
    });
  });

  test('timeAgo is short and Vietnamese', () {
    final now = DateTime.utc(2026, 12, 2, 12);
    expect(timeAgo(null, now), '');
    expect(timeAgo(now.subtract(const Duration(seconds: 20)), now), 'vừa xong');
    expect(timeAgo(now.subtract(const Duration(minutes: 5)), now), '5 phút trước');
    expect(timeAgo(now.subtract(const Duration(hours: 3)), now), '3 giờ trước');
    expect(timeAgo(now.subtract(const Duration(days: 2)), now), '2 ngày trước');
    expect(timeAgo(DateTime.utc(2026, 11, 1, 3), now), '01/11/2026');
  });

  test('decodes &apos; and numeric entities in headlines', () {
    expect(plainText('Tránh &apos;bẫy&apos; xe sau &#8211; &#x27;mẹo&#x27;'), "Tránh 'bẫy' xe sau – 'mẹo'");
  });

  test('training topic skips foreign and crime stories that only mention a licence', () {
    expect(matchesTopic(NewsTopic.training, 'Tạo bằng lái giả bằng AI để vay mua ô tô'), isFalse);
    expect(matchesTopic(NewsTopic.training, 'Lái xe tại Anh bị trừ điểm trên GPLX'), isFalse);
    expect(matchesTopic(NewsTopic.training, 'Bộ Công an dự thảo đổi mẫu giấy phép lái xe'), isTrue);
    expect(matchesTopic(NewsTopic.training, 'Trung tâm sát hạch tăng ca thi lý thuyết'), isTrue);
    expect(matchesTopic(NewsTopic.training, 'Mẹo lái xe xuống dốc hầm an toàn'), isTrue);
  });
}
