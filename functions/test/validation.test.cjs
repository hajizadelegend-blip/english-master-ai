const test = require("node:test");
const assert = require("node:assert/strict");
const { parseDay, parseActivityId, normalizeCompletedActivities } = require("../lib/validation");

test("accepts only integer days from 1 through 28", () => {
  assert.equal(parseDay(1), 1);
  assert.equal(parseDay(28), 28);
  for (const value of [0, 29, -1, 1.5, "1", null, undefined, NaN]) {
    assert.throws(() => parseDay(value), (error) => error.code === "invalid-argument");
  }
});

test("accepts only the six supported activity identifiers", () => {
  for (const id of ["vocabulary", "grammar", "listening", "writing", "reading", "speaking"]) {
    assert.equal(parseActivityId(id), id);
  }
  for (const value of ["", "Vocabulary", "admin", null, 4, {}, undefined]) {
    assert.throws(() => parseActivityId(value), (error) => error.code === "invalid-argument");
  }
});

test("normalizes stored activity data to unique allow-listed identifiers", () => {
  assert.deepEqual(
    normalizeCompletedActivities([
      "writing", "admin", "grammar", "writing", 42, null, "Speaking", "vocabulary",
    ]),
    ["grammar", "vocabulary", "writing"],
  );
  assert.deepEqual(normalizeCompletedActivities(null), []);
  assert.deepEqual(normalizeCompletedActivities("grammar"), []);
});
