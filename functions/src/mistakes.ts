export const mistakeSkills = ["grammar", "vocabulary", "listening", "reading", "speaking", "writing"] as const;
export type MistakeSkill = typeof mistakeSkills[number];

export type MistakeSubmission = {
  skill: MistakeSkill;
  day: number;
  activityId: MistakeSkill;
  prompt: string;
  selectedAnswer: string;
  correctAnswer: string;
};

function boundedText(value: unknown, field: string): string {
  if (typeof value !== "string" || value.trim().length === 0 || value.length > 300) {
    throw new Error(`Invalid mistake field: ${field}.`);
  }
  return value.trim();
}

export function parseMistakeSubmission(value: unknown): MistakeSubmission {
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    throw new Error("Mistake submission must be an object.");
  }
  const data = value as Record<string, unknown>;
  if (typeof data.day !== "number" || !Number.isSafeInteger(data.day) || data.day < 1 || data.day > 28) {
    throw new Error("Invalid learning day.");
  }
  if (typeof data.skill !== "string" || !mistakeSkills.includes(data.skill as MistakeSkill)) {
    throw new Error("Invalid learning skill.");
  }
  if (data.activityId !== data.skill) {
    throw new Error("Activity and skill must match.");
  }
  return {
    skill: data.skill as MistakeSkill,
    day: data.day,
    activityId: data.skill as MistakeSkill,
    prompt: boundedText(data.prompt, "prompt"),
    selectedAnswer: boundedText(data.selectedAnswer, "selectedAnswer"),
    correctAnswer: boundedText(data.correctAnswer, "correctAnswer"),
  };
}
