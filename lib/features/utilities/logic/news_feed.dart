import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

/// The two news tabs in "Tiện ích".
enum NewsTopic {
  traffic('Tin giao thông'),
  training('Tin sát hạch & đào tạo lái xe');

  const NewsTopic(this.title);
  final String title;
}

class NewsSource {
  const NewsSource(this.name, this.url);
  final String name;
  final String url;
}

class NewsItem {
  const NewsItem({
    required this.title,
    required this.summary,
    required this.link,
    required this.source,
    this.published,
    this.imageUrl,
  });

  final String title;
  final String summary;
  final String link;
  final String source;
  final DateTime? published;

  /// Picture the publisher attaches to the article in its feed, if any.
  final String? imageUrl;
}

/// Public RSS feeds the app reads. The app only shows the headline, a short
/// excerpt and the publisher's name, and opens the original article in the
/// browser; it never copies full articles.
const newsSources = <NewsSource>[
  // Checked 06/12/2026: each answers 200 with fresh items. VnExpress feeds
  // were dropped (404).
  NewsSource('VietNamNet', 'https://vietnamnet.vn/rss/oto-xe-may.rss'),
  NewsSource('Báo Xây dựng', 'https://baoxaydung.vn/rss/giao-thong.rss'),
  NewsSource('Thanh Niên', 'https://thanhnien.vn/rss/xe.rss'),
  NewsSource('Tuổi Trẻ', 'https://tuoitre.vn/rss/xe.rss'),
  NewsSource('Tuổi Trẻ', 'https://tuoitre.vn/rss/phap-luat.rss'),
  NewsSource('Báo Chính phủ', 'https://baochinhphu.vn/rss'),
];

/// Words that make a story a traffic story on their own.
const _trafficKeywords = <String>[
  'giao thông',
  'csgt',
  'nồng độ cồn',
  'phạt nguội',
  'biển báo',
  'cao tốc',
  'đèn tín hiệu',
  'vượt đèn đỏ',
  'đăng kiểm',
  'mũ bảo hiểm',
];

/// Words used in many other fields ("xử phạt" vi phạm tiền lương, "tai nạn"
/// lao động): they count only next to a vehicle word.
const _trafficWeakKeywords = <String>['xử phạt', 'tai nạn', 'tốc độ', 'vi phạm'];
const _vehicleWords = <String>[
  'ô tô',
  'xe máy',
  'xe tải',
  'xe khách',
  'xe ben',
  'xe container',
  'lái xe',
  'tài xế',
  'người điều khiển',
  'phương tiện',
];

/// Words that make a story about licences, exams or driver training on their own.
const _trainingKeywords = <String>[
  'thi bằng',
  'trung tâm sát hạch',
  'sát hạch',
  'đào tạo lái xe',
  'thi lái xe',
  'học lái xe',
  'cấp giấy phép lái',
  'đổi giấy phép lái',
  'đổi bằng lái',
  'bộ câu hỏi',
  // Driving lessons and tips for new drivers.
  'kỹ năng lái',
  'kinh nghiệm lái',
  'mẹo lái',
  'tài xế mới',
  'người mới lái',
  'mới học lái',
  'lái xe an toàn',
];

/// Licence words that also appear in foreign or crime stories ("bằng lái giả",
/// "tài xế tại Anh bị trừ điểm GPLX"): they count only next to a word about
/// Vietnamese rules.
const _trainingWeakKeywords = <String>['giấy phép lái', 'bằng lái', 'gplx'];
const _ruleWords = <String>[
  'thông tư',
  'nghị định',
  'bộ công an',
  'csgt',
  'cảnh sát giao thông',
  'quy định mới',
  'dự thảo'
];

bool matchesTopic(NewsTopic topic, String text) {
  final haystack = text.toLowerCase();
  if (topic == NewsTopic.training) {
    return _trainingKeywords.any(haystack.contains) ||
        (_trainingWeakKeywords.any(haystack.contains) && _ruleWords.any(haystack.contains));
  }
  if (_trafficKeywords.any(haystack.contains)) return true;
  return _trafficWeakKeywords.any(haystack.contains) && _vehicleWords.any(haystack.contains);
}

/// Removes tags and decodes the handful of entities RSS descriptions carry.
String plainText(String raw) {
  final noTags = raw.replaceAll(RegExp(r'<[^>]*>'), ' ');
  return noTags
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&apos;', "'")
      .replaceAllMapped(RegExp(r'&#(x?)([0-9a-fA-F]+);'), (m) {
        final code = int.tryParse(m.group(2)!, radix: m.group(1)!.isEmpty ? 10 : 16);
        return code == null ? m.group(0)! : String.fromCharCode(code);
      })
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

const _months = <String, int>{
  'jan': 1,
  'feb': 2,
  'mar': 3,
  'apr': 4,
  'may': 5,
  'jun': 6,
  'jul': 7,
  'aug': 8,
  'sep': 9,
  'oct': 10,
  'nov': 11,
  'dec': 12,
};

/// Parses the two date shapes seen in the feeds:
/// RFC 822 ("Wed, 02 Dec 2026 14:41:00 +0700") and "12/2/2026 2:41:00 PM".
/// Returns null when the text matches neither.
DateTime? parseFeedDate(String? raw) {
  if (raw == null) return null;
  final text = raw.trim();
  final rfc = RegExp(
    r'(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})\s+(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([+-]\d{2}:?(?:\d{2})?|GMT|UTC)?',
  ).firstMatch(text);
  if (rfc != null) {
    final month = _months[rfc.group(2)!.toLowerCase()];
    if (month == null) return null;
    final offset = rfc.group(7);
    var minutes = 0;
    if (offset != null && (offset.startsWith('+') || offset.startsWith('-'))) {
      final sign = offset.startsWith('-') ? -1 : 1;
      // "+0700", "+07:00" and "+07" (Báo Xây dựng) all mean UTC+7.
      final digits = offset.substring(1).replaceAll(':', '');
      final mm = digits.length >= 4 ? int.parse(digits.substring(2, 4)) : 0;
      minutes = sign * (int.parse(digits.substring(0, 2)) * 60 + mm);
    }
    final utc = DateTime.utc(
      int.parse(rfc.group(3)!),
      month,
      int.parse(rfc.group(1)!),
      int.parse(rfc.group(4)!),
      int.parse(rfc.group(5)!),
      int.parse(rfc.group(6) ?? '0'),
    );
    return utc.subtract(Duration(minutes: minutes));
  }
  final us = RegExp(r'^(\d{1,2})/(\d{1,2})/(\d{4})\s+(\d{1,2}):(\d{2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
      .firstMatch(text);
  if (us != null) {
    var hour = int.parse(us.group(4)!) % 12;
    if (us.group(7)!.toUpperCase() == 'PM') hour += 12;
    // This feed publishes Vietnam local time (UTC+7).
    return DateTime.utc(
      int.parse(us.group(3)!),
      int.parse(us.group(1)!),
      int.parse(us.group(2)!),
      hour,
      int.parse(us.group(5)!),
      int.parse(us.group(6)!),
    ).subtract(const Duration(hours: 7));
  }
  return null;
}

List<NewsItem> _parseJob((String, String) job) => parseRss(job.$1, job.$2);

/// The publisher's web address shown under a headline, e.g. "vietnamnet.vn".
String sourceDomain(String link) {
  final host = Uri.tryParse(link)?.host ?? '';
  return host.startsWith('www.') ? host.substring(4) : host;
}

/// The article picture: <enclosure>, <media:content>/<media:thumbnail>, or the
/// first <img> in the description. Only https addresses are kept.
String? _imageOf(XmlElement item, String rawDescription) {
  String? pick(String? url) {
    final u = url?.trim().replaceAll('&amp;', '&');
    return (u != null && u.startsWith('https://')) ? u : null;
  }

  for (final e in item.childElements) {
    final name = e.name.local;
    if (name == 'enclosure') {
      final type = e.getAttribute('type') ?? '';
      final url = pick(e.getAttribute('url'));
      if (url != null && (type.isEmpty || type.startsWith('image'))) return url;
    }
    if ((name == 'content' || name == 'thumbnail') && e.name.prefix == 'media') {
      final url = pick(e.getAttribute('url'));
      if (url != null) return url;
    }
  }
  final m = RegExp(r'''<img[^>]+src=["']([^"']+)["']''', caseSensitive: false).firstMatch(rawDescription);
  return pick(m?.group(1));
}

/// Parses an RSS 2.0 document. Malformed XML yields an empty list.
List<NewsItem> parseRss(String body, String sourceName) {
  final XmlDocument doc;
  try {
    doc = XmlDocument.parse(body);
  } on XmlException {
    return const [];
  }
  final items = <NewsItem>[];
  for (final node in doc.findAllElements('item')) {
    final title = plainText(node.getElement('title')?.innerText ?? '');
    final link = (node.getElement('link')?.innerText ?? '').trim();
    if (title.isEmpty || !link.startsWith('http')) continue;
    final rawDescription = node.getElement('description')?.innerText ?? '';
    var summary = plainText(rawDescription);
    if (summary.length > 180) summary = '${summary.substring(0, 177).trimRight()}…';
    items.add(NewsItem(
      title: title,
      summary: summary,
      link: link,
      source: sourceName,
      published: parseFeedDate(node.getElement('pubDate')?.innerText),
      imageUrl: _imageOf(node, rawDescription),
    ));
  }
  return items;
}

/// Short Vietnamese relative time: "vừa xong", "5 phút trước", "3 giờ trước",
/// then the calendar date.
String timeAgo(DateTime? published, DateTime now) {
  if (published == null) return '';
  final diff = now.toUtc().difference(published.toUtc());
  if (diff.isNegative || diff.inMinutes < 1) return 'vừa xong';
  if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
  if (diff.inHours < 24) return '${diff.inHours} giờ trước';
  if (diff.inDays < 7) return '${diff.inDays} ngày trước';
  final local = published.toUtc().add(const Duration(hours: 7));
  return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year}';
}

typedef FeedFetcher = Future<String> Function(Uri url);

Future<String> httpFeedFetcher(Uri url) async {
  final response =
      await http.get(url, headers: const {'User-Agent': 'HocThiGPLX/1 (Android)'}).timeout(const Duration(seconds: 12));
  if (response.statusCode != 200) {
    throw http.ClientException('HTTP ${response.statusCode}', url);
  }
  return utf8.decode(response.bodyBytes, allowMalformed: true);
}

class NewsResult {
  const NewsResult({
    required this.items,
    required this.reachedSources,
    required this.totalSources,
    this.fetchedAt,
  });
  final List<NewsItem> items;

  /// When the feeds were read.
  final DateTime? fetchedAt;
  final int reachedSources;
  final int totalSources;
}

/// Thrown when every source failed (typically: no internet).
class NewsUnavailable implements Exception {
  const NewsUnavailable();
}

class NewsRepository {
  NewsRepository({FeedFetcher? fetcher, List<NewsSource>? sources})
      : _fetch = fetcher ?? httpFeedFetcher,
        _sources = sources ?? newsSources;

  final FeedFetcher _fetch;
  final List<NewsSource> _sources;

  /// Feeds are read once and shared by both topics and the full-list screen
  /// for [cacheFor], so switching topic or opening "Xem thêm" is instant.
  static const cacheFor = Duration(minutes: 10);
  Future<List<List<NewsItem>?>>? _feeds;
  DateTime? _feedsAt;

  Future<List<List<NewsItem>?>> _readFeeds({required bool force}) {
    final at = _feedsAt;
    if (!force && _feeds != null && at != null && DateTime.now().difference(at) < cacheFor) {
      return _feeds!;
    }
    _feedsAt = DateTime.now();
    final future = _fetchAll();
    _feeds = future;
    // A failed round must not be served from the cache.
    future.then((r) {
      if (r.every((x) => x == null)) _feeds = null;
    }, onError: (_) => _feeds = null);
    return future;
  }

  Future<NewsResult> load(NewsTopic topic, {int limit = 30, bool force = false}) async {
    final results = await _readFeeds(force: force);
    return _select(topic, results, limit);
  }

  Future<List<List<NewsItem>?>> _fetchAll() {
    return Future.wait(_sources.map((source) async {
      try {
        final body = await _fetch(Uri.parse(source.url));
        // Some feeds are over 1 MB: parse those off the UI thread.
        if (body.length > 200000) return await compute(_parseJob, (body, source.name));
        return parseRss(body, source.name);
      } catch (_) {
        return null;
      }
    }));
  }

  NewsResult _select(NewsTopic topic, List<List<NewsItem>?> results, int limit) {
    final reached = results.whereType<List<NewsItem>>().toList();
    if (reached.isEmpty) throw const NewsUnavailable();

    final seen = <String>{};
    final items = <NewsItem>[];
    for (final list in reached) {
      for (final item in list) {
        if (!matchesTopic(topic, '${item.title} ${item.summary}')) continue;
        if (seen.add(item.link)) items.add(item);
      }
    }
    items.sort((a, b) {
      final x = a.published, y = b.published;
      if (x == null && y == null) return 0;
      if (x == null) return 1;
      if (y == null) return -1;
      return y.compareTo(x);
    });
    return NewsResult(
      items: items.take(limit).toList(),
      reachedSources: reached.length,
      totalSources: _sources.length,
      fetchedAt: _feedsAt ?? DateTime.now(),
    );
  }
}
