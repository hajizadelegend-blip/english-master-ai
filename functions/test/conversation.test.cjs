const test = require("node:test");
const assert = require("node:assert/strict");
const { parseConversationSubmission } = require("../lib/conversation");

test("accepts a complete supported role-play", () => {
  assert.deepEqual(
    parseConversationSubmission({ scenario: "hotel", replies: ["Yes, I booked.", "My name is Sam.", "A single room, please."] }),
    { scenario: "hotel", replies: ["Yes, I booked.", "My name is Sam.", "A single room, please."] },
  );
});

test("rejects unknown scenarios and incomplete or oversized replies", () => {
  assert.throws(() => parseConversationSubmission({ scenario: "bar", replies: ["a", "b", "c"] }),
    (error) => error.code === "invalid-argument");
  assert.throws(() => parseConversationSubmission({ scenario: "cafe", replies: ["a", "b"] }),
    (error) => error.code === "invalid-argument");
  assert.throws(() => parseConversationSubmission({ scenario: "airport", replies: ["a", " ", "c"] }),
    (error) => error.code === "invalid-argument");
  assert.throws(() => parseConversationSubmission({ scenario: "hotel", replies: ["a".repeat(301), "b", "c"] }),
    (error) => error.code === "invalid-argument");
});
