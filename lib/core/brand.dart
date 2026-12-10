/// Single source of truth for the product name and contact points shown in the UI.
///
/// Every screen that prints the app name must use [Brand] so the name cannot
/// drift between tabs, dialogs and the Android launcher label.
abstract final class Brand {
  static const name = 'Học Thi GPLX';

  /// Keep this in sync with the `version:` line in pubspec.yaml (the part
  /// before the build number after `+`). Written in Vietnamese like the rest
  /// of the app — an English "Version" label stood out next to it.
  static const version = 'Phiên bản 1.0.0';

  /// Full brand line, e.g. in headers and the "About" card.
  static const fullName = '$name ($version)';

  static const tagline = 'Ôn thi GPLX ô tô · Bộ 600 câu 2025';

  /// Publisher shown with the logo, in "About" and in the store listing.
  static const publisher = 'PYINCC';
  static const publisherLine = 'Phát triển bởi $publisher';

  /// Copyright line of the app (code, design, name and logo; not the legal
  /// texts and the official question bank, which nobody owns).
  /// Public website (privacy, terms, account deletion), on Firebase Hosting.
  static const siteHost = 'hocthigplx.bothelper.vn';
  static const siteUrl = 'https://$siteHost';

  static const copyright = '© 2026 $publisher. Bảo lưu mọi quyền.';

  /// Logo of the publisher, also the launcher icon.
  static const logoAsset = 'assets/brand/pyincc_logo.png';

  /// Support mailbox: the project contact published in the README. Override at
  /// build time with `--dart-define=SUPPORT_EMAIL=...`; pass an empty value to
  /// fall back to the public issue tracker.
  static const supportEmail = String.fromEnvironment('SUPPORT_EMAIL', defaultValue: 'pyincc@bothelper.vn');

  static const issuesUrl = 'https://github.com/Testdemo212/HocThiLaiXe/issues';
}
