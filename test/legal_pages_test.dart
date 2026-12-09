import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/profile/screens/legal_screen.dart';

/// The website pages must say what the app says (Google Play links to them).
void main() {
  test('site/terms.html and site/privacy.html match the in-app text', () {
    final terms = File('site/terms.html').readAsStringSync();
    final privacy = File('site/privacy.html').readAsStringSync();
    for (final (title, _) in termsSections) {
      expect(terms, contains(title));
    }
    for (final (title, _) in privacySections) {
      expect(privacy, contains(title));
    }
    expect(terms, contains('Cập nhật $legalUpdated'));
    expect(privacy, contains('Cập nhật $legalUpdated'));
  });
}
