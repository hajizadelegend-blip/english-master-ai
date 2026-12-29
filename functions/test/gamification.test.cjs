const test = require("node:test");
const assert = require("node:assert/strict");
const { rewardForNewActivity, rewardForDailyPass, claimDailyQuest } = require("../lib/gamification");

test("new activity adds ten XP and increments today's count", () => {
  assert.deepEqual(
    rewardForNewActivity({ xp: 20, completedActivityCount: 2, dailyDate: "2026-12-29", dailyActivities: 1, streakDays: 2, lastStudyDate: "2026-12-28" }, "2026-12-29"),
    { xp: 30, completedActivityCount: 3, dailyDate: "2026-12-29", dailyActivities: 2, streakDays: 3, lastStudyDate: "2026-12-29" },
  );
});
test("daily count increments without inflating streak more than once a day", () => {
  const next = rewardForNewActivity({ xp: 20, completedActivityCount: 2, dailyDate: "2026-12-29", dailyActivities: 1, streakDays: 3, lastStudyDate: "2026-12-29" }, "2026-12-29");
  assert.equal(next.dailyActivities, 2);
  assert.equal(next.streakDays, 3);
});
test("a missed day resets the streak to one", () => {
  const next = rewardForNewActivity({ streakDays: 8, lastStudyDate: "2026-12-27" }, "2026-12-29");
  assert.equal(next.streakDays, 1);
});
test("daily pass grants 50 XP and five gems once per day", () => {
  const first = rewardForDailyPass({ xp: 20, passedDays: [1] }, 2);
  assert.equal(first.newlyPassed, true);
  assert.equal(first.state.xp, 70);
  assert.equal(first.walletGemBonus, 5);
  const repeat = rewardForDailyPass(first.state, 2);
  assert.equal(repeat.newlyPassed, false);
  assert.equal(repeat.walletGemBonus, 0);
  assert.equal(repeat.state.xp, 70);
});
test("daily quest requires three activities and can be claimed once", () => {
  const first = claimDailyQuest({ dailyDate: "2026-12-29", dailyActivities: 3 }, "2026-12-29");
  assert.equal(first.claimed, true);
  assert.equal(claimDailyQuest(first.state, "2026-12-29").claimed, false);
  assert.equal(claimDailyQuest({ dailyDate: "2026-12-29", dailyActivities: 2 }, "2026-12-29").claimed, false);
});
