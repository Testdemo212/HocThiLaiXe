import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/main.dart';

void main() {
  testWidgets('tabs: home first, rooms without a login wall, login lives in profile',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    // Tab 1 is the home page (its content is covered by home_screen_test.dart,
    // which injects the question bank; the bundled one loads asynchronously).
    expect(find.text('Trang chủ'), findsOneWidget);
    // No Supabase "cloud" status is advertised anywhere.
    expect(find.textContaining('Supabase'), findsNothing);

    await tester.tap(find.text('Thi đua'));
    await tester.pumpAndSettle();

    expect(find.text('Lớp Thi Đua'), findsOneWidget);
    expect(find.text('Sắp ra mắt'), findsOneWidget);
    expect(find.text('ĐĂNG NHẬP'), findsNothing);

    await tester.tap(find.text('Cá nhân'));
    await tester.pumpAndSettle();

    expect(find.text('Chưa đăng nhập'), findsOneWidget);
    expect(find.text('Khách'), findsOneWidget);
    expect(find.text('ĐĂNG NHẬP'), findsOneWidget);
  });
}
