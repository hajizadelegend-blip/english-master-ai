const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');
const assert = require('node:assert/strict');

const {
  initializeTestEnvironment,
  assertSucceeds,
  assertFails,
} = require('@firebase/rules-unit-testing');
const {
  collection,
  doc,
  getDoc,
  getDocs,
  setDoc,
} = require('firebase/firestore');

test('Firestore rules isolate user reads and deny all client writes', async (t) => {
  const projectId = 'demo-english-master-ai';
  const rules = fs.readFileSync(
    path.join(__dirname, '..', 'firestore.rules'),
    'utf8',
  );
  const env = await initializeTestEnvironment({
    projectId,
    firestore: { rules },
  });

  try {
    await env.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await setDoc(doc(db, 'users/user-a'), { displayName: 'User A' });
      await setDoc(doc(db, 'users/user-b'), { displayName: 'User B' });
      await setDoc(doc(db, 'users/user-a/progress/day-1'), { score: 80 });
    });

    const userA = env.authenticatedContext('user-a').firestore();
    const userB = env.authenticatedContext('user-b').firestore();
    const signedOut = env.unauthenticatedContext().firestore();

    await t.test('a user can read their own profile', async () => {
      await assertSucceeds(getDoc(doc(userA, 'users/user-a')));
    });

    await t.test('a user cannot read another profile', async () => {
      await assertFails(getDoc(doc(userA, 'users/user-b')));
    });

    await t.test('a user can read their own progress', async () => {
      await assertSucceeds(
        getDoc(doc(userA, 'users/user-a/progress/day-1')),
      );
      await assertSucceeds(
        getDocs(collection(userA, 'users/user-a/progress')),
      );
    });

    await t.test('a user cannot read another user progress', async () => {
      await assertFails(
        getDoc(doc(userA, 'users/user-b/progress/day-1')),
      );
    });

    await t.test('client profile and progress writes are denied', async () => {
      await assertFails(
        setDoc(doc(userA, 'users/user-a'), { displayName: 'Changed' }),
      );
      await assertFails(
        setDoc(doc(userA, 'users/user-a/progress/day-2'), { score: 100 }),
      );
    });

    await t.test('signed-out reads are denied', async () => {
      await assertFails(getDoc(doc(signedOut, 'users/user-a')));
      await assertFails(
        getDoc(doc(signedOut, 'users/user-a/progress/day-1')),
      );
    });

    await t.test('unmatched paths are denied', async () => {
      await assertFails(getDoc(doc(userA, 'private/secrets')));
    });
  } finally {
    await env.cleanup();
  }
});
