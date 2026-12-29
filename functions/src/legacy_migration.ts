export type LegacyProgressImport = {
  xp: number;
  completedActivityCount: number;
  hearts: number;
  gems: number;
  streakDays: number;
  lastStudyDate: string;
};

const integerInRange = (value: unknown, min: number, max: number): number => {
  if (typeof value !== "number" || !Number.isSafeInteger(value) || value < min || value > max) {
    throw new Error("Legacy progress contains an invalid value.");
  }
  return value;
};

/** Device values are unverified; strict caps and one-time empty-account import apply. */
export function parseLegacyProgressImport(value: unknown): LegacyProgressImport {
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    throw new Error("Legacy progress must be an object.");
  }
  const data = value as Record<string, unknown>;
  const streakDays = integerInRange(data.streakDays ?? 0, 0, 3650);
  const lastStudyDate = data.lastStudyDate ?? "";
  if (typeof lastStudyDate !== "string" ||
      (lastStudyDate !== "" && !/^\\d{4}-\\d{2}-\\d{2}$/.test(lastStudyDate)) ||
      (streakDays > 0 && lastStudyDate === "")) {
    throw new Error("Legacy streak data is invalid.");
  }
  if (lastStudyDate !== "") {
    const parsed = new Date(`${lastStudyDate}T00:00:00.000Z`);
    if (!Number.isFinite(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== lastStudyDate) {
      throw new Error("Legacy study date is invalid.");
    }
  }
  return {
    xp: integerInRange(data.xp, 0, 5000),
    completedActivityCount: integerInRange(data.completedActivityCount, 0, 500),
    hearts: integerInRange(data.hearts, 0, 5),
    gems: integerInRange(data.gems, 0, 500),
    streakDays,
    lastStudyDate,
  };
}
