export type StoryId = "bookshop" | "cafe" | "airport";
const STORY_ANSWERS: Record<StoryId, readonly number[]> = {
  bookshop: [0, 1, 0],
  cafe: [0, 1, 0],
  airport: [0, 0, 0],
};

export function gradeStorySubmission(value: unknown): { storyId: StoryId; score: number; passed: boolean } {
  if (!value || typeof value !== "object" || Array.isArray(value)) throw new Error("Invalid story submission.");
  const data = value as Record<string, unknown>;
  const storyId = data.storyId;
  if (storyId !== "bookshop" && storyId !== "cafe" && storyId !== "airport") throw new Error("Unknown story.");
  const answers = data.answers;
  if (!Array.isArray(answers) || answers.length !== 3 || answers.some((answer) => !Number.isInteger(answer) || answer < 0 || answer > 2)) {
    throw new Error("Story answers must contain exactly three valid choices.");
  }
  const score = answers.reduce((total: number, answer: number, index: number) => total + (answer === STORY_ANSWERS[storyId][index] ? 1 : 0), 0);
  return { storyId, score, passed: score >= 2 };
}
