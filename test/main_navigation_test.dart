import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/main.dart';

void main() {
  testWidgets('third and fourth tabs open their own screens without auto-login',
      (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Thi đua'));
    await tester.pumpAndSettle();

    expect(find.text('Lớp Thi Đua'), findsOneWidget);
    expect(find.text('Đăng nhập để sử dụng phòng học'), findsOneWidget);
    expect(find.text('ĐĂNG NHẬP'), findsOneWidget);

    await tester.tap(find.text('Cá nhân'));
    await tester.pumpAndSettle();

    expect(find.text('Chưa đăng nhập'), findsOneWidget);
    expect(find.text('Khách'), findsOneWidget);
  });
}
