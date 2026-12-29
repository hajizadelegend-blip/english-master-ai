const test = require("node:test");
const assert = require("node:assert/strict");
const { getAssessmentQuestions, gradeDailyAssessment } = require("../lib/assessment");

test("returns public questions without exposing answer keys", () => {
  const questions = getAssessmentQuestions(1);
  assert.equal(questions.length, 6);
  assert.equal(questions.reduce((sum, question) => sum + question.points, 0), 100);
  for (const question of questions) {
    assert.equal(Object.hasOwn(question, "correctIndex"), false);
    assert.ok(Array.isArray(question.options));
  }
});

test("grades correct and incorrect selections on the server bank", () => {
  const questions = getAssessmentQuestions(1);
  const allCorrect = Object.fromEntries(questions.map((question, index) => [
    question.id, [1, 0, 1, 1, 0, 2][index],
  ]));
  assert.deepEqual(gradeDailyAssessment(1, allCorrect), { score: 100, passed: true });

  const belowPass = { ...allCorrect, "d1-grammar": 0, "d1-vocabulary": 1 };
  assert.deepEqual(gradeDailyAssessment(1, belowPass), { score: 70, passed: true });

  const fail = { ...belowPass, "d1-listening": 0 };
  assert.deepEqual(gradeDailyAssessment(1, fail), { score: 55, passed: false });
});

test("rejects missing, extra and invalid answers", () => {
  assert.throws(() => gradeDailyAssessment(1, null), (error) => error.code === "invalid-argument");
  assert.throws(() => gradeDailyAssessment(1, { "d1-grammar": 1 }), (error) => error.code === "invalid-argument");
  const valid = Object.fromEntries(getAssessmentQuestions(1).map((q) => [q.id, 0]));
  assert.throws(() => gradeDailyAssessment(1, { ...valid, forged: 1 }), (error) => error.code === "invalid-argument");
  assert.throws(() => gradeDailyAssessment(1, { ...valid, "d1-grammar": 99 }), (error) => error.code === "invalid-argument");
});

test("rejects days that are not yet in the trusted bank", () => {
  assert.throws(() => getAssessmentQuestions(29), (error) => error.code === "failed-precondition");
  assert.throws(() => gradeDailyAssessment(29, {}), (error) => error.code === "failed-precondition");
});
test("every currently supported day has six unique questions totaling 100 points", () => {
  for (let day = 1; day <= 28; day++) {
    const questions = getAssessmentQuestions(day);
    assert.equal(questions.length, 6, `day ${day} question count`);
    assert.equal(new Set(questions.map((question) => question.id)).size, 6);
    assert.deepEqual(
      questions.map((question) => question.category),
      ["Grammar", "Vocabulary", "Listening", "Reading", "Speaking", "Writing"],
    );
    assert.equal(questions.reduce((sum, question) => sum + question.points, 0), 100);
    for (const question of questions) {
      assert.ok(question.options.length >= 2);
      assert.ok(question.options.every((option) => typeof option === "string" && option.length > 0));
    }
  }
});
