/// Vietnamese messages for Firebase Authentication error codes.
///
/// Kept free of Firebase imports so it can be unit-tested without the plugin.
String authErrorMessage(String code) {
  switch (code) {
    case 'invalid-email':
      return 'Địa chỉ email không hợp lệ.';
    case 'user-disabled':
      return 'Tài khoản này đã bị khóa.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
    case 'invalid-login-credentials':
      return 'Email hoặc mật khẩu chưa đúng.';
    case 'email-already-in-use':
      return 'Email này đã có tài khoản. Hãy đăng nhập.';
    case 'weak-password':
      return 'Mật khẩu quá yếu. Dùng ít nhất 6 ký tự.';
    case 'too-many-requests':
      return 'Thử quá nhiều lần. Hãy đợi một lúc rồi thử lại.';
    case 'network-request-failed':
      return 'Không có kết nối mạng. Kiểm tra mạng và thử lại.';
    case 'operation-not-allowed':
      return 'Hình thức đăng nhập này chưa được bật. Liên hệ hỗ trợ.';
    case 'account-exists-with-different-credential':
      return 'Email này đã đăng ký bằng cách khác. Hãy đăng nhập bằng email và mật khẩu.';
    case 'invalid-cert-hash':
      return 'Đăng nhập Google chưa được bật cho bản cài này. Dùng email và mật khẩu, hoặc báo cho người phát triển.';
    default:
      return genericAuthErrorMessage;
  }
}

/// The fallback text for a code this app does not recognise, or for an
/// exception that was not a [FirebaseAuthException] at all. Exposed so the UI
/// can tell this case apart and show the raw code/text alongside it — a
/// generic message alone would hide what actually went wrong.
const genericAuthErrorMessage = 'Không thể xác thực lúc này. Kiểm tra mạng và thử lại.';

/// Codes that mean the person closed the sign-in window themselves.
bool isAuthCancelled(String code) =>
    code == 'web-context-canceled' ||
    code == 'popup-closed-by-user' ||
    code == 'canceled' ||
    code == 'cancelled-popup-request';
