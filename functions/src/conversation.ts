import { HttpsError } from "firebase-functions/v2/https";

export type ConversationScenario = "cafe" | "airport" | "hotel";

export function parseConversationSubmission(value: unknown): {
  scenario: ConversationScenario;
  replies: string[];
} {
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    throw new HttpsError("invalid-argument", "A conversation submission is required.");
  }
  const payload = value as { scenario?: unknown; replies?: unknown };
  const allowed: ConversationScenario[] = ["cafe", "airport", "hotel"];
  if (typeof payload.scenario !== "string" || !allowed.includes(payload.scenario as ConversationScenario)) {
    throw new HttpsError("invalid-argument", "Unknown conversation scenario.");
  }
  if (!Array.isArray(payload.replies) || payload.replies.length !== 3 ||
      payload.replies.some((reply) => typeof reply !== "string" || reply.trim().length === 0 || reply.length > 300)) {
    throw new HttpsError("invalid-argument", "A completed conversation must contain three replies of 1–300 characters.");
  }
  return {
    scenario: payload.scenario as ConversationScenario,
    replies: payload.replies.map((reply: string) => reply.trim()),
  };
}
