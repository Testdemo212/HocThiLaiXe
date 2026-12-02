import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/learn/widgets/question_image_view.dart';

// A valid 1x1 pixel PNG, enough to decode a real image in a test.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

void main() {
  group('fittedImageWidth', () {
    test('a sharp 2x picture fills a phone screen', () {
      // 1026 px wide on a 360 dp screen at 2.75x: 1026 / 2.75 * 1.25 = 466 dp.
      expect(
        fittedImageWidth(naturalWidthPx: 1026, availableWidth: 360, devicePixelRatio: 2.75),
        360,
      );
    });

    test('a small picture is not stretched far beyond its pixels', () {
      // 298 px at 3x is 99 dp; allowed 124 dp, but never below the minimum.
      expect(
        fittedImageWidth(naturalWidthPx: 298, availableWidth: 360, devicePixelRatio: 3),
        kMinImageWidth,
      );
      // 480 px at 3x: 160 dp * 1.25 = 200 dp.
      expect(
        fittedImageWidth(naturalWidthPx: 480, availableWidth: 360, devicePixelRatio: 3),
        closeTo(200, 0.001),
      );
    });

    test('never wider than the cap, even on a tablet', () {
      expect(
        fittedImageWidth(naturalWidthPx: 1374, availableWidth: 800, devicePixelRatio: 2),
        kMaxImageWidth,
      );
    });

    test('never wider than the space available', () {
      expect(
        fittedImageWidth(naturalWidthPx: 1374, availableWidth: 120, devicePixelRatio: 2),
        120,
      );
    });
  });

  testWidgets('SharpImage draws a decoded picture at the fitted width', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(800, 600);
    addTearDown(tester.view.reset);

    final provider = MemoryImage(_png);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox.expand())));
    await tester.runAsync(
      () => precacheImage(provider, tester.element(find.byType(Scaffold))),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: SizedBox(width: 400, child: SharpImage(provider: provider))),
        ),
      ),
    );
    await tester.pump();

    final image = tester.widget<Image>(find.byType(Image));
    // 1 px at 1x: 1.25 dp, raised to the minimum width.
    expect(image.width, kMinImageWidth);
    expect(image.filterQuality, FilterQuality.high);
  });

  testWidgets('tapping a picture opens the full-screen viewer, close returns', (tester) async {
    final provider = MemoryImage(_png);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox.expand())));
    await tester.runAsync(
      () => precacheImage(provider, tester.element(find.byType(Scaffold))),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: SizedBox(width: 400, child: SharpImage(provider: provider))),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(Image));
    await tester.pumpAndSettle();
    expect(find.byType(ImageZoomPage), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    expect(find.byType(ImageZoomPage), findsNothing);
  });
}
