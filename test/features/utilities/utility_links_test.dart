import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/core/legal_sources.dart';
import 'package:hocthilaixe_app/features/utilities/data/utility_links.dart';

void main() {
  final urls = <String>[
    for (final l in lookupLinks) l.url,
    for (final s in legalSources) s.url,
  ];

  test('every external link is a plain https address', () {
    for (final url in urls) {
      final uri = Uri.parse(url);
      expect(uri.scheme, 'https', reason: url);
      expect(uri.host, isNotEmpty, reason: url);
    }
  });

  test('no link points at a search page instead of the real target', () {
    for (final url in urls) {
      expect(url.contains('/search'), isFalse, reason: url);
    }
  });

  test('VNeTraffic opens the app page itself', () {
    final link = lookupLinks.firstWhere((l) => l.title.contains('VNeTraffic'));
    expect(link.url, 'https://play.google.com/store/apps/details?id=com.ots.c08.vnetraffic');
  });
}
