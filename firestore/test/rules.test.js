// Firestore Security Rules tests. Run with the emulator:
//   cd firestore && npx firebase emulators:exec --only firestore --project demo-hocthilaixe "npm test"
import { after, before, beforeEach, describe, test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  arrayRemove,
  arrayUnion,
  collection,
  deleteDoc,
  deleteField,
  doc,
  FieldPath,
  getDoc,
  getDocs,
  serverTimestamp,
  setDoc,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

const rulesPath = new URL('../../firestore.rules', import.meta.url);
const rules = readFileSync(rulesPath, 'utf8');

// Today's legal structure, the same switch the rules use (01/03/2027 VN time).
const NEW_FROM = Date.UTC(2027, 1, 28, 17, 0, 0);
const isNew = Date.now() >= NEW_FROM;
const SPEC = isNew
  ? { B: [50, 33, 45], C1: [60, 40, 54], C: [70, 47, 63], D1: [80, 53, 72], D2: [80, 53, 72], D: [80, 53, 72] }
  : { B: [30, 20, 27], C1: [35, 22, 32], C: [40, 24, 36], D1: [45, 26, 41], D2: [45, 26, 41], D: [45, 26, 41] };

let env;

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-hocthilaixe',
    firestore: { rules, host: '127.0.0.1', port: 8080 },
  });
});
after(async () => env?.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    for (const [uid, license] of [['ana', 'C1'], ['binh', 'C1'], ['chi', 'D'], ['dung', 'C1']]) {
      await setDoc(doc(db, 'users', uid), { license, stats: {}, updatedAt: new Date(), v: 1 });
    }
  });
});

const db = (uid) => env.authenticatedContext(uid).firestore();
const questions = (n) => Array.from({ length: n }, (_, i) => i + 1);

function createRoom(uid, roomId, license = 'C1', overrides = {}) {
  const d = db(uid);
  const [count, minutes, pass] = SPEC[license];
  const batch = writeBatch(d);
  batch.set(doc(d, 'rooms', roomId), {
    leader: uid,
    license,
    status: 'waiting',
    members: [uid],
    questions: questions(count),
    minutes,
    pass,
    createdAt: serverTimestamp(),
    ...overrides,
  });
  return { d, batch };
}

// Like the app: the room, the daily quota and (unless Pro) one free opening,
// in one batch. [used] = free openings used after this room (null = Pro, none).
async function createRoomWithQuota(uid, roomId, license = 'C1', overrides = {}, count = 1, used = count) {
  const { d, batch } = createRoom(uid, roomId, license, overrides);
  const day = Math.floor(Date.now() / 86400000);
  batch.set(doc(d, 'roomQuota', uid), { day, count, lastRoom: roomId });
  if (used != null) batch.set(doc(d, 'usage', uid), { used, updatedAt: serverTimestamp() });
  return batch.commit();
}

async function makePro(uid, days = 30) {
  await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'premium', uid), {
    until: new Date(Date.now() + days * 86400000), plan: 'pro', grantedBy: 'admin', grantedAt: new Date(),
  }));
}

describe('exam numbers match the app', () => {
  test('rules table equals practice_exam_config.dart', () => {
    const dart = readFileSync(
      new URL('../../lib/features/practice/models/practice_exam_config.dart', import.meta.url),
      'utf8',
    );
    const block = (name) => dart.split(`static const ${name}`)[1].split('];')[0];
    const parse = (text) => {
      const out = {};
      for (const m of text.matchAll(
        /licenseCode: '(\w+)', questionCount: (\d+), durationMinutes: (\d+), passScore: (\d+)/g,
      )) {
        out[m[1]] = [Number(m[2]), Number(m[3]), Number(m[4])];
      }
      return out;
    };
    const legacy = parse(block('legacy'));
    const supported = parse(block('supported'));
    const inRules = (which) => {
      const re = which === 'new' ? /\? (\{'B'[^}]+\})/ : /: (\{'B'[^}]+\})/;
      const obj = rules.match(re)[1].replace(/'/g, '"');
      return JSON.parse(obj);
    };
    assert.deepEqual(inRules('legacy'), legacy);
    assert.deepEqual(inRules('new'), supported);
  });
});

describe('users/{uid}', () => {
  test('owner reads and writes a valid backup', async () => {
    await assertSucceeds(
      setDoc(doc(db('ana'), 'users', 'ana'), { license: 'C', stats: { 12: [1, 0, 1] }, updatedAt: serverTimestamp(), v: 1 }),
    );
    await assertSucceeds(getDoc(doc(db('ana'), 'users', 'ana')));
  });
  test('nobody else reads it', async () => {
    await assertFails(getDoc(doc(db('binh'), 'users', 'ana')));
    await assertFails(getDoc(doc(env.unauthenticatedContext().firestore(), 'users', 'ana')));
  });
  test('licence outside B, C1, C, D1, D2, D is refused', async () => {
    await assertFails(
      setDoc(doc(db('ana'), 'users', 'ana'), { license: 'BE', stats: {}, updatedAt: serverTimestamp() }),
    );
  });
  test('client clock is refused, server time only', async () => {
    await assertFails(setDoc(doc(db('ana'), 'users', 'ana'), { license: 'C1', stats: {}, updatedAt: new Date() }));
  });
});

describe('rooms', () => {
  test('leader creates a room with the legal exam of the licence', async () => {
    await assertSucceeds(createRoomWithQuota('ana', 'r1'));
  });
  test('wrong question count, time or pass score is refused', async () => {
    const [count, minutes, pass] = SPEC.C1;
    await assertFails(createRoomWithQuota('ana', 'r1', 'C1', { questions: questions(count - 1) }));
    await assertFails(createRoomWithQuota('ana', 'r2', 'C1', { minutes: minutes + 1 }));
    await assertFails(createRoomWithQuota('ana', 'r3', 'C1', { pass: pass - 1 }));
  });
  test('the leader must study the room licence ("học C1 không thi D")', async () => {
    await assertFails(createRoomWithQuota('ana', 'r1', 'D'));
  });
  test('a room without its quota write is refused', async () => {
    const { batch } = createRoom('ana', 'r1');
    await assertFails(batch.commit());
  });
  test('at most 5 rooms a day (Pro account, no free openings used)', async () => {
    await makePro('ana');
    for (let i = 1; i <= 5; i++) {
      await assertSucceeds(createRoomWithQuota('ana', `r${i}`, 'C1', {}, i, null));
    }
    await assertFails(createRoomWithQuota('ana', 'r6', 'C1', {}, 6, null));
  });
  test('quota of today cannot be deleted to reset the limit; an old one can', async () => {
    await assertSucceeds(createRoomWithQuota('ana', 'r1', 'C1', {}, 1));
    await assertFails(deleteDoc(doc(db('ana'), 'roomQuota', 'ana')));
    await env.withSecurityRulesDisabled((ctx) =>
      setDoc(doc(ctx.firestore(), 'roomQuota', 'binh'), { day: 1, count: 3, lastRoom: 'x' }));
    await assertFails(deleteDoc(doc(db('ana'), 'roomQuota', 'binh')));
    await assertSucceeds(deleteDoc(doc(db('binh'), 'roomQuota', 'binh')));
  });

  test('same licence joins, other licence cannot', async () => {
    await createRoomWithQuota('ana', 'r1');
    await assertSucceeds(updateDoc(doc(db('binh'), 'rooms', 'r1'), { members: ['ana', 'binh'] }));
    await assertFails(updateDoc(doc(db('chi'), 'rooms', 'r1'), { members: ['ana', 'binh', 'chi'] }));
  });
  test('a member writes only their own display name', async () => {
    await createRoomWithQuota('ana', 'r1', 'C1', { names: { ana: 'Ana' } });
    await assertSucceeds(updateDoc(doc(db('binh'), 'rooms', 'r1'), {
      members: ['ana', 'binh'], names: { ana: 'Ana', binh: 'Bình' },
    }));
    await setDoc(doc(db('chi'), 'users', 'chi'), { license: 'C1', stats: {}, updatedAt: serverTimestamp() });
    await assertFails(updateDoc(doc(db('chi'), 'rooms', 'r1'), {
      members: ['ana', 'binh', 'chi'], names: { ana: 'Kẻ giả', binh: 'Bình', chi: 'Chi' },
    }));
  });
  test('a leader cannot set names of others when creating', async () => {
    await assertFails(createRoomWithQuota('ana', 'r1', 'C1', { names: { ana: 'Ana', binh: 'X' } }));
  });
  test('nobody adds someone else', async () => {
    await createRoomWithQuota('ana', 'r1');
    await assertFails(updateDoc(doc(db('ana'), 'rooms', 'r1'), { members: ['ana', 'binh'] }));
  });
  test('start needs the leader and at least 2 people', async () => {
    await createRoomWithQuota('ana', 'r1');
    const start = (uid) => updateDoc(doc(db(uid), 'rooms', 'r1'), { status: 'running', startedAt: serverTimestamp() });
    await assertFails(start('ana'));
    await updateDoc(doc(db('binh'), 'rooms', 'r1'), { members: ['ana', 'binh'] });
    await assertFails(start('binh'));
    await assertSucceeds(start('ana'));
  });

  test('each member submits once, while the exam runs', async () => {
    await createRoomWithQuota('ana', 'r1');
    await updateDoc(doc(db('binh'), 'rooms', 'r1'), { members: ['ana', 'binh'] });
    const result = (uid, correct = 30) =>
      setDoc(doc(db(uid), 'rooms', 'r1', 'results', uid), {
        correct,
        failedCritical: false,
        seconds: 600,
        submittedAt: serverTimestamp(),
      });
    await assertFails(result('binh')); // not started yet
    await updateDoc(doc(db('ana'), 'rooms', 'r1'), { status: 'running', startedAt: serverTimestamp() });
    await assertFails(result('binh', SPEC.C1[0] + 1)); // more correct than questions
    await assertSucceeds(result('binh'));
    await assertFails(result('binh')); // second write
    await assertFails(result('chi')); // not a member
    await assertSucceeds(getDoc(doc(db('ana'), 'rooms', 'r1', 'results', 'binh')));
    await assertFails(getDoc(doc(db('chi'), 'rooms', 'r1', 'results', 'binh')));
  });
});

describe('everything else', () => {
  test('lessons: owner only, at most 50, server time', async () => {
    const ok = { lessons: [{ id: 'l1', t: 'Biển cấm', q: [1, 2] }], updatedAt: serverTimestamp() };
    await assertSucceeds(setDoc(doc(db('ana'), 'userLessons', 'ana'), ok));
    await assertFails(getDoc(doc(db('binh'), 'userLessons', 'ana')));
    await assertFails(setDoc(doc(db('ana'), 'userLessons', 'ana'), {
      lessons: Array.from({ length: 51 }, (_, i) => ({ id: `l${i}` })), updatedAt: serverTimestamp(),
    }));
    await assertFails(setDoc(doc(db('ana'), 'userLessons', 'ana'), { lessons: [], updatedAt: new Date() }));
  });
  test('is closed', async () => {
    await assertFails(setDoc(doc(db('ana'), 'questions', '1'), { p: 'x' }));
    await assertFails(getDoc(doc(db('ana'), 'app_configs', 'x')));
  });
});

// The exact writes RoomService (lib/features/study_rooms/data/room_service.dart)
// sends, in order, with the cheating attempts a modified app could try.
describe('online room, end to end as the app sends it', () => {
  test('create → join → leave/join → start → submit → rank → finish → delete', async () => {
    const [count, minutes] = SPEC.C1;
    await assertSucceeds(createRoomWithQuota('ana', 'ROOM01', 'C1', { names: { ana: 'Ana' } }));

    // Join: arrayUnion + names.<uid> field path, like the app.
    const join = (uid, name) => updateDoc(doc(db(uid), 'rooms', 'ROOM01'),
      'members', arrayUnion(uid), new FieldPath('names', uid), name);
    await assertSucceeds(join('binh', 'Bình'));
    // Leave and come back.
    await assertSucceeds(updateDoc(doc(db('binh'), 'rooms', 'ROOM01'),
      'members', arrayRemove('binh'), new FieldPath('names', 'binh'), deleteField()));
    await assertSucceeds(join('binh', 'Bình'));
    // Another licence cannot join; the leader cannot leave (only delete).
    await assertFails(join('chi', 'Chi'));
    await assertFails(updateDoc(doc(db('ana'), 'rooms', 'ROOM01'),
      'members', arrayRemove('ana'), new FieldPath('names', 'ana'), deleteField()));

    // Only the leader starts; nobody can swap the exam afterwards.
    await assertFails(updateDoc(doc(db('binh'), 'rooms', 'ROOM01'), { status: 'running', startedAt: serverTimestamp() }));
    await assertSucceeds(updateDoc(doc(db('ana'), 'rooms', 'ROOM01'), { status: 'running', startedAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(db('ana'), 'rooms', 'ROOM01'), { questions: questions(count).reverse() }));
    await assertFails(join('dung', 'Dũng'));

    // Results: in range, once each, never for someone else.
    const result = (uid, data) => setDoc(doc(db(uid), 'rooms', 'ROOM01', 'results', uid),
      { correct: 30, failedCritical: false, seconds: 600, submittedAt: serverTimestamp(), ...data });
    await assertFails(result('binh', { correct: count + 1 }));
    await assertFails(result('binh', { seconds: minutes * 60 + 1 }));
    await assertFails(setDoc(doc(db('binh'), 'rooms', 'ROOM01', 'results', 'ana'),
      { correct: 0, failedCritical: true, seconds: 1, submittedAt: serverTimestamp() }));
    await assertSucceeds(result('binh', {}));
    await assertFails(result('binh', { correct: count })); // second try = update, refused
    await assertSucceeds(result('ana', { correct: 31, seconds: 700 }));

    // Members read the ranking; outsiders cannot.
    const ranking = await assertSucceeds(getDocs(collection(db('binh'), 'rooms', 'ROOM01', 'results')));
    assert.equal(ranking.size, 2);
    await assertFails(getDocs(collection(db('chi'), 'rooms', 'ROOM01', 'results')));

    // Finish and delete: leader only.
    await assertFails(updateDoc(doc(db('binh'), 'rooms', 'ROOM01'), { status: 'finished' }));
    await assertSucceeds(updateDoc(doc(db('ana'), 'rooms', 'ROOM01'), { status: 'finished' }));
    await assertFails(result('binh', {}));
    await assertFails(deleteDoc(doc(db('binh'), 'rooms', 'ROOM01')));
    await assertSucceeds(deleteDoc(doc(db('ana'), 'rooms', 'ROOM01')));
  });
});

describe('admin content', () => {
  const content = (uid, version, extra = {}) => setDoc(doc(db(uid), 'content', 'current'), {
    version,
    notices: [{ id: 'n1', t: 'Quy định mới', b: '', s: 'Thông tư 108/2026/TT-BCA' }],
    questions: [],
    updatedAt: serverTimestamp(),
    updatedBy: uid,
    ...extra,
  });
  test('only admins publish, version by version; everyone reads; nobody deletes', async () => {
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'admins', 'ana'), { role: 'admin' }));
    await assertFails(content('binh', 1));
    await assertFails(setDoc(doc(db('binh'), 'admins', 'binh'), { role: 'admin' }));
    await assertSucceeds(getDoc(doc(db('ana'), 'admins', 'ana')));
    await assertFails(getDoc(doc(db('binh'), 'admins', 'ana')));
    await assertFails(content('ana', 2));
    await assertSucceeds(content('ana', 1));
    await assertFails(content('ana', 1));
    await assertFails(content('ana', 2, { updatedBy: 'binh' }));
    await assertFails(content('ana', 2, { extra: true }));
    await assertFails(content('ana', 2, { questions: [{ n: 1 }] }), 'questions are locked');
    await assertSucceeds(content('ana', 2));
    await assertSucceeds(getDoc(doc(env.unauthenticatedContext().firestore(), 'content', 'current')));
    await assertFails(deleteDoc(doc(db('ana'), 'content', 'current')));
    await assertFails(setDoc(doc(db('ana'), 'content', 'other'), { version: 1 }));
  });
});

describe('commercial rules: 2 free openings, Pro, admin grants', () => {
  test('a free account opens 2 rooms, then needs Pro; it cannot skip or reset the count', async () => {
    await assertFails(createRoomWithQuota('ana', 'r1', 'C1', {}, 1, null)); // no free opening used
    await assertFails(createRoomWithQuota('ana', 'r1', 'C1', {}, 1, 2)); // jumps by 2
    for (let i = 1; i <= 2; i++) {
      await assertSucceeds(createRoomWithQuota('ana', `r${i}`, 'C1', {}, i, i));
    }
    await assertFails(createRoomWithQuota('ana', 'r3', 'C1', {}, 3, 3));
    await assertFails(deleteDoc(doc(db('ana'), 'usage', 'ana')));
    await assertFails(setDoc(doc(db('ana'), 'usage', 'ana'), { used: 0, updatedAt: serverTimestamp() }));
    await makePro('ana');
    await assertSucceeds(createRoomWithQuota('ana', 'r3', 'C1', {}, 3, null));
  });
  test('solo openings: one at a time, at most 2, only your own counter', async () => {
    const use = (uid, used, target = uid) =>
      setDoc(doc(db(uid), 'usage', target), { used, updatedAt: serverTimestamp() });
    await assertSucceeds(use('binh', 1));
    await assertFails(use('binh', 3));
    await assertSucceeds(use('binh', 2));
    await assertFails(use('binh', 3));
    await assertFails(use('ana', 1, 'binh'));
    await assertFails(getDoc(doc(db('ana'), 'usage', 'binh')));
  });
  test('only admins grant Pro; users read only their own plan', async () => {
    const grant = (by, uid) => setDoc(doc(db(by), 'premium', uid), {
      until: new Date(Date.now() + 86400000), plan: 'pro', grantedBy: by, grantedAt: serverTimestamp(),
    });
    await assertFails(grant('binh', 'binh'));
    await env.withSecurityRulesDisabled((ctx) => setDoc(doc(ctx.firestore(), 'admins', 'ana'), { role: 'admin' }));
    await assertSucceeds(grant('ana', 'binh'));
    await assertSucceeds(getDoc(doc(db('binh'), 'premium', 'binh')));
    await assertFails(getDoc(doc(db('chi'), 'premium', 'binh')));
    await assertFails(updateDoc(doc(db('binh'), 'premium', 'binh'), { until: new Date(Date.now() + 9e11) }));
  });
});
