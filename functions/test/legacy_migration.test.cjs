const test = require("node:test");
const assert = require("node:assert/strict");
const { parseLegacyProgressImport } = require("../lib/legacy_migration");

test("accepts bounded legacy progress and streak values", () => {
  assert.deepEqual(parseLegacyProgressImport({
    xp: 250, completedActivityCount: 20, hearts: 3, gems: 45,
    streakDays: 4, lastStudyDate: "2026-12-29",
  }), {
    xp: 250, completedActivityCount: 20, hearts: 3, gems: 45,
    streakDays: 4, lastStudyDate: "2026-12-29",
  });
});
test("defaults legacy streak fields when omitted", () => {
  assert.equal(parseLegacyProgressImport({ xp: 0, completedActivityCount: 0, hearts: 5, gems: 0 }).streakDays, 0);
});
test("rejects malformed, out-of-range, and inconsistent legacy values", () => {
  assert.throws(() => parseLegacyProgressImport({ xp: 5001, completedActivityCount: 0, hearts: 5, gems: 0 }));
  assert.throws(() => parseLegacyProgressImport({ xp: 0, completedActivityCount: -1, hearts: 5, gems: 0 }));
  assert.throws(() => parseLegacyProgressImport({ xp: 0, completedActivityCount: 0, hearts: 5, gems: 0, streakDays: 2, lastStudyDate: "" }));
  assert.throws(() => parseLegacyProgressImport({ xp: 0, completedActivityCount: 0, hearts: 5, gems: 0, lastStudyDate: "2026-02-31" }));
  assert.throws(() => parseLegacyProgressImport(null));
});
