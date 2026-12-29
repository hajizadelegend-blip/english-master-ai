export type GamificationState = { xp: number; completedActivityCount: number; dailyDate: string; dailyActivities: number; };
function safe(value: unknown): number { return typeof value === "number" && Number.isSafeInteger(value) && value >= 0 ? value : 0; }
export function rewardForNewActivity(current: unknown, dateKey: string): GamificationState {
  const data = current && typeof current === "object" && !Array.isArray(current) ? current as Record<string, unknown> : {};
  return { xp: safe(data.xp) + 10, completedActivityCount: safe(data.completedActivityCount) + 1, dailyDate: dateKey, dailyActivities: (data.dailyDate === dateKey ? safe(data.dailyActivities) : 0) + 1 };
}
export function claimDailyQuest(current: unknown, dateKey: string): { state: Record<string, unknown>; claimed: boolean } {
  const data = current && typeof current === "object" && !Array.isArray(current) ? current as Record<string, unknown> : {};
  const count = data.dailyDate === dateKey ? safe(data.dailyActivities) : 0;
  if (count < 3 || data.dailyQuestClaimedDate === dateKey) return { state: data, claimed: false };
  return { state: { ...data, dailyQuestClaimedDate: dateKey }, claimed: true };
}
