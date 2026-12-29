const test = require("node:test");
const assert = require("node:assert/strict");
const { rewardForNewActivity, claimDailyQuest } = require("../lib/gamification");

test("new activity adds ten XP and increments today's count", () => {
  assert.deepEqual(rewardForNewActivity({ xp: 20, completedActivityCount: 2, dailyDate: "2026-12-29", dailyActivities: 1 }, "2026-12-29"), { xp: 30, completedActivityCount: 3, dailyDate: "2026-12-29", dailyActivities: 2 });
});
test("daily count resets on a new date", () => {
  assert.equal(rewardForNewActivity({ xp: 20, completedActivityCount: 2, dailyDate: "2026-12-28", dailyActivities: 3 }, "2026-12-29").dailyActivities, 1);
});
test("daily quest requires three activities and can be claimed once", () => {
  const first = claimDailyQuest({ dailyDate: "2026-12-29", dailyActivities: 3 }, "2026-12-29");
  assert.equal(first.claimed, true);
  assert.equal(claimDailyQuest(first.state, "2026-12-29").claimed, false);
  assert.equal(claimDailyQuest({ dailyDate: "2026-12-29", dailyActivities: 2 }, "2026-12-29").claimed, false);
});
