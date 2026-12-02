import 'package:flutter/material.dart';

/// Widest the app content grows. On tablets and in landscape the content is
/// centred in a column this wide instead of stretching edge to edge.
const double kMaxContentWidth = 720;

/// Limits for the system font scale, so very large fonts do not break layouts
/// and very small ones stay readable.
const double kMinTextScale = 0.9;
const double kMaxTextScale = 1.3;

const Color _gutterColor = Color(0xFF0B1220);

/// `MaterialApp.builder` for every screen: clamps the system text scale and
/// centres the app in a column at most [kMaxContentWidth] wide. Phones are
/// narrower than that, so they are not affected.
Widget appShellBuilder(BuildContext context, Widget? child) {
  final media = MediaQuery.of(context);
  return MediaQuery(
    data: media.copyWith(
      textScaler: media.textScaler.clamp(
        minScaleFactor: kMinTextScale,
        maxScaleFactor: kMaxTextScale,
      ),
    ),
    child: ColoredBox(
      color: _gutterColor,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    ),
  );
}

/// [base] with the system bottom inset (gesture bar or 3-button bar) added, so
/// the last item of a scrolling list is not hidden under the bars when the app
/// draws edge to edge.
EdgeInsets withBottomInset(BuildContext context, EdgeInsets base) =>
    base.copyWith(bottom: base.bottom + MediaQuery.paddingOf(context).bottom);
