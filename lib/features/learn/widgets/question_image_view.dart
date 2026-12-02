import 'package:flutter/material.dart';

import '../../../data/question_images.dart';

/// Widest an illustration is drawn, in logical pixels.
const double kMaxImageWidth = 560;

/// Narrowest an illustration is drawn (unless the screen itself is narrower).
const double kMinImageWidth = 160;

/// How far an image may be enlarged beyond its own pixels before it turns
/// soft. The bundled pictures are already enlarged 2x, so this stays small.
const double kMaxUpscale = 1.25;

/// Width in logical pixels at which an image of [naturalWidthPx] is drawn on a
/// screen with [availableWidth] free and the given [devicePixelRatio]: as large
/// as it can be while still sharp, but never wider than the screen or
/// [kMaxImageWidth], and never tiny.
double fittedImageWidth({
  required double naturalWidthPx,
  required double availableWidth,
  required double devicePixelRatio,
}) {
  final ceiling = availableWidth < kMaxImageWidth ? availableWidth : kMaxImageWidth;
  final floor = availableWidth < kMinImageWidth ? availableWidth : kMinImageWidth;
  final sharp = naturalWidthPx / devicePixelRatio * kMaxUpscale;
  return sharp.clamp(floor, ceiling).toDouble();
}

/// Shows the illustration(s) of a question: bundled assets first, then an
/// optional https image_url from the database. Tap to open full screen and
/// pinch or double-tap to zoom.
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
        final providers = <ImageProvider>[
          for (final path in assets) AssetImage(path),
          if (assets.isEmpty && hasUrl) NetworkImage(url),
        ];
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            children: [
              for (final provider in providers)
                SharpImage(
                  provider: provider,
                  semanticLabel: 'Hình minh họa câu $questionNumber',
                ),
            ],
          ),
        );
      },
    );
  }
}

/// One illustration, drawn as large as stays sharp and centred in the card.
/// Its natural size is read once the picture is decoded; until then a small
/// placeholder keeps the space so the text below does not jump much.
class SharpImage extends StatefulWidget {
  const SharpImage({super.key, required this.provider, this.semanticLabel});

  final ImageProvider provider;
  final String? semanticLabel;

  @override
  State<SharpImage> createState() => _SharpImageState();
}

class _SharpImageState extends State<SharpImage> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  Size? _natural;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(SharpImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.provider != widget.provider) {
      _natural = null;
      _failed = false;
      _resolve();
    }
  }

  void _resolve() {
    final stream = widget.provider.resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stop();
    final listener = ImageStreamListener(
      (info, _) {
        if (!mounted) return;
        setState(() {
          _natural = Size(info.image.width.toDouble(), info.image.height.toDouble());
        });
      },
      onError: (_, __) {
        if (mounted) setState(() => _failed = true);
      },
    );
    _stream = stream;
    _listener = listener;
    stream.addListener(listener);
  }

  void _stop() {
    final listener = _listener;
    if (listener != null) _stream?.removeListener(listener);
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  void _openFullScreen() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: true,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 160),
        reverseTransitionDuration: const Duration(milliseconds: 120),
        pageBuilder: (_, __, ___) => ImageZoomPage(
          provider: widget.provider,
          semanticLabel: widget.semanticLabel,
        ),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) return const SizedBox.shrink();
    final natural = _natural;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (natural == null) {
            return const SizedBox(height: 120);
          }
          final width = fittedImageWidth(
            naturalWidthPx: natural.width,
            availableWidth: constraints.maxWidth,
            devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
          );
          return Center(
            child: Semantics(
              button: true,
              label: widget.semanticLabel,
              hint: 'Chạm để phóng to',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _openFullScreen,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: ColoredBox(
                    color: Colors.white,
                    child: Image(
                      image: widget.provider,
                      width: width,
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      isAntiAlias: true,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Full-screen viewer: pinch to zoom up to 6x, double-tap to zoom in and out,
/// tap the close button (or the system back button) to return.
class ImageZoomPage extends StatefulWidget {
  const ImageZoomPage({super.key, required this.provider, this.semanticLabel});

  final ImageProvider provider;
  final String? semanticLabel;

  @override
  State<ImageZoomPage> createState() => _ImageZoomPageState();
}

class _ImageZoomPageState extends State<ImageZoomPage> {
  static const double _doubleTapScale = 3;

  final _controller = TransformationController();
  Offset _lastTap = Offset.zero;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    final zoomed = _controller.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed) {
      _controller.value = Matrix4.identity();
      return;
    }
    // Zoom around the tapped point: translate so that point stays put.
    final dx = -_lastTap.dx * (_doubleTapScale - 1);
    final dy = -_lastTap.dy * (_doubleTapScale - 1);
    _controller.value = Matrix4.translationValues(dx, dy, 0) *
        Matrix4.diagonal3Values(_doubleTapScale, _doubleTapScale, 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onDoubleTapDown: (details) => _lastTap = details.localPosition,
              onDoubleTap: _toggleZoom,
              child: InteractiveViewer(
                transformationController: _controller,
                minScale: 1,
                maxScale: 6,
                child: Center(
                  child: Image(
                    image: widget.provider,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    isAntiAlias: true,
                    semanticLabel: widget.semanticLabel,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: IconButton(
                tooltip: 'Đóng',
                iconSize: 28,
                color: Colors.white,
                style: IconButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: Colors.black54,
                ),
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
