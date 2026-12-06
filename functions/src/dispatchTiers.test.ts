import {test} from "node:test";
import assert from "node:assert/strict";
import {ridersForTier, DISPATCH_TIERS_KM} from "./dispatchTiers";

const riders = [
  {riderId: "c", distanceKm: 8},
  {riderId: "a", distanceKm: 1.2},
  {riderId: "b", distanceKm: 4},
];

test("tiers are 2, 5, 10 km", () => {
  assert.deepEqual([...DISPATCH_TIERS_KM], [2, 5, 10]);
});

test("each ring pushes only new riders, nearest first", () => {
  const notified = new Set<string>();
  const rings = DISPATCH_TIERS_KM.map((r) => {
    const b = ridersForTier(riders, r, notified);
    b.forEach((x) => notified.add(x.riderId));
    return b.map((x) => x.riderId);
  });
  assert.deepEqual(rings, [["a"], ["b"], ["c"]]);
});

test("rider exactly on the edge is included", () => {
  const b = ridersForTier([{riderId: "x", distanceKm: 2}], 2, new Set());
  assert.equal(b.length, 1);
});
