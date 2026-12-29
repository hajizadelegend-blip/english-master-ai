import { HttpsError } from "firebase-functions/v2/https";

export const ACTIVITY_IDS = new Set([
  "vocabulary",
  "grammar",
  "listening",
  "writing",
  "reading",
  "speaking",
]);

export function parseDay(value: unknown): number {
  if (typeof value !== "number" || !Number.isInteger(value) || value < 1 || value > 28) {
    throw new HttpsError("invalid-argument", "Day must be an integer from 1 to 28.");
  }
  return value;
}

export function parseActivityId(value: unknown): string {
  if (typeof value !== "string" || !ACTIVITY_IDS.has(value)) {
    throw new HttpsError("invalid-argument", "Unknown daily activity.");
  }
  return value;
}

/** Returns a sorted, unique allow-listed activity list from untrusted stored data. */
export function normalizeCompletedActivities(value: unknown): string[] {
  if (!Array.isArray(value)) return [];
  return [...new Set(value.filter(
    (item): item is string => typeof item === "string" && ACTIVITY_IDS.has(item),
  ))].sort();
}
