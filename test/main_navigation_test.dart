import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/main.dart';

void main() {
  testWidgets('four tabs: home, practice, personal, utilities; no login wall', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Tab 1 is the home page (its content is covered by home_screen_test.dart,
    // which injects the question bank; the bundled one loads asynchronously).
    expect(find.text('Trang chủ'), findsOneWidget);
    expect(find.text('Ôn luyện'), findsWidgets);
    expect(find.text('Tiện ích'), findsOneWidget); // only the bar label, tab not opened yet
    // No Supabase "cloud" status is advertised anywhere.
    expect(find.textContaining('Supabase'), findsNothing);

    // The old "Thi đua" tab lives inside "Cá nhân".
    expect(find.text('Thi đua'), findsNothing);

    await tester.tap(find.text('Cá nhân'));
    await tester.pumpAndSettle();

    expect(find.text('Cá nhân'), findsWidgets);
    expect(find.text('Khách · dữ liệu lưu ngay trên máy'), findsOneWidget);
    // Login is never a wall: no sign-in button above the fold.
    expect(find.text('ĐĂNG NHẬP'), findsNothing);

    await tester.tap(find.text('Tiện ích'));
    await tester.pumpAndSettle();

    // The full brand name is printed on the utilities tab.
    expect(find.text('Học Thi GPLX (Phiên bản 1.0.0) · Phát triển bởi PYINCC'), findsOneWidget);
    expect(find.text('Tin mới'), findsOneWidget);
    expect(find.text('Hỏi đáp nhanh'), findsOneWidget);
  });
}
