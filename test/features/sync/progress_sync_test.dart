import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hocthilaixe_app/features/practice/data/study_store.dart';
import 'package:hocthilaixe_app/features/sync/progress_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeRemote implements RemoteProgress {
  final Map<String, Map<String, dynamic>> docs = {};
  int writes = 0;
  bool offline = false;
  Completer<void>? slowRead;

  @override
  Future<Map<String, dynamic>?> read(String uid) async {
    if (offline) throw StateError('offline');
    await slowRead?.future;
    return docs[uid];
  }

  @override
  Future<void> write(String uid, Map<String, dynamic> snapshot) async {
    if (offline) throw StateError('offline');
    writes++;
    docs[uid] = snapshot;
  }
}

Future<StudyStore> freshStore() async {
  SharedPreferences.setMockInitialValues({});
  return StudyStore.forTest(await SharedPreferences.getInstance());
}

ExamRecord exam() => ExamRecord(
      at: DateTime(2026, 12, 5),
      license: 'C1',
      label: 'Đề ngẫu nhiên',
      total: 35,
      correct: 33,
      passScore: 32,
      failedCritical: false,
      timedOut: false,
      seconds: 600,
      wrongNumbers: const [],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StudyStore.mergeCloud', () {
    test('keeps the larger counts and the later answer, never double counts', () async {
      final store = await freshStore();
      store.recordAll({1: true}); // right 1, taken 1
      store.mergeCloud({
        'license': 'D',
        'stats': {
          '1': {'r': 1, 'w': 2, 'l': false, 'ls': 9999999999999, 'n': 3},
          '2': {'r': 0, 'w': 1, 'l': false, 'ls': 1, 'b': true, 'n': 1},
        },
      });
      expect(store.statOf(1).right, 1);
      expect(store.statOf(1).wrong, 2);
      expect(store.timesTakenOf(1), 3);
      expect(store.statOf(1).lastCorrect, isFalse); // the backup was seen later
      expect(store.isBookmarked(2), isTrue);
      expect(store.license, 'C1'); // this phone already had data
    });

    test('a new phone takes the licence of the backup', () async {
      final store = await freshStore();
      store.mergeCloud({'license': 'D2', 'stats': {}});
      expect(store.license, 'D2');
    });

    test('a broken backup does not touch local data', () async {
      final store = await freshStore();
      store.toggleBookmark(5);
      store.mergeCloud({'license': 'C', 'stats': 'oops'});
      expect(store.isBookmarked(5), isTrue);
    });
  });

  group('ProgressSync', () {
    late StudyStore store;
    late FakeRemote remote;
    late StreamController<String?> uid;
    late DateTime now;
    late ProgressSync sync;

    setUp(() async {
      store = await freshStore();
      remote = FakeRemote();
      uid = StreamController<String?>();
      now = DateTime(2026, 12, 5, 9);
      sync = ProgressSync(store: store, remote: remote, uidChanges: uid.stream, clock: () => now);
    });
    tearDown(() async {
      await sync.dispose();
      await uid.close();
    });

    test('writes nothing while signed out', () async {
      store.addExam(exam());
      sync.didChangeAppLifecycleState(AppLifecycleState.paused);
      await pumpEventQueue();
      expect(remote.writes, 0);
    });

    test('on sign-in restores the backup, then backs up the merged data', () async {
      remote.docs['u1'] = {
        'license': 'C',
        'stats': {
          '7': {'r': 2, 'w': 0, 'l': true, 'ls': 1, 'n': 2},
        },
      };
      uid.add('u1');
      await pumpEventQueue();
      expect(store.timesTakenOf(7), 2);
      expect(store.license, 'C');
      expect(remote.writes, 1);
    });

    test('never overwrites the backup while it is still being read after sign-in', () async {
      remote.docs['u1'] = {
        'license': 'D2',
        'stats': {
          '7': {'r': 2, 'w': 0, 'l': true, 'ls': 1, 'n': 2},
        },
      };
      remote.slowRead = Completer<void>();
      uid.add('u1');
      await pumpEventQueue();
      var restored = false;
      unawaited(sync.restoredFor('u1').then((v) => restored = v));
      // The phone is empty (default licence) while the backup is on its way.
      sync.didChangeAppLifecycleState(AppLifecycleState.paused);
      await pumpEventQueue();
      expect(remote.writes, 0);
      expect(restored, isFalse);
      expect(store.license, isNot('D2'));

      remote.slowRead!.complete();
      await pumpEventQueue();
      expect(restored, isTrue);
      expect(store.license, 'D2');
      expect(remote.docs['u1']!['license'], 'D2');
      expect((remote.docs['u1']!['stats'] as Map).containsKey('7'), isTrue);
    });

    test('restore is reported as failed when the backup cannot be read', () async {
      remote.offline = true;
      uid.add('u1');
      await pumpEventQueue();
      expect(await sync.restoredFor('u1'), isFalse);
      expect(await sync.restoredFor('someone-else'), isFalse);
    });

    test('backs up after an exam, at most once per interval, only when changed', () async {
      uid.add('u1');
      await pumpEventQueue();
      final afterSignIn = remote.writes;

      store.recordAll({3: true});
      store.addExam(exam());
      await pumpEventQueue();
      // Within 2 minutes of the sign-in write: skipped.
      expect(remote.writes, afterSignIn);

      now = now.add(const Duration(minutes: 3));
      store.addExam(exam());
      await pumpEventQueue();
      expect(remote.writes, afterSignIn + 1);
      expect(remote.docs['u1']!['stats'], contains('3'));

      // Going to the background with nothing new: no write.
      sync.didChangeAppLifecycleState(AppLifecycleState.paused);
      await pumpEventQueue();
      expect(remote.writes, afterSignIn + 1);

      // Something new, then background: written at once.
      store.toggleBookmark(9);
      sync.didChangeAppLifecycleState(AppLifecycleState.paused);
      await pumpEventQueue();
      expect(remote.writes, afterSignIn + 2);
    });

    test('signing out stops the backup', () async {
      uid.add('u1');
      await pumpEventQueue();
      final writes = remote.writes;
      uid.add(null);
      await pumpEventQueue();
      store.toggleBookmark(4);
      sync.didChangeAppLifecycleState(AppLifecycleState.paused);
      await pumpEventQueue();
      expect(remote.writes, writes);
    });

    Map<String, dynamic> oldBackup() => {
          'license': 'C',
          'stats': {
            '7': {'r': 2, 'w': 0, 'l': true, 'ls': 1, 'n': 2},
          },
        };

    test('a wipe while signed in empties the backup at once', () async {
      remote.docs['u1'] = oldBackup();
      uid.add('u1');
      await pumpEventQueue();
      expect(store.timesTakenOf(7), 2);

      store.resetAll(wipeCloudOf: 'u1');
      await pumpEventQueue();
      expect(remote.docs['u1']!['stats'], isEmpty);
      expect(store.cloudWipePendingFor('u1'), isFalse);
    });

    test('an offline wipe is not undone by the next sign-in', () async {
      remote.docs['u1'] = oldBackup();
      uid.add('u1');
      await pumpEventQueue();

      remote.offline = true;
      store.resetAll(wipeCloudOf: 'u1');
      await pumpEventQueue();
      expect(store.cloudWipePendingFor('u1'), isTrue);
      expect(remote.docs['u1']!['stats'], isNotEmpty); // not reached yet

      // Later, online again, the same account signs in: no merge back.
      remote.offline = false;
      uid.add(null);
      uid.add('u1');
      await pumpEventQueue();
      expect(store.timesTakenOf(7), 0);
      expect(remote.docs['u1']!['stats'], isEmpty);
      expect(store.cloudWipePendingFor('u1'), isFalse);
    });

    test('the pending wipe survives an app restart', () async {
      final prefs = await SharedPreferences.getInstance();
      store.resetAll(wipeCloudOf: 'u1');
      await pumpEventQueue();
      final reopened = StudyStore.forTest(prefs);
      expect(reopened.cloudWipePendingFor('u1'), isTrue);
    });

    test('a pending wipe never touches another account', () async {
      remote.docs['u2'] = oldBackup();
      remote.offline = true;
      uid.add('u1');
      await pumpEventQueue();
      store.resetAll(wipeCloudOf: 'u1');
      await pumpEventQueue();

      remote.offline = false;
      uid.add(null);
      uid.add('u2');
      await pumpEventQueue();
      expect(store.timesTakenOf(7), 2); // u2's progress restored
      expect(remote.docs['u2']!['stats'], contains('7'));
      expect(store.cloudWipePendingFor('u1'), isTrue); // still owed to u1
    });
  });
}
