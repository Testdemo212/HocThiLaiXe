import 'package:flutter/material.dart';

import '../../../data/question_images.dart';

/// Shows the illustration(s) of a question: bundled assets first, then an
/// optional https image_url from the database. Tap to zoom.
class QuestionImageView extends StatelessWidget {
  const QuestionImageView({
    super.key,
    required this.questionNumber,
    this.imageUrl,
  });

  final int questionNumber;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<String>>(
      future: QuestionImages.forQuestion(questionNumber),
      builder: (context, snapshot) {
        final assets = snapshot.data ?? const <String>[];
        final url = imageUrl;
        final hasUrl = url != null && url.startsWith('https://');
        if (assets.isEmpty && !hasUrl) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            children: [
              for (final path in assets)
                _Zoomable(
                  child: Image.asset(
                    path,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              if (assets.isEmpty && hasUrl)
                _Zoomable(
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Zoomable extends StatelessWidget {
  const _Zoomable({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          builder: (dialogContext) => Dialog(
            backgroundColor: Colors.black,
            insetPadding: const EdgeInsets.all(8),
            child: GestureDetector(
              onTap: () => Navigator.of(dialogContext).pop(),
              child: InteractiveViewer(minScale: 1, maxScale: 5, child: child),
            ),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: ColoredBox(color: Colors.white, child: child),
        ),
      ),
    );
  }
}
