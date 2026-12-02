import 'package:url_launcher/url_launcher.dart';

/// Opens [uri] outside the app (browser, mail app, Play Store).
/// Returns false when nothing could handle it. Injectable so tests never
/// touch the platform channel.
typedef UrlOpener = Future<bool> Function(Uri uri);

Future<bool> openExternal(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}
