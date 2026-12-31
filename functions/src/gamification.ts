export type GamificationState = {
  xp: number;
  completedActivityCount: number;
  dailyDate: string;
  dailyActivities: number;
  streakDays: number;
  lastStudyDate: string;
};
function safe(value: unknown): number {
  return typeof value === "number" && Number.isSafeInteger(value) && value >= 0 ? value : 0;
}
function shiftDate(dateKey: string, days: number): string {
  const date = new Date(`${dateKey}T00:00:00.000Z`);
  date.setUTCDate(date.getUTCDate() + days);
  return date.toISOString().slice(0, 10);
}
export function rewardForNewActivity(current: unknown, dateKey: string): GamificationState {
  const data = current && typeof current === "object" && !Array.isArray(current) ? current as Record<string, unknown> : {};
  const lastStudyDate = typeof data.lastStudyDate === "string" ? data.lastStudyDate : "";
  const alreadyStudiedToday = lastStudyDate === dateKey;
  const streakDays = alreadyStudiedToday ? safe(data.streakDays) :
    lastStudyDate === shiftDate(dateKey, -1) ? safe(data.streakDays) + 1 : 1;
  return {
    xp: safe(data.xp) + 10,
    completedActivityCount: safe(data.completedActivityCount) + 1,
    dailyDate: dateKey,
    dailyActivities: (data.dailyDate === dateKey ? safe(data.dailyActivities) : 0) + 1,
    streakDays,
    lastStudyDate: dateKey,
  };
}
export function rewardForDailyPass(current: unknown, day: number): { state: Record<string, unknown>; walletGemBonus: number; newlyPassed: boolean } {
  const data = current && typeof current === "object" && !Array.isArray(current) ? current as Record<string, unknown> : {};
  const passedDays = Array.isArray(data.passedDays) ? data.passedDays.filter((day): day is number => Number.isInteger(day) && day >= 1 && day <= 28) : [];
  if (data.passedDays && !Array.isArray(data.passedDays)) {
    return { state: data, walletGemBonus: 0, newlyPassed: false };
  }
  if (passedDays.includes(day)) return { state: data, walletGemBonus: 0, newlyPassed: false };
  return {
    state: { ...data, xp: safe(data.xp) + 50, passedDays: [...new Set([...passedDays, day])].sort((a, b) => a - b) },
    walletGemBonus: 5,
    newlyPassed: true,
  };
}
export function claimDailyQuest(current: unknown, dateKey: string): { state: Record<string, unknown>; claimed: boolean } {
  const data = current && typeof current === "object" && !Array.isArray(current) ? current as Record<string, unknown> : {};
  const count = data.dailyDate === dateKey ? safe(data.dailyActivities) : 0;
  if (count < 3 || data.dailyQuestClaimedDate === dateKey) return { state: data, claimed: false };
  return { state: { ...data, dailyQuestClaimedDate: dateKey }, claimed: true };
}
