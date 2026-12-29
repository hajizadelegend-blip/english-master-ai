const test = require("node:test");
const assert = require("node:assert/strict");
const { parseMistakeSubmission } = require("../lib/mistakes");

test("accepts a valid bounded mistake", () => {
  assert.deepEqual(parseMistakeSubmission({
    skill: "grammar", day: 2, activityId: "grammar",
    prompt: "Choose the correct verb.", selectedAnswer: "He go",
    correctAnswer: "He goes",
  }), {
    skill: "grammar", day: 2, activityId: "grammar",
    prompt: "Choose the correct verb.", selectedAnswer: "He go",
    correctAnswer: "He goes",
  });
});
test("rejects unknown skill, mismatched activity, invalid day and oversized text", () => {
  const base = { skill: "grammar", day: 2, activityId: "grammar", prompt: "Question", selectedAnswer: "A", correctAnswer: "B" };
  assert.throws(() => parseMistakeSubmission({ ...base, skill: "admin" }));
  assert.throws(() => parseMistakeSubmission({ ...base, activityId: "reading" }));
  assert.throws(() => parseMistakeSubmission({ ...base, day: 29 }));
  assert.throws(() => parseMistakeSubmission({ ...base, prompt: "x".repeat(301) }));
  assert.throws(() => parseMistakeSubmission(null));
});
