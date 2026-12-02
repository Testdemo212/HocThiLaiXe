import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/main.dart';

void main() {
  testWidgets('tabs: home first, rooms and saved lessons share Cá nhân, no login wall',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Tab 1 is the home page (its content is covered by home_screen_test.dart,
    // which injects the question bank; the bundled one loads asynchronously).
    expect(find.text('Trang chủ'), findsOneWidget);
    // No Supabase "cloud" status is advertised anywhere.
    expect(find.textContaining('Supabase'), findsNothing);

    // Three tabs: the old "Thi đua" tab now lives inside "Cá nhân".
    expect(find.text('Thi đua'), findsNothing);

    await tester.tap(find.text('Cá nhân'));
    await tester.pumpAndSettle();

    expect(find.text('Cá nhân'), findsWidgets);
    expect(find.text('Khách · dữ liệu lưu ngay trên máy'), findsOneWidget);
    // Login is never a wall: no sign-in button above the fold.
    expect(find.text('ĐĂNG NHẬP'), findsNothing);
  });
}
