import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/auth/data/auth_service.dart';

void main() {
  group('AuthOutcome', () {
    test('success has no message and is ok', () {
      const outcome = AuthOutcome.success();
      expect(outcome.ok, isTrue);
      expect(outcome.message, isNull);
      expect(outcome.cancelled, isFalse);
    });

    test('success can carry a note without affecting ok', () {
      const outcome = AuthOutcome.success(note: 'Đã tạo tài khoản.');
      expect(outcome.ok, isTrue);
      expect(outcome.note, 'Đã tạo tài khoản.');
    });

    test('failure is not ok and keeps the debug detail separate from the message', () {
      const outcome = AuthOutcome.failure('Không thể xác thực lúc này.', debugDetail: 'internal-error');
      expect(outcome.ok, isFalse);
      expect(outcome.message, 'Không thể xác thực lúc này.');
      expect(outcome.debugDetail, 'internal-error');
    });

    test('failure without a debug detail leaves it null', () {
      const outcome = AuthOutcome.failure('Email hoặc mật khẩu chưa đúng.');
      expect(outcome.debugDetail, isNull);
    });

    test('cancelled is not ok but carries no message or detail', () {
      const outcome = AuthOutcome.cancelled();
      expect(outcome.ok, isFalse);
      expect(outcome.cancelled, isTrue);
      expect(outcome.message, isNull);
      expect(outcome.debugDetail, isNull);
    });
  });
}
