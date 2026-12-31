const test = require("node:test");
const assert = require("node:assert/strict");
const { buyHeart, canSpendHeart, normalizeWallet, HEART_GEM_COST } = require("../lib/wallet");

test("normalizes missing and invalid wallet fields safely", () => {
  assert.deepEqual(normalizeWallet(undefined), { hearts: 5, gems: 0 });
  assert.deepEqual(normalizeWallet({ hearts: 99, gems: -4 }), { hearts: 5, gems: 0 });
  assert.deepEqual(normalizeWallet({ hearts: 2.5, gems: 10.2 }), { hearts: 5, gems: 0 });
});

test("heart spending is unavailable at zero", () => {
  assert.equal(canSpendHeart({ hearts: 0, gems: 500 }), false);
  assert.equal(canSpendHeart({ hearts: 1, gems: 0 }), true);
});

test("buying a heart atomically exchanges 20 gems below the heart cap", () => {
  assert.deepEqual(buyHeart({ hearts: 2, gems: HEART_GEM_COST }), { hearts: 3, gems: 0 });
  assert.equal(buyHeart({ hearts: 5, gems: 100 }), null);
  assert.equal(buyHeart({ hearts: 2, gems: 19 }), null);
});
