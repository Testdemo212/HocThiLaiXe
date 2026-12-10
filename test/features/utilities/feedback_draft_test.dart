import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/core/brand.dart';
import 'package:hocthilaixe_app/features/utilities/logic/feedback_draft.dart';

void main() {
  const draft = FeedbackDraft(kind: FeedbackKind.wrongQuestion, message: '  Câu 12 sai đáp án & thiếu ảnh  ');

  test('subject and body carry the brand and the trimmed message', () {
    expect(draft.subject, '[Học Thi GPLX] Báo lỗi câu hỏi');
    expect(draft.body, startsWith('Câu 12 sai đáp án & thiếu ảnh\n'));
    expect(draft.body, endsWith('Ứng dụng: Học Thi GPLX (Phiên bản 1.0.0) · Phát triển bởi PYINCC'));
    expect(draft.isEmpty, isFalse);
    expect(const FeedbackDraft(kind: FeedbackKind.idea, message: '   ').isEmpty, isTrue);
  });

  test('mailto percent-encodes and round-trips', () {
    final uri = draft.mailto('hotro@example.com')!;
    expect(uri.scheme, 'mailto');
    expect(uri.path, 'hotro@example.com');
    expect(uri.queryParameters['subject'], draft.subject);
    expect(uri.queryParameters['body'], draft.body);
    expect(uri.toString().contains('+'), isFalse, reason: 'spaces must be %20, not +');
  });

  test('no mailbox means no mailto, and the issue page is used instead', () {
    expect(draft.mailto('  '), isNull);
    final issue = draft.issueUri();
    expect(issue.toString(), startsWith('${Brand.issuesUrl}/new?title='));
    expect(issue.queryParameters['body'], draft.body);
  });
}
