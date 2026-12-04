import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/auth/data/auth_messages.dart';

void main() {
  group('authErrorMessage', () {
    test('wrong password, unknown user and bad credentials share one message', () {
      final a = authErrorMessage('wrong-password');
      expect(authErrorMessage('user-not-found'), a);
      expect(authErrorMessage('invalid-credential'), a);
    });

    test('known codes have their own Vietnamese message', () {
      for (final code in [
        'invalid-email',
        'user-disabled',
        'email-already-in-use',
        'weak-password',
        'too-many-requests',
        'network-request-failed',
        'operation-not-allowed',
        'account-exists-with-different-credential',
        'invalid-cert-hash',
      ]) {
        expect(authErrorMessage(code), isNot(authErrorMessage('unknown-code')), reason: code);
      }
    });

    test('an unknown code gets a generic message and never the raw code', () {
      final message = authErrorMessage('some-new-firebase-code');
      expect(message.contains('some-new-firebase-code'), isFalse);
      expect(message.isNotEmpty, isTrue);
    });

    test('the generic message is the one unknown codes return, so callers can tell them apart', () {
      expect(authErrorMessage('some-new-firebase-code'), genericAuthErrorMessage);
      expect(authErrorMessage('wrong-password'), isNot(genericAuthErrorMessage));
    });
  });

  test('closing the sign-in window counts as cancelled, not as an error', () {
    expect(isAuthCancelled('web-context-canceled'), isTrue);
    expect(isAuthCancelled('popup-closed-by-user'), isTrue);
    expect(isAuthCancelled('wrong-password'), isFalse);
  });
}
