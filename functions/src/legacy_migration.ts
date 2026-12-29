export type LegacyProgressImport = {
  xp: number;
  completedActivityCount: number;
  hearts: number;
  gems: number;
};

const integerInRange = (value: unknown, min: number, max: number): number => {
  if (typeof value !== "number" || !Number.isSafeInteger(value) || value < min || value > max) {
    throw new Error("Legacy progress contains an invalid value.");
  }
  return value;
};

/**
 * Legacy SharedPreferences cannot be cryptographically verified. Imports are
 * therefore explicitly bounded and may only initialize completely empty cloud
 * progress documents once; callers must obtain user consent before invoking.
 */
export function parseLegacyProgressImport(value: unknown): LegacyProgressImport {
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    throw new Error("Legacy progress must be an object.");
  }
  const data = value as Record<string, unknown>;
  return {
    xp: integerInRange(data.xp, 0, 5000),
    completedActivityCount: integerInRange(data.completedActivityCount, 0, 500),
    hearts: integerInRange(data.hearts, 0, 5),
    gems: integerInRange(data.gems, 0, 500),
  };
}
