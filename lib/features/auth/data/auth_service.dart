import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'auth_messages.dart';

/// Result of an email sign-in, sign-up or Google sign-in.
class AuthOutcome {
  const AuthOutcome.success({this.note})
      : message = null,
        cancelled = false,
        debugDetail = null;
  const AuthOutcome.failure(this.message, {this.debugDetail})
      : note = null,
        cancelled = false;
  const AuthOutcome.cancelled() : note = null, message = null, cancelled = true, debugDetail = null;

  /// Extra information to show after a success (for example "check your email").
  final String? note;

  /// Vietnamese error text when the attempt failed.
  final String? message;
  final bool cancelled;

  /// Raw exception code/text for an unmapped failure. Shown in small text next
  /// to [message] so a report of a generic error still says what actually
  /// happened, instead of only a vague "try again".
  final String? debugDetail;

  bool get ok => message == null && !cancelled;
}

/// Thin wrapper over Firebase Authentication, so screens never touch the
/// plugin directly and still work (as signed out) when Firebase did not start,
/// for example in widget tests.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  FirebaseAuth? get _auth {
    try {
      return FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  bool get isAvailable => _auth != null;

  User? get currentUser => _auth?.currentUser;

  /// Signed-in account changes (sign-in, sign-out, profile updates); empty
  /// when Firebase did not start.
  Stream<User?> get userChanges => _auth?.userChanges() ?? const Stream<User?>.empty();

  Future<AuthOutcome> signInWithEmail(String email, String password) async {
    final auth = _auth;
    if (auth == null) return const AuthOutcome.failure(_notConfigured);
    try {
      await auth.signInWithEmailAndPassword(email: email, password: password);
      return const AuthOutcome.success();
    } on FirebaseAuthException catch (error) {
      return AuthOutcome.failure(authErrorMessage(error.code), debugDetail: error.code);
    } catch (error) {
      return AuthOutcome.failure(authErrorMessage(''), debugDetail: '$error');
    }
  }

  /// Creates the account and sends a verification email. The person stays
  /// signed in; features that need a verified address check [User.emailVerified].
  Future<AuthOutcome> signUpWithEmail(String email, String password) async {
    final auth = _auth;
    if (auth == null) return const AuthOutcome.failure(_notConfigured);
    try {
      final credential = await auth.createUserWithEmailAndPassword(email: email, password: password);
      var note = 'Đã tạo tài khoản.';
      try {
        await credential.user?.sendEmailVerification();
        note = 'Đã tạo tài khoản. Hãy mở email để xác minh địa chỉ.';
      } catch (_) {
        // The account exists; verification can be requested again later.
      }
      return AuthOutcome.success(note: note);
    } on FirebaseAuthException catch (error) {
      return AuthOutcome.failure(authErrorMessage(error.code), debugDetail: error.code);
    } catch (error) {
      return AuthOutcome.failure(authErrorMessage(''), debugDetail: '$error');
    }
  }

  /// Google sign-in through Firebase's own browser flow. It needs no signing
  /// fingerprint on the device, so it also works for CI-built test APKs.
  Future<AuthOutcome> signInWithGoogle() async {
    final auth = _auth;
    if (auth == null) return const AuthOutcome.failure(_notConfigured);
    try {
      await auth.signInWithProvider(GoogleAuthProvider());
      return const AuthOutcome.success();
    } on FirebaseAuthException catch (error) {
      if (isAuthCancelled(error.code)) return const AuthOutcome.cancelled();
      return AuthOutcome.failure(authErrorMessage(error.code), debugDetail: error.code);
    } catch (error) {
      return AuthOutcome.failure(authErrorMessage(''), debugDetail: '$error');
    }
  }

  Future<AuthOutcome> signOut() async {
    final auth = _auth;
    if (auth == null) return const AuthOutcome.success();
    try {
      await auth.signOut();
      return const AuthOutcome.success();
    } catch (_) {
      return const AuthOutcome.failure('Không thể đăng xuất. Vui lòng thử lại.');
    }
  }

  /// Deletes the account and everything stored for it on the server: the
  /// study backup (`users/{uid}`), the learner's lessons (`userLessons/{uid}`), an old room quota, then the sign-in itself.
  /// Data on this phone stays (the learner keeps practising as a guest; the
  /// "Xóa dữ liệu ôn luyện trên máy" button removes it).
  ///
  /// Firebase asks for a recent sign-in before deleting an account. In that
  /// case the backup is already gone; the person is signed out (so nothing is
  /// written back) and asked to sign in again and repeat.
  Future<AuthOutcome> deleteAccount() async {
    final auth = _auth;
    final user = auth?.currentUser;
    if (auth == null || user == null) return const AuthOutcome.failure('Bạn chưa đăng nhập.');
    try {
      final db = FirebaseFirestore.instance;
      await db.collection('users').doc(user.uid).delete().timeout(const Duration(seconds: 20));
      try {
        await db.collection('userLessons').doc(user.uid).delete().timeout(const Duration(seconds: 10));
      } catch (_) {
        // No lessons saved for this account.
      }
      try {
        await db.collection('roomQuota').doc(user.uid).delete().timeout(const Duration(seconds: 10));
      } catch (_) {
        // None, or today's (kept so the daily limit cannot be reset).
      }
      await user.delete();
      return const AuthOutcome.success(note: 'Đã xóa tài khoản và bản sao lưu trên máy chủ.');
    } on FirebaseAuthException catch (error) {
      if (error.code == 'requires-recent-login') {
        try {
          await auth.signOut();
        } catch (_) {}
        return const AuthOutcome.failure(
          'Đã xóa bản sao lưu. Vì bảo mật, hãy đăng nhập lại rồi bấm "Xóa tài khoản" lần nữa để xóa hẳn tài khoản.',
        );
      }
      return AuthOutcome.failure(authErrorMessage(error.code), debugDetail: error.code);
    } on TimeoutException {
      return const AuthOutcome.failure('Cần có mạng để xóa tài khoản. Kiểm tra kết nối rồi thử lại.');
    } catch (error) {
      return AuthOutcome.failure('Chưa xóa được tài khoản. Vui lòng thử lại.', debugDetail: '$error');
    }
  }

  static const _notConfigured = 'Đăng nhập chưa sẵn sàng trên bản này. Vui lòng cài bản mới nhất.';
}
