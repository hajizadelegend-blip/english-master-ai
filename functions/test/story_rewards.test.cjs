const test = require("node:test");
const assert = require("node:assert/strict");
const { gradeStorySubmission } = require("../lib/story_rewards");

test("grades the three published stories against server-owned answer keys", () => {
  assert.deepEqual(gradeStorySubmission({ storyId: "bookshop", answers: [0, 1, 0] }), { storyId: "bookshop", score: 3, passed: true });
  assert.equal(gradeStorySubmission({ storyId: "airport", answers: [0, 2, 0] }).passed, true);
});
test("rejects unknown stories and malformed answer arrays", () => {
  assert.throws(() => gradeStorySubmission({ storyId: "unknown", answers: [0, 0, 0] }));
  assert.throws(() => gradeStorySubmission({ storyId: "cafe", answers: [0, 1] }));
  assert.throws(() => gradeStorySubmission({ storyId: "cafe", answers: [0, 1, 9] }));
});
