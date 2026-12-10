import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Checks that this copy of the app is the one PYINCC published: the APK must
/// be signed with the release key. A copy that was unpacked, modified ("crack")
/// and re-signed by someone else carries another certificate, so it may still
/// be used to study offline, but it gets no server features (rooms, backup,
/// Pro): those are refused before any request is sent.
///
/// Galaxy Store and sideloaded installs keep the developer's own signature
/// (Galaxy Store does not re-sign apps). If the app later goes to Google Play
/// with Play App Signing, add the "App signing key" SHA-256 from Play Console
/// to [officialCertificates].
class AppIntegrity {
  AppIntegrity._();

  /// SHA-256 of the release key (upload-keystore.jks, alias "upload").
  static const officialCertificates = <String>{
    'B4:0B:64:2A:51:88:16:F9:7A:05:2C:89:F2:AF:CF:29:4E:18:98:0D:92:EB:FD:8B:B8:7E:33:7E:F9:14:6C:E6',
  };

  static const _channel = MethodChannel('pyincc.hocthigplx/integrity');

  static bool _checked = false;
  static bool _official = true;
  static String? _installer;

  /// Debug builds, tests, iOS (Apple signs every App Store build) and
  /// non-Android platforms count as official.
  static bool get isOfficial => _official;

  /// Package that installed the app: com.sec.android.app.samsungapps (Galaxy
  /// Store), com.android.vending (Google Play), or null (file install).
  static String? get installer => _installer;

  @visibleForTesting
  static void debugSet({required bool official}) {
    _checked = true;
    _official = official;
  }

  static Future<void> check() async {
    if (_checked) return;
    _checked = true;
    if (!kReleaseMode || kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final digests = await _channel.invokeListMethod<String>('signatures') ?? const [];
      _official = isOfficialSet(digests);
      _installer = await _channel.invokeMethod<String>('installer');
    } catch (_) {
      // The check itself failed (unexpected): do not lock out real users.
      _official = true;
    }
  }

  /// True when at least one signer is the release key.
  static bool isOfficialSet(Iterable<String> digests) =>
      digests.any((d) => officialCertificates.contains(d.toUpperCase()));

  static const blockedMessage = 'Bản ứng dụng này không phải bản chính thức của PYINCC (đã bị sửa đổi). '
      'Học và thi thử vẫn dùng được; phòng thi, sao lưu và gói Pro chỉ có ở bản tải từ Galaxy Store hoặc trang chính thức.';
}
