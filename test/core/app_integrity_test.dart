import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/core/security/app_integrity.dart';

void main() {
  test('only the release key counts as the official copy', () {
    expect(
      AppIntegrity.isOfficialSet([
        'b4:0b:64:2a:51:88:16:f9:7a:05:2c:89:f2:af:cf:29:4e:18:98:0d:92:eb:fd:8b:b8:7e:33:7e:f9:14:6c:e6',
      ]),
      isTrue,
    );
    expect(AppIntegrity.isOfficialSet(['AA:BB:CC']), isFalse, reason: 're-signed by someone else');
    expect(AppIntegrity.isOfficialSet(const []), isFalse);
  });

  test('outside release Android builds the check never locks anyone out', () async {
    await AppIntegrity.check();
    expect(AppIntegrity.isOfficial, isTrue);
  });
}
