import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/auth/data/auth_service.dart';
import 'package:hocthilaixe_app/features/commerce/pro_service.dart';
import 'package:hocthilaixe_app/features/practice/data/study_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late DateTime now;
  setUp(() {
    now = DateTime(2026, 12, 10, 9);
    StudyStore.clock = () => now;
  });
  tearDown(() => StudyStore.clock = DateTime.now);

  Future<StudyStore> fresh() async {
    SharedPreferences.setMockInitialValues({});
    return StudyStore.forTest(await SharedPreferences.getInstance());
  }

  test('free accounts: lessons and saved questions disappear after 48 hours', () async {
    final store = await fresh();
    final l = store.createLesson('Biển cấm', numbers: [1])!;
    store.toggleBookmark(7);
    expect(l.keepUntil, now.add(const Duration(hours: 48)).millisecondsSinceEpoch);
    now = now.add(const Duration(hours: 47));
    expect(store.lessons, hasLength(1));
    expect(store.isBookmarked(7), isTrue);
    now = now.add(const Duration(hours: 2));
    expect(store.lessons, isEmpty);
    expect(store.lessonById(l.id), isNull);
    expect(store.isBookmarked(7), isFalse);
  });

  test('Pro keeps everything until deleted, including what was saved before', () async {
    final store = await fresh();
    final before = store.createLesson('Trước khi lên Pro')!;
    store.toggleBookmark(3);
    store.setProUntil(now.add(const Duration(days: 180)));
    expect(store.isPro, isTrue);
    final after = store.createLesson('Sau khi lên Pro')!;
    store.toggleBookmark(4);
    now = now.add(const Duration(days: 30));
    expect(store.lessons.map((l) => l.id), containsAll([before.id, after.id]));
    expect(after.keepUntil, isNull);
    expect(store.isBookmarked(3), isTrue);
    expect(store.isBookmarked(4), isTrue);
  });

  test('lessons made before the 48-hour rule stay (no expiry in their data)', () {
    final old = Lesson.fromJson({
      'id': 'l1',
      't': 'Cũ',
      'q': [1],
      'u': 1
    });
    expect(old!.keepUntil, isNull);
    expect(old.aliveAt(DateTime(2030).millisecondsSinceEpoch), isTrue);
  });

  test('plan status: free openings and Pro', () {
    expect(const ProStatus(signedIn: true, used: 1, known: true).freeLeft, 2);
    expect(const ProStatus(signedIn: true, used: 3, known: true).canOpen, isFalse);
    expect(ProStatus(signedIn: true, used: 3, proUntil: DateTime.now().add(const Duration(days: 1))).canOpen, isTrue);
    expect(ProStatus(signedIn: true, proUntil: DateTime.now().subtract(const Duration(days: 1))).isPro, isFalse);
  });

  test('only a short error code may reach the screen, never addresses', () {
    expect(
      safeErrorCode('Exception: https://pyincc-thigplx.firebaseapp.com/__/auth/handler failed'),
      isNot(contains('.')),
    );
    expect(safeErrorCode('sign_in_failed'), 'sign_in_failed');
    expect(safeErrorCode('x' * 100).length, 40);
  });
}
