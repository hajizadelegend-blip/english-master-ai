const test = require("node:test");
const assert = require("node:assert/strict");
const { parseLegacyProgressImport } = require("../lib/legacy_migration");

test("accepts bounded legacy progress values", () => {
  assert.deepEqual(parseLegacyProgressImport({ xp: 250, completedActivityCount: 20, hearts: 3, gems: 45 }), {
    xp: 250, completedActivityCount: 20, hearts: 3, gems: 45,
  });
});
test("rejects malformed and out-of-range legacy values", () => {
  assert.throws(() => parseLegacyProgressImport({ xp: 5001, completedActivityCount: 0, hearts: 5, gems: 0 }));
  assert.throws(() => parseLegacyProgressImport({ xp: 0, completedActivityCount: -1, hearts: 5, gems: 0 }));
  assert.throws(() => parseLegacyProgressImport(null));
});
