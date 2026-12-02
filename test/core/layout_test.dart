import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/core/layout.dart';
import 'package:hocthilaixe_app/core/theme/glass_theme.dart';

Future<void> _pumpShell(WidgetTester tester, {required Size logicalSize, Widget? home}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = logicalSize;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: appShellBuilder,
      home: home ?? const Scaffold(body: SizedBox.expand(key: Key('content'))),
    ),
  );
}

void main() {
  testWidgets('wide screens get a centred column of at most kMaxContentWidth', (tester) async {
    await _pumpShell(tester, logicalSize: const Size(1200, 800));
    final size = tester.getSize(find.byKey(const Key('content')));
    expect(size.width, kMaxContentWidth);
    expect(size.height, 800);
    final left = tester.getTopLeft(find.byKey(const Key('content'))).dx;
    expect(left, (1200 - kMaxContentWidth) / 2);
  });

  testWidgets('phones keep the full width', (tester) async {
    await _pumpShell(tester, logicalSize: const Size(400, 800));
    expect(tester.getSize(find.byKey(const Key('content'))).width, 400);
  });

  testWidgets('system text scale is clamped to the allowed range', (tester) async {
    double? scaled;
    Widget probe() => Builder(builder: (context) {
          scaled = MediaQuery.textScalerOf(context).scale(10);
          return const SizedBox.shrink();
        });

    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpShell(tester, logicalSize: const Size(400, 800), home: probe());
    expect(scaled, closeTo(10 * kMaxTextScale, 0.001));

    tester.platformDispatcher.textScaleFactorTestValue = 0.5;
    await tester.pumpWidget(
      MaterialApp(builder: appShellBuilder, home: probe()),
    );
    await tester.pump();
    expect(scaled, closeTo(10 * kMinTextScale, 0.001));
  });

  testWidgets('withBottomInset adds the system bottom inset', (tester) async {
    EdgeInsets? result;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(padding: EdgeInsets.only(bottom: 30)),
        child: Builder(builder: (context) {
          result = withBottomInset(context, const EdgeInsets.fromLTRB(16, 8, 16, 24));
          return const SizedBox.shrink();
        }),
      ),
    );
    expect(result, const EdgeInsets.fromLTRB(16, 8, 16, 54));
  });

  testWidgets('GlassCard skips the backdrop filter when blur is 0', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Column(children: [
          GlassCard(blur: 0, child: Text('flat')),
        ]),
      ),
    );
    expect(find.byType(BackdropFilter), findsNothing);

    await tester.pumpWidget(
      const MaterialApp(
        home: Column(children: [
          GlassCard(child: Text('glass')),
        ]),
      ),
    );
    expect(find.byType(BackdropFilter), findsOneWidget);
  });
}
