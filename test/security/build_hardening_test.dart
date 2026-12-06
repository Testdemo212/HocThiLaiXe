import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String path) => File(path).readAsStringSync();

Iterable<File> filesUnder(String dir, {Set<String> extensions = const {}}) sync* {
  final root = Directory(dir);
  if (!root.existsSync()) return;
  for (final entity in root.listSync(recursive: true, followLinks: false)) {
    if (entity is! File) continue;
    if (extensions.isNotEmpty && !extensions.any(entity.path.endsWith)) continue;
    yield entity;
  }
}

/// Guards the release hardening described in docs/SECURITY_BUILD.md, so a later
/// edit cannot silently drop it.
void main() {
  group('Android release build', () {
    test('manifest disables backup and cleartext traffic and is not debuggable', () {
      final manifest = read('android/app/src/main/AndroidManifest.xml');
      expect(manifest, contains('android:allowBackup="false"'));
      expect(manifest, contains('android:usesCleartextTraffic="false"'));
      expect(manifest, isNot(contains('android:debuggable="true"')));
    });

    test('gradle shrinks and obfuscates the release build and reads the key from key.properties', () {
      final gradle = read('android/app/build.gradle');
      expect(gradle, contains('minifyEnabled = true'));
      expect(gradle, contains('shrinkResources = true'));
      expect(gradle, contains('proguard-rules.pro'));
      expect(gradle, contains('key.properties'));
      expect(File('android/app/proguard-rules.pro').existsSync(), isTrue);
    });

    test('CI builds the APK obfuscated with debug symbols split out', () {
      for (final workflow in ['.github/workflows/build_apk.yml', '.github/workflows/android-display-uat.yml']) {
        final text = read(workflow);
        expect(text, contains('--obfuscate'), reason: workflow);
        expect(text, contains('--split-debug-info'), reason: workflow);
      }
    });

    test('signing material and secrets are git-ignored', () {
      final ignore = read('.gitignore');
      for (final entry in ['android/key.properties', '*.jks', '*.keystore', '.env', 'build/']) {
        expect(ignore, contains(entry), reason: entry);
      }
    });
  });

  group('no secrets in the source', () {
    // Firebase's google-services.json and web API key are public identifiers,
    // protected by security rules and key restrictions; a secret or
    // service-role key must never ship.
    final forbidden = [
      RegExp(r'sb_secret_[A-Za-z0-9_\-]+'),
      RegExp('service_role'),
      RegExp(r'-----BEGIN [A-Z ]*PRIVATE KEY-----'),
    ];

    test('app code, assets, Android sources and workflows contain none', () {
      final files = [
        ...filesUnder('lib'),
        ...filesUnder('android/app', extensions: {'.gradle', '.xml', '.kt', '.java', '.properties', '.pro'}),
        ...filesUnder('.github'),
        File('pubspec.yaml'),
      ];
      for (final file in files) {
        final text = file.readAsStringSync();
        for (final pattern in forbidden) {
          expect(pattern.hasMatch(text), isFalse, reason: '${file.path} chứa ${pattern.pattern}');
        }
      }
    });

    test('Dart code carries no hard-coded API keys', () {
      final text = [for (final f in filesUnder('lib', extensions: {'.dart'})) f.readAsStringSync()].join('\n');
      expect(RegExp(r'sb_publishable_[A-Za-z0-9_\-]+').hasMatch(text), isFalse);
      expect(RegExp(r'AIza[0-9A-Za-z_\-]{35}').hasMatch(text), isFalse);
    });

    test('google-services.json belongs to this app id', () {
      final gradle = read('android/app/build.gradle');
      final id = RegExp(r'applicationId = "([^"]+)"').firstMatch(gradle)!.group(1)!;
      final services = read('android/app/google-services.json');
      expect(services, contains('"package_name": "$id"'));
    });

    test('GoogleService-Info.plist belongs to the iOS bundle id', () {
      final project = read('ios/Runner.xcodeproj/project.pbxproj');
      final ids = RegExp(r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);')
          .allMatches(project)
          .map((m) => m.group(1)!)
          .where((id) => !id.endsWith('.RunnerTests'))
          .toSet();
      expect(ids, hasLength(1));
      final plist = read('ios/Runner/GoogleService-Info.plist');
      expect(plist, contains('<string>${ids.single}</string>'));
      expect(plist, contains('<string>pyincc-thigplx</string>'));
    });
  });
}
