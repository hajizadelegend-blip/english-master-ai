import { readFile } from 'node:fs/promises';
import { afterAll, beforeAll, beforeEach, describe, it } from 'vitest';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';

let testEnv;

beforeAll(async () => {
  const rules = await readFile(new URL('../firestore.rules', import.meta.url), 'utf8');
  testEnv = await initializeTestEnvironment({
    projectId: 'demo-english-master-ai',
    firestore: { rules },
  });
});

afterAll(async () => {
  await testEnv?.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await db.doc('users/alice').set({ displayName: 'Alice' });
    await db.doc('users/alice/progress/day-1').set({ score: 85 });
    await db.doc('users/bob').set({ displayName: 'Bob' });
    await db.doc('users/bob/progress/day-1').set({ score: 90 });
    await db.doc('public/notice').set({ message: 'hello' });
  });
});

describe('Firestore user isolation and deny-by-default rules', () => {
  it('denies all reads to signed-out clients', async () => {
    const db = testEnv.unauthenticatedContext().firestore();
    await assertFails(db.doc('users/alice').get());
    await assertFails(db.doc('users/alice/progress/day-1').get());
  });

  it('allows a signed-in user to read their own profile and progress', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();
    await assertSucceeds(db.doc('users/alice').get());
    await assertSucceeds(db.doc('users/alice/progress/day-1').get());
  });

  it('denies cross-user profile and progress reads', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();
    await assertFails(db.doc('users/bob').get());
    await assertFails(db.doc('users/bob/progress/day-1').get());
  });

  it('denies client writes to profiles and progress', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();
    await assertFails(db.doc('users/alice').set({ displayName: 'Changed' }));
    await assertFails(db.doc('users/alice/progress/day-2').set({ score: 100 }));
    await assertFails(db.doc('users/alice/progress/day-1').update({ score: 100 }));
    await assertFails(db.doc('users/alice/progress/day-1').delete());
  });

  it('denies access to paths not explicitly allowed', async () => {
    const db = testEnv.authenticatedContext('alice').firestore();
    await assertFails(db.doc('public/notice').get());
    await assertFails(db.doc('leaderboards/weekly').set({ winner: 'alice' }));
  });
});
