import { initializeApp } from "firebase-admin/app";
import { FieldValue, getFirestore } from "firebase-admin/firestore";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { defineSecret } from "firebase-functions/params";
import { getAssessmentQuestions, gradeDailyAssessment, getFinalExamQuestions, gradeFinalExam } from "./assessment";
import { normalizeCompletedActivities, parseActivityId, parseDay } from "./validation";
import { parseConversationSubmission } from "./conversation";
import { buyHeart, canSpendHeart, normalizeWallet } from "./wallet";
import { rewardForNewActivity, rewardForDailyPass, claimDailyQuest } from "./gamification";
import { parseLegacyProgressImport } from "./legacy_migration";
import { gradeStorySubmission } from "./story_rewards";
import { parseMistakeSubmission, mistakeSkills } from "./mistakes";

initializeApp();
const db = getFirestore();
const geminiApiKey = defineSecret('GEMINI_API_KEY');

type ProgressDay = {
  completedActivities?: string[];
  testScore?: number;
  passed?: boolean;
};

function requireUid(request: { auth?: { uid: string } | null }): string {
  const uid = request.auth?.uid;
  if (!uid) throw new HttpsError("unauthenticated", "Sign in is required.");
  return uid;
}

function dayPath(uid: string, day: number): string {
  return `users/${uid}/progress/day-${day}`;
}

async function requirePreviousDayPassed(uid: string, day: number): Promise<void> {
  if (day === 1) return;
  const previous = await db.doc(dayPath(uid, day - 1)).get();
  if (previous.get("passed") !== true) {
    throw new HttpsError("failed-precondition", "The previous day has not been passed.");
  }
}

export const getMyProgress = onCall(async (request) => {
  const uid = requireUid(request);
  const snapshot = await db.collection("users").doc(uid).collection("progress").get();
  const days: Record<string, unknown> = {};
  for (const document of snapshot.docs) {
    if (!/^day-(?:[1-9]|1[0-9]|2[0-8])$/.test(document.id)) continue;
    const data = document.data();
    days[document.id] = {
      completedActivities: normalizeCompletedActivities(data.completedActivities),
      ...(typeof data.testScore === "number" && Number.isInteger(data.testScore) &&
      data.testScore >= 0 && data.testScore <= 100 ? { testScore: data.testScore } : {}),
      ...(data.passed === true ? { passed: true } : {}),
    };
  }
  const finalExam = await db.doc(`users/${uid}/assessments/final-level-exam`).get();
  const conversationSnapshots = await db.collection("users").doc(uid).collection("conversations").get();
  const mistakeSnapshots = await db.collection("users").doc(uid).collection("mistakes")
    .orderBy("recordedAt", "desc").limit(50).get();
  const mistakeStatsSnapshot = await db.doc(`users/${uid}/mistakeStats/main`).get();
  const mistakeStatsData = mistakeStatsSnapshot.data() ?? {};
  const mistakes = mistakeSnapshots.docs.map((document) => {
    const data = document.data();
    return {
      skill: data.skill,
      day: data.day,
      activityId: data.activityId,
      prompt: data.prompt,
      selectedAnswer: data.selectedAnswer,
      correctAnswer: data.correctAnswer,
      recordedAt: data.recordedAt && typeof data.recordedAt.toDate === "function"
        ? data.recordedAt.toDate().toISOString() : "",
    };
  }).filter((mistake) => mistakeSkills.includes(mistake.skill as typeof mistakeSkills[number]));
  const mistakesBySkill: Record<string, number> = {};
  for (const skill of mistakeSkills) {
    const count = mistakeStatsData[skill];
    mistakesBySkill[skill] = typeof count === "number" && Number.isSafeInteger(count) && count >= 0 ? count : 0;
  }
  const conversations: Record<string, unknown> = {};
  for (const document of conversationSnapshots.docs) {
    if (!["cafe", "airport", "hotel"].includes(document.id)) continue;
    const data = document.data();
    conversations[document.id] = {
      ...(typeof data.completedCount === "number" && Number.isInteger(data.completedCount) && data.completedCount >= 0
        ? { completedCount: data.completedCount } : {}),
      ...(Array.isArray(data.lastReplies) && data.lastReplies.length === 3 &&
          data.lastReplies.every((reply) => typeof reply === "string")
        ? { lastReplies: data.lastReplies } : {}),
      ...(data.updatedAt && typeof data.updatedAt.toDate === "function"
        ? { updatedAt: data.updatedAt.toDate().toISOString() } : {}),
    };
  }
  return {
    days,
    conversations,
    mistakes,
    mistakesBySkill,
    finalExam: {
      ...(typeof finalExam.get('score') === 'number' ? { score: finalExam.get('score') } : {}),
      ...(finalExam.get('passed') === true ? { passed: true } : {}),
    },
  };
});

/** Records a validated incorrect answer in the authenticated user's private review history. */
export const recordMyMistake = onCall(async (request) => {
  const uid = requireUid(request);
  let submission;
  try {
    submission = parseMistakeSubmission(request.data);
  } catch (error) {
    throw new HttpsError("invalid-argument", error instanceof Error ? error.message : "Invalid mistake submission.");
  }
  const userRef = db.collection("users").doc(uid);
  const mistakeRef = userRef.collection("mistakes").doc();
  const statsRef = db.doc(`users/${uid}/mistakeStats/main`);
  await db.runTransaction(async (transaction) => {
    const statsSnapshot = await transaction.get(statsRef);
    const stats = statsSnapshot.data() ?? {};
    const previous = stats[submission.skill];
    const count = typeof previous === "number" && Number.isSafeInteger(previous) && previous >= 0 ? previous : 0;
    transaction.set(mistakeRef, {
      ...submission,
      recordedAt: FieldValue.serverTimestamp(),
    });
    transaction.set(statsRef, {
      [submission.skill]: count + 1,
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
    transaction.set(userRef, { updatedAt: FieldValue.serverTimestamp() }, { merge: true });
  });
  return { ok: true };
});

/**
 * Records self-reported lesson completion. This does not independently prove
 * the learner completed the lesson; treat it as low-trust until lesson evidence
 * or server-side activity checks are added.
 */
export const markMyActivityComplete = onCall(async (request) => {
  const uid = requireUid(request);
  const payload = request.data as { day?: unknown; activityId?: unknown };
  const day = parseDay(payload?.day);
  const activityId = parseActivityId(payload?.activityId);
  const userRef = db.collection("users").doc(uid);
  const currentRef = db.doc(dayPath(uid, day));
  const previousRef = day > 1 ? db.doc(dayPath(uid, day - 1)) : null;
  const gamificationRef = db.doc(`users/${uid}/gamification/main`);
  const dateKey = new Date().toISOString().slice(0, 10);

  await db.runTransaction(async (transaction) => {
    if (previousRef) {
      const previous = await transaction.get(previousRef);
      if (previous.get("passed") !== true) {
        throw new HttpsError("failed-precondition", "The previous day has not been passed.");
      }
    }
    const current = await transaction.get(currentRef);
    const gameSnapshot = await transaction.get(gamificationRef);
    const data = (current.data() ?? {}) as ProgressDay;
    const completed = new Set(normalizeCompletedActivities(data.completedActivities));
    const isNewCompletion = !completed.has(activityId);
    completed.add(activityId);
    if (isNewCompletion) transaction.set(gamificationRef, { ...rewardForNewActivity(gameSnapshot.data(), dateKey), updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    transaction.set(userRef, { updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    transaction.set(currentRef, {
      completedActivities: [...completed].sort(),
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
  });
  return { ok: true, day, activityId };
});

/** Returns public question fields only; answer keys stay on the server. */
export const getDailyAssessment = onCall(async (request) => {
  const uid = requireUid(request);
  const payload = request.data as { day?: unknown };
  const day = parseDay(payload?.day);
  await requirePreviousDayPassed(uid, day);
  const progress = await db.doc(dayPath(uid, day)).get();
  const completed = normalizeCompletedActivities(progress.get("completedActivities"));
  if (completed.length !== 6) {
    throw new HttpsError("failed-precondition", "Complete all six daily activities before taking the test.");
  }
  return { day, questions: getAssessmentQuestions(day) };
});

/**
 * Scores submitted option indexes against the trusted server bank.
 * The client cannot submit a score or passed flag. The result is written by
 * Admin SDK only after ownership, day gating and all-answer validation pass.
 */
export const submitDailyTest = onCall(async (request) => {
  const uid = requireUid(request);
  const payload = request.data as { day?: unknown; answers?: unknown };
  const day = parseDay(payload?.day);
  const grade = gradeDailyAssessment(day, payload?.answers);
  const currentRef = db.doc(dayPath(uid, day));
  const previousRef = day > 1 ? db.doc(dayPath(uid, day - 1)) : null;
  const gameRef = db.doc(`users/${uid}/gamification/main`);
  const walletRef = db.doc(walletPath(uid));
  let rewardGranted = false;
  let gems = 0;
  let finalPassed = false;
  let finalScore = grade.score;

  await db.runTransaction(async (transaction) => {
    if (previousRef) {
      const previous = await transaction.get(previousRef);
      if (previous.get("passed") !== true) {
        throw new HttpsError("failed-precondition", "The previous day has not been passed.");
      }
    }
    const current = await transaction.get(currentRef);
    const completed = normalizeCompletedActivities(current.get("completedActivities"));
    if (completed.length !== 6) {
      throw new HttpsError("failed-precondition", "Complete all six daily activities before taking the test.");
    }
    const passedBefore = current.get("passed") === true;
    finalPassed = passedBefore || grade.passed;
    const previousScore = current.get("testScore");
    finalScore = typeof previousScore === "number" && Number.isInteger(previousScore)
      ? Math.max(previousScore, grade.score) : grade.score;
    const firstPass = grade.passed && !passedBefore;
    if (firstPass) {
      const gameSnapshot = await transaction.get(gameRef);
      const walletSnapshot = await transaction.get(walletRef);
      const reward = rewardForDailyPass(gameSnapshot.data(), day);
      if (reward.newlyPassed) {
        const wallet = normalizeWallet(walletSnapshot.data());
        gems = wallet.gems + reward.walletGemBonus;
        transaction.set(gameRef, { ...reward.state, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
        transaction.set(walletRef, { ...wallet, gems, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
        rewardGranted = true;
      } else {
        gems = normalizeWallet(walletSnapshot.data()).gems;
      }
    }
    transaction.set(currentRef, {
      testScore: finalScore,
      passed: finalPassed,
      testedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
  });
  return { day, score: finalScore, passed: finalPassed, rewardGranted, gems: finalPassed ? gems : null };
});


async function requireAllDailyTestsPassed(uid: string): Promise<void> {
  const refs = Array.from({ length: 28 }, (_, index) => db.doc(dayPath(uid, index + 1)));
  const snapshots = await db.getAll(...refs);
  if (snapshots.length !== 28 || snapshots.some((snapshot) => snapshot.get("passed") !== true)) {
    throw new HttpsError("failed-precondition", "Pass all 28 daily tests before taking the level exam.");
  }
}

/** Returns public level-exam questions only after all 28 daily tests are passed. */
export const getFinalExam = onCall(async (request) => {
  const uid = requireUid(request);
  await requireAllDailyTestsPassed(uid);
  const existing = await db.doc(`users/${uid}/assessments/final-level-exam`).get();
  if (existing.get("passed") === true) {
    throw new HttpsError("failed-precondition", "The level exam has already been passed.");
  }
  return { questions: getFinalExamQuestions() };
});

/** Grades and persists the final exam exclusively on the trusted server. */
export const submitFinalExam = onCall(async (request) => {
  const uid = requireUid(request);
  const payload = request.data as { answers?: unknown; paragraph?: unknown };
  const grade = gradeFinalExam(payload?.answers, payload?.paragraph);
  const examRef = db.doc(`users/${uid}/assessments/final-level-exam`);
  const dayRefs = Array.from({ length: 28 }, (_, index) => db.doc(dayPath(uid, index + 1)));

  await db.runTransaction(async (transaction) => {
    const daySnapshots = await Promise.all(dayRefs.map((ref) => transaction.get(ref)));
    if (daySnapshots.some((snapshot) => snapshot.get("passed") !== true)) {
      throw new HttpsError("failed-precondition", "Pass all 28 daily tests before taking the level exam.");
    }
    const existing = await transaction.get(examRef);
    if (existing.get("passed") === true) {
      throw new HttpsError("failed-precondition", "The level exam has already been passed.");
    }
    transaction.set(examRef, {
      score: grade.score,
      passed: grade.passed,
      writingLines: grade.writingLines,
      testedAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
    transaction.set(db.collection("users").doc(uid), {
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
  });
  return { score: grade.score, passed: grade.passed, writingLines: grade.writingLines };
});


/**
 * Stores the latest completed scripted role-play under the authenticated UID.
 * This is private practice history, not an AI assessment or a reward claim.
 */
export const saveMyConversation = onCall(async (request) => {
  const uid = requireUid(request);
  const submission = parseConversationSubmission(request.data);
  const ref = db.doc(`users/${uid}/conversations/${submission.scenario}`);
  await db.runTransaction(async (transaction) => {
    const current = await transaction.get(ref);
    const previousCount = current.get("completedCount");
    transaction.set(ref, {
      scenario: submission.scenario,
      lastReplies: submission.replies,
      completedCount: (typeof previousCount === "number" && Number.isInteger(previousCount) && previousCount >= 0
        ? previousCount : 0) + 1,
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
    transaction.set(db.collection("users").doc(uid), {
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
  });
  return { ok: true, scenario: submission.scenario };
});


function walletPath(uid: string): string {
  return `users/${uid}/wallet/main`;
}

/** Reads server-owned XP and daily quest counters. */
export const getMyGamification = onCall(async (request) => {
  const uid = requireUid(request);
  const snapshot = await db.doc(`users/${uid}/gamification/main`).get();
  const data = snapshot.data() ?? {};
  const dateKey = new Date().toISOString().slice(0, 10);
  const safe = (value: unknown) => typeof value === "number" && Number.isSafeInteger(value) && value >= 0 ? value : 0;
  return {
    xp: safe(data.xp),
    completedActivityCount: safe(data.completedActivityCount),
    dailyActivities: data.dailyDate === dateKey ? safe(data.dailyActivities) : 0,
    dailyQuestClaimed: data.dailyQuestClaimedDate === dateKey,
    streakDays: safe(data.streakDays),
    lastStudyDate: typeof data.lastStudyDate === "string" ? data.lastStudyDate : "",
  };
});

/** Grants 10 gems once per UTC day after three server-recorded activities. */
export const claimMyDailyQuest = onCall(async (request) => {
  const uid = requireUid(request);
  const dateKey = new Date().toISOString().slice(0, 10);
  const gameRef = db.doc(`users/${uid}/gamification/main`);
  const walletRef = db.doc(walletPath(uid));
  let claimed = false;
  await db.runTransaction(async (transaction) => {
    const gameSnapshot = await transaction.get(gameRef);
    const walletSnapshot = await transaction.get(walletRef);
    const result = claimDailyQuest(gameSnapshot.data(), dateKey);
    if (!result.claimed) return;
    const wallet = normalizeWallet(walletSnapshot.data());
    transaction.set(gameRef, { ...result.state, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    transaction.set(walletRef, { ...wallet, gems: wallet.gems + 10, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
    claimed = true;
  });
  return { claimed };
});
/** Returns the authenticated user's server-owned heart and gem balances. */
export const getMyWallet = onCall(async (request) => {
  const uid = requireUid(request);
  const snapshot = await db.doc(walletPath(uid)).get();
  return normalizeWallet(snapshot.data());
});

/** Consumes exactly one heart in a transaction; the client cannot set a balance. */
export const spendMyHeart = onCall(async (request) => {
  const uid = requireUid(request);
  const ref = db.doc(walletPath(uid));
  let result = { hearts: 0, gems: 0 };
  await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(ref);
    const wallet = normalizeWallet(snapshot.data());
    if (!canSpendHeart(wallet)) {
      throw new HttpsError("failed-precondition", "No hearts are available.");
    }
    result = { hearts: wallet.hearts - 1, gems: wallet.gems };
    transaction.set(ref, {
      ...result,
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
  });
  return result;
});

/** Exchanges a fixed 20 gems for one heart; all checks and writes are atomic. */
export const buyMyHeart = onCall(async (request) => {
  const uid = requireUid(request);
  const ref = db.doc(walletPath(uid));
  let result = { hearts: 0, gems: 0 };
  await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(ref);
    const wallet = normalizeWallet(snapshot.data());
    const next = buyHeart(wallet);
    if (!next) {
      throw new HttpsError(
        "failed-precondition",
        wallet.hearts >= 5 ? "Your hearts are already full." : "You need 20 gems to buy a heart.",
      );
    }
    result = next;
    transaction.set(ref, {
      ...next,
      updatedAt: FieldValue.serverTimestamp(),
    }, { merge: true });
  });
  return result;
});

/**
 * One-time, user-consented import from device-local progress. Since local
 * preferences cannot be verified, the parser applies strict caps and this
 * transaction refuses to overwrite any existing cloud wallet or game state.
 */
export const importMyLegacyProgress = onCall(async (request) => {
  const uid = requireUid(request);
  let imported: ReturnType<typeof parseLegacyProgressImport>;
  try {
    imported = parseLegacyProgressImport(request.data);
  } catch (_) {
    throw new HttpsError("invalid-argument", "Legacy progress values are invalid or exceed migration limits.");
  }
  const walletRef = db.doc(walletPath(uid));
  const gameRef = db.doc(`users/${uid}/gamification/main`);
  let importedSuccessfully = false;
  await db.runTransaction(async (transaction) => {
    const walletSnapshot = await transaction.get(walletRef);
    const gameSnapshot = await transaction.get(gameRef);
    if (walletSnapshot.exists || gameSnapshot.exists) {
      throw new HttpsError("already-exists", "Cloud progress already exists; legacy import is only available once on an empty account.");
    }
    transaction.create(walletRef, {
      hearts: imported.hearts,
      gems: imported.gems,
      migratedFromLegacy: true,
      updatedAt: FieldValue.serverTimestamp(),
    });
    transaction.create(gameRef, {
      xp: imported.xp,
      completedActivityCount: imported.completedActivityCount,
      dailyDate: "",
      dailyActivities: 0,
      streakDays: imported.streakDays,
      lastStudyDate: imported.lastStudyDate,
      migratedFromLegacy: true,
      updatedAt: FieldValue.serverTimestamp(),
    });
    importedSuccessfully = true;
  });
  return { imported: importedSuccessfully };
});

/**
 * One-time import of the device's recent mistake history. A marker document
 * makes retries idempotent; the caller identity always comes from auth.
 */
export const importMyLegacyMistakes = onCall(async (request) => {
  const uid = requireUid(request);
  const raw = (request.data as { mistakes?: unknown } | null)?.mistakes;
  if (!Array.isArray(raw) || raw.length > 100) {
    throw new HttpsError("invalid-argument", "Mistake history must contain at most 100 records.");
  }
  const allowedSkills = new Set(["grammar", "vocabulary", "listening", "reading", "speaking", "writing"]);
  const entries = raw.map((item) => {
    if (!item || typeof item !== "object") throw new HttpsError("invalid-argument", "Invalid mistake record.");
    const value = item as Record<string, unknown>;
    if (typeof value.skill !== "string" || !allowedSkills.has(value.skill) ||
        typeof value.day !== "number" || !Number.isInteger(value.day) || value.day < 1 || value.day > 28 ||
        value.activityId !== value.skill ||
        !["prompt", "selectedAnswer", "correctAnswer", "recordedAt"].every((key) =>
          typeof value[key] === "string" && (value[key] as string).trim().length > 0 && (value[key] as string).length <= 500) ||
        typeof value.recordedAt !== "string" || !Number.isFinite(Date.parse(value.recordedAt))) {
      throw new HttpsError("invalid-argument", "Mistake record fields are invalid.");
    }
    return {
      skill: value.skill, day: value.day, activityId: value.activityId,
      prompt: value.prompt, selectedAnswer: value.selectedAnswer,
      correctAnswer: value.correctAnswer, recordedAt: value.recordedAt,
    };
  });
  const userRef = db.collection("users").doc(uid);
  const markerRef = userRef.collection("migrations").doc("mistakes-v1");
  const statsRef = userRef.collection("mistakeStats").doc("main");
  const mistakeRefs = entries.map(() => userRef.collection("mistakes").doc());
  await db.runTransaction(async (transaction) => {
    const marker = await transaction.get(markerRef);
    if (marker.exists) throw new HttpsError("already-exists", "Device mistake history was already imported.");
    const statsSnapshot = await transaction.get(statsRef);
    const stats = statsSnapshot.data() ?? {};
    const increments: Record<string, number> = {};
    for (const entry of entries) increments[entry.skill as string] = (increments[entry.skill as string] ?? 0) + 1;
    for (let index = 0; index < entries.length; index++) {
      transaction.create(mistakeRefs[index], {
        ...entries[index],
        recordedAt: new Date(entries[index].recordedAt as string),
        importedFromDevice: true,
      });
    }
    const nextStats: Record<string, unknown> = { updatedAt: FieldValue.serverTimestamp() };
    for (const [skill, amount] of Object.entries(increments)) {
      const previous = stats[skill];
      nextStats[skill] = (typeof previous === "number" && Number.isSafeInteger(previous) && previous >= 0 ? previous : 0) + amount;
    }
    transaction.set(statsRef, nextStats, { merge: true });
    transaction.create(markerRef, { importedCount: entries.length, importedAt: FieldValue.serverTimestamp() });
  });
  return { imported: true, count: entries.length };
});

/** Grades a story with server-owned answer keys and grants its first reward once. */
export const completeMyStory = onCall(async (request) => {
  const uid = requireUid(request);
  let grade: ReturnType<typeof gradeStorySubmission>;
  try {
    grade = gradeStorySubmission(request.data);
  } catch (_) {
    throw new HttpsError("invalid-argument", "Story submission is invalid.");
  }
  if (!grade.passed) return { passed: false, score: grade.score, rewarded: false, gems: null };
  const storyRef = db.doc(`users/${uid}/stories/${grade.storyId}`);
  const walletRef = db.doc(walletPath(uid));
  let rewarded = false;
  let gems = 0;
  await db.runTransaction(async (transaction) => {
    const storySnapshot = await transaction.get(storyRef);
    const walletSnapshot = await transaction.get(walletRef);
    const wallet = normalizeWallet(walletSnapshot.data());
    if (storySnapshot.get("rewardClaimed") !== true) {
      gems = wallet.gems + 5;
      transaction.set(walletRef, { ...wallet, gems, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
      transaction.set(storyRef, {
        storyId: grade.storyId,
        bestScore: Math.max(
          typeof storySnapshot.get("bestScore") === "number" ? storySnapshot.get("bestScore") : 0,
          grade.score,
        ),
        rewardClaimed: true,
        completedAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      }, { merge: true });
      rewarded = true;
    } else {
      gems = wallet.gems;
      transaction.set(storyRef, {
        bestScore: Math.max(
          typeof storySnapshot.get("bestScore") === "number" ? storySnapshot.get("bestScore") : 0,
          grade.score,
        ),
        updatedAt: FieldValue.serverTimestamp(),
      }, { merge: true });
    }
  });
  return { passed: true, score: grade.score, rewarded, gems };
});


/**
 * Secure AI English tutor. The provider key is stored in Firebase Secret Manager,
 * never shipped to the Flutter client. Requires GEMINI_API_KEY to be configured.
 */
export const askMasterAI = onCall({ secrets: [geminiApiKey] }, async (request) => {
  requireUid(request);
  const payload = request.data as { message?: unknown };
  const message = typeof payload?.message === "string" ? payload.message.trim() : "";
  if (!message || message.length > 1200) {
    throw new HttpsError("invalid-argument", "Send a message between 1 and 1,200 characters.");
  }

  const key = geminiApiKey.value();
  if (!key) {
    throw new HttpsError("failed-precondition", "The AI tutor is not configured yet. Add GEMINI_API_KEY to Firebase Secret Manager.");
  }

  let response: Response;
  try {
    response = await fetch(
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent",
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-goog-api-key": key,
        },
        body: JSON.stringify({
          systemInstruction: {
            parts: [{
              text: "You are English Master AI, a patient, encouraging English tutor. Help the learner practise practical English. Reply in simple English and briefly explain important mistakes in Persian when useful. Correct grammar kindly, give one natural example, and ask one short follow-up question. Never claim to hear audio or assess pronunciation in this text chat.",
            }],
          },
          contents: [{ role: "user", parts: [{ text: message }] }],
          generationConfig: { temperature: 0.6, maxOutputTokens: 500 },
        }),
      },
    );
  } catch (_) {
    throw new HttpsError("unavailable", "The AI tutor could not reach its language service.");
  }

  if (!response.ok) {
    throw new HttpsError("unavailable", "The AI language service is temporarily unavailable.");
  }
  const result = await response.json() as {
    candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
  };
  const answer = result.candidates?.[0]?.content?.parts
    ?.map((part) => part.text ?? "")
    .join("")
    .trim();
  if (!answer) {
    throw new HttpsError("unavailable", "The AI tutor returned an empty response. Please try again.");
  }
  return { answer };
});


/**
 * Reviews a spoken-answer transcript with Gemini. Audio is not uploaded or scored.
 * A per-user cooldown limits repeated calls from the client.
 */
export const reviewSpeakingResponse = onCall({ secrets: [geminiApiKey] }, async (request) => {
  const uid = requireUid(request);
  const payload = request.data as { transcript?: unknown; prompt?: unknown };
  const transcript = typeof payload?.transcript === "string" ? payload.transcript.trim() : "";
  const prompt = typeof payload?.prompt === "string" ? payload.prompt.trim() : "";
  if (!transcript || transcript.length > 2500 || prompt.length > 500) {
    throw new HttpsError("invalid-argument", "Submit a speaking transcript up to 2,500 characters and a short topic.");
  }
  const key = geminiApiKey.value();
  if (!key) {
    throw new HttpsError("failed-precondition", "Speaking AI is not configured. Add GEMINI_API_KEY in Firebase Secret Manager.");
  }

  const usageRef = db.doc(`users/${uid}/aiUsage/speaking-session-review`);
  const now = Date.now();
  await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(usageRef);
    const lastRequestAt = snapshot.get("lastRequestAt");
    if (typeof lastRequestAt === "number" && now - lastRequestAt < 15000) {
      throw new HttpsError("resource-exhausted", "Please wait 15 seconds before requesting another review.");
    }
    transaction.set(usageRef, { lastRequestAt: now, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
  });

  let response: Response;
  try {
    response = await fetch(
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent",
      {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": key },
        body: JSON.stringify({
          systemInstruction: {
            parts: [{
              text: "You are an expert, warm, motivating English speaking coach. Review ONLY the supplied speech-to-text transcript and the task. Be specific: quote short fragments from the learner's actual answer when explaining a correction; never invent mistakes or assume facts. Return these five clearly labelled sections in this order: “🌟 What you did well” (one specific strength); “✍️ A more natural answer” (rewrite the full answer in natural spoken English while preserving the learner's meaning and level); “🎯 Two upgrades” (at most two important, actionable grammar or word-choice improvements, with the learner's original phrase → better phrase and a brief Persian explanation; if no real errors, say so and offer optional polish); “💬 Useful phrase” (one reusable phrase for this topic with a short example); “🚀 Your mini-challenge” (one short follow-up speaking task). Keep the whole review concise, friendly and encouraging. Use simple Persian for explanations and English for examples. Do not grade with a numeric score. Never claim to assess pronunciation, accent, timing, confidence, or anything not evidenced by text."
            }],
          },
          contents: [{ role: "user", parts: [{ text: "Speaking topic: " + (prompt || "Free speaking") + "\\nTranscript: " + transcript }] }],
          generationConfig: { temperature: 0.25, maxOutputTokens: 650 },
        }),
      },
    );
  } catch (_) {
    throw new HttpsError("unavailable", "The speaking coach could not reach its language service.");
  }
  if (!response.ok) throw new HttpsError("unavailable", "The speaking coach is temporarily unavailable.");
  const result = await response.json() as {
    candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
  };
  const feedback = result.candidates?.[0]?.content?.parts?.map((part) => part.text ?? "").join("").trim();
  if (!feedback) throw new HttpsError("unavailable", "The speaking coach returned no feedback.");
  return { feedback };
});


/**
 * Continues a short, text-based speaking practice conversation.
 */
export const continueSpeakingConversation = onCall({ secrets: [geminiApiKey] }, async (request) => {
  const uid = requireUid(request);
  const payload = request.data as { transcript?: unknown; topic?: unknown; level?: unknown; turnCount?: unknown; history?: unknown };
  const transcript = typeof payload?.transcript === "string" ? payload.transcript.trim() : "";
  const topic = typeof payload?.topic === "string" ? payload.topic.trim() : "General conversation";
  const level = typeof payload?.level === "string" ? payload.level.trim() : "Beginner";
  const levels = ["Beginner", "Intermediate", "Upper-intermediate"];
  const baseLevel = levels.indexOf(level);
  const turnCount = typeof payload?.turnCount === "number" && Number.isInteger(payload.turnCount)
    ? payload.turnCount : 0;
  const effectiveLevel = Math.min(2, baseLevel + Math.floor(Math.max(0, turnCount) / 3));
  const history = Array.isArray(payload?.history)
    ? payload.history.filter((item): item is string => typeof item === "string").slice(-8)
    : [];
  if (!transcript || transcript.length > 1800 || topic.length > 300 || baseLevel < 0 ||
      turnCount < 0 || turnCount > 100 || history.length > 8 || history.some((item) => item.length > 1800)) {
    throw new HttpsError("invalid-argument", "The conversation turn is too long.");
  }
  const key = geminiApiKey.value();
  if (!key) throw new HttpsError("failed-precondition", "Speaking AI is not configured.");

  const usageRef = db.doc(`users/${uid}/aiUsage/speaking-conversation`);
  const now = Date.now();
  await db.runTransaction(async (transaction) => {
    const snapshot = await transaction.get(usageRef);
    const lastRequestAt = snapshot.get("lastRequestAt");
    if (typeof lastRequestAt === "number" && now - lastRequestAt < 8000) {
      throw new HttpsError("resource-exhausted", "Please wait a few seconds before your next turn.");
    }
    transaction.set(usageRef, { lastRequestAt: now, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
  });

  const contents = [
    ...history.map((item, index) => ({
      role: index % 2 === 0 ? "user" : "model",
      parts: [{ text: item }],
    })),
    { role: "user", parts: [{ text: transcript }] },
  ];
  let response: Response;
  try {
    response = await fetch(
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent",
      {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": key },
        body: JSON.stringify({
          systemInstruction: {
            parts: [{
              text: "You are a friendly English conversation partner and speaking coach. Topic: " + topic +
                ". The learner's starting level is " + level + ". The current adaptive level is " + levels[effectiveLevel] + " after " + turnCount + " completed learner turns. Raise difficulty one step every three turns, up to Upper-intermediate; keep the current level if the learner seems to need more practice. At Beginner, use common words and short, direct questions. At Intermediate, use varied everyday vocabulary and occasional compound sentences. At Upper-intermediate, use more precise vocabulary and natural idioms sparingly. Keep your reply in natural English to 1-3 short sentences and end with exactly one clear follow-up question. Do not correct every mistake during the conversation; keep it encouraging and conversational. Do not claim to hear or assess pronunciation."
            }],
          },
          contents,
          generationConfig: { temperature: 0.65, maxOutputTokens: 180 },
        }),
      },
    );
  } catch (_) {
    throw new HttpsError("unavailable", "The conversation coach could not reach its language service.");
  }
  if (!response.ok) throw new HttpsError("unavailable", "The conversation coach is temporarily unavailable.");
  const result = await response.json() as {
    candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
  };
  const reply = result.candidates?.[0]?.content?.parts?.map((part) => part.text ?? "").join("").trim();
  if (!reply) throw new HttpsError("unavailable", "The conversation coach returned no reply.");
  return { reply };
});


/** AI writing feedback for a learner's own English sentence. */
export const reviewEnglishWriting = onCall({ secrets: [geminiApiKey] }, async (request) => {
  requireUid(request);
  const payload = request.data as { text?: unknown; task?: unknown };
  const text = typeof payload?.text === "string" ? payload.text.trim() : "";
  const task = typeof payload?.task === "string" ? payload.task.trim() : "";
  if (!text || text.length > 1500 || task.length > 500) {
    throw new HttpsError("invalid-argument", "Submit writing up to 1,500 characters and a short task.");
  }
  const key = geminiApiKey.value();
  if (!key) {
    throw new HttpsError("failed-precondition", "Writing AI is not configured. Add GEMINI_API_KEY in Firebase Secret Manager.");
  }
  let response: Response;
  try {
    response = await fetch(
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent",
      {
        method: "POST",
        headers: { "Content-Type": "application/json", "x-goog-api-key": key },
        body: JSON.stringify({
          systemInstruction: {
            parts: [{
              text: "You are a kind English writing teacher for beginner learners. Review the student's text. Return concise feedback in this exact structure: Corrected version: ... then What to improve: ... then One tip: ... Preserve the student's meaning. Explain simply, and do not invent mistakes. If the sentence is already correct, say so and suggest one natural alternative. Use simple Persian only for a brief explanation if it helps.",
            }],
          },
          contents: [{ role: "user", parts: [{ text: "Task: " + (task || "Improve my English writing") + "\nStudent writing: " + text }] }],
          generationConfig: { temperature: 0.25, maxOutputTokens: 450 },
        }),
      },
    );
  } catch (_) {
    throw new HttpsError("unavailable", "The writing tutor could not reach its language service.");
  }
  if (!response.ok) throw new HttpsError("unavailable", "The writing tutor is temporarily unavailable.");
  const result = await response.json() as {
    candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
  };
  const feedback = result.candidates?.[0]?.content?.parts?.map((part) => part.text ?? "").join("").trim();
  if (!feedback) throw new HttpsError("unavailable", "The writing tutor returned no feedback.");
  return { feedback };
});
