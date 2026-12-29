import { initializeApp } from "firebase-admin/app";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { ACTIVITY_IDS, parseActivityId, parseDay } from "./validation";

initializeApp();
const db = getFirestore();



type ProgressDay = {
  completedActivities?: string[];
  testScore?: number;
  passed?: boolean;
};

function requireUid(request: { auth?: { uid: string } | null }): string {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError("unauthenticated", "Sign in is required.");
  }
  return uid;
}

function dayPath(uid: string, day: number): string {
  return `users/${uid}/progress/day-${day}`;
}

/**
 * Returns only the authenticated caller's progress.
 * Admin SDK bypasses Firestore rules, so UID comes exclusively from callable auth.
 */
export const getMyProgress = onCall(async (request) => {
  const uid = requireUid(request);
  const snapshot = await db.collection("users").doc(uid).collection("progress").get();
  const days: Record<string, unknown> = {};
  for (const document of snapshot.docs) {
    if (!/^day-(?:[1-9]|1[0-9]|2[0-8])$/.test(document.id)) continue;
    const data = document.data();
    days[document.id] = {
      completedActivities: Array.isArray(data.completedActivities)
        ? data.completedActivities.filter(
            (item): item is string =>
              typeof item === "string" && ACTIVITY_IDS.has(item),
          )
        : [],
      ...(typeof data.testScore === "number" &&
      Number.isInteger(data.testScore) &&
      data.testScore >= 0 &&
      data.testScore <= 100
        ? { testScore: data.testScore }
        : {}),
      ...(data.passed === true ? { passed: true } : {}),
    };
  }
  return { days };
});

/**
 * Records a learner's self-reported completion of one of the six daily activities.
 * This endpoint enforces ownership and day-unlock sequencing. It does not prove
 * that learning content was genuinely completed; production evidence/assessment
 * validation must be added before activity completion is treated as high-trust.
 */
export const markMyActivityComplete = onCall(async (request) => {
  const uid = requireUid(request);
  const payload = request.data as { day?: unknown; activityId?: unknown };
  const day = parseDay(payload?.day);
  const activityId = parseActivityId(payload?.activityId);

  const userRef = db.collection("users").doc(uid);
  const currentRef = db.doc(dayPath(uid, day));
  const previousRef = day > 1 ? db.doc(dayPath(uid, day - 1)) : null;

  await db.runTransaction(async (transaction) => {
    if (previousRef) {
      const previous = await transaction.get(previousRef);
      if (previous.get("passed") !== true) {
        throw new HttpsError("failed-precondition", "The previous day has not been passed.");
      }
    }

    const current = await transaction.get(currentRef);
    const data = (current.data() ?? {}) as ProgressDay;
    const completed = new Set(
      Array.isArray(data.completedActivities)
        ? data.completedActivities.filter((item): item is string => typeof item === "string")
        : [],
    );
    completed.add(activityId);

    transaction.set(userRef, { updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    transaction.set(currentRef, {
      completedActivities: [...completed].sort(),
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
  });

  return { ok: true, day, activityId };
});

/**
 * Intentionally does not accept a client-computed score or passed flag.
 * A trusted question bank and server-side answer grader must be implemented
 * before daily/final exam submissions can change progression.
 */
export const submitDailyTest = onCall(async (request) => {
  requireUid(request);
  throw new HttpsError(
    "failed-precondition",
    "Server-side assessment grading is not configured; no score was saved.",
  );
});
