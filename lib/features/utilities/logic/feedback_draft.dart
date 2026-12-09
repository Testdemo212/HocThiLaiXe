import '../../../core/brand.dart';

enum FeedbackKind {
  idea('Góp ý'),
  wrongQuestion('Báo lỗi câu hỏi'),
  support('Cần hỗ trợ');

  const FeedbackKind(this.label);
  final String label;
}

/// A feedback message ready to be handed to the mail app, or to the public
/// issue tracker when no support mailbox is configured. Nothing is sent by the
/// app itself, and no personal data is added.
class FeedbackDraft {
  const FeedbackDraft({required this.kind, required this.message});

  final FeedbackKind kind;
  final String message;

  bool get isEmpty => message.trim().isEmpty;

  String get subject => '[${Brand.name}] ${kind.label}';

  String get body => '${message.trim()}\n\n—\nỨng dụng: ${Brand.fullName} · ${Brand.publisherLine}';

  /// `mailto:` link; null when [email] is empty.
  Uri? mailto(String email) {
    final to = email.trim();
    if (to.isEmpty) return null;
    return Uri.parse(
      'mailto:$to?subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
    );
  }

  /// Prefilled "new issue" page of the public tracker.
  Uri issueUri() => Uri.parse(
        '${Brand.issuesUrl}/new?title=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
      );
}
