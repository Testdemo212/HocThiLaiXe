/// Single source of truth for the product name and contact points shown in the UI.
///
/// Every screen that prints the app name must use [Brand] so the name cannot
/// drift between tabs, dialogs and the Android launcher label.
abstract final class Brand {
  static const name = 'HocThiLaiXe.app';

  /// Keep this in sync with the `version:` line in pubspec.yaml (the part
  /// before the build number after `+`). Written in Vietnamese like the rest
  /// of the app — an English "Version" label stood out next to it.
  static const version = 'Phiên bản 1.0.0';

  /// Full brand line, e.g. in headers and the "About" card.
  static const fullName = '$name ($version)';

  static const tagline = 'Ôn thi GPLX ô tô · Bộ 600 câu 2025';

  /// Support mailbox: the project contact published in the README. Override at
  /// build time with `--dart-define=SUPPORT_EMAIL=...`; pass an empty value to
  /// fall back to the public issue tracker.
  static const supportEmail =
      String.fromEnvironment('SUPPORT_EMAIL', defaultValue: 'pyincc@bothelper.vn');

  static const issuesUrl = 'https://github.com/Testdemo212/HocThiLaiXe/issues';
}
