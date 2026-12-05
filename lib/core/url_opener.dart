import 'package:url_launcher/url_launcher.dart';

/// Opens [uri] (web page, mail app, Play Store). Returns false when nothing
/// could handle it. Injectable so tests never touch the platform channel.
typedef UrlOpener = Future<bool> Function(Uri uri);

/// Web pages open inside the app (Android Custom Tab over the current screen,
/// back returns straight to the app); mail, phone and Play Store links go to
/// their own app.
Future<bool> openExternal(Uri uri) async {
  final web = (uri.scheme == 'https' || uri.scheme == 'http') && uri.host != 'play.google.com';
  try {
    if (web) {
      final ok = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      if (ok) return true;
    }
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
