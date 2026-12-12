import assert from "node:assert/strict";
import {describe, it} from "node:test";
import {
  buildRiderFee,
  computeRiderFeeLkr,
  isPlanActive,
  readLockedRiderFee,
  resolveFeeRate,
  riderNeedingFeeLock,
} from "./riderFeeLogic";

describe("resolveFeeRate", () => {
  it("uses the percent when the admin picked percent", () => {
    assert.deepEqual(
      resolveFeeRate({type: "percent", fixedLkr: 50, percent: 10}),
      {type: "percent", value: 10},
    );
  });
  it("keeps the flat amount for configs saved before percentages", () => {
    assert.deepEqual(
      resolveFeeRate({type: undefined, fixedLkr: 50, percent: undefined}),
      {type: "fixed", value: 50},
    );
  });
  it("falls back to fixed when the percent is missing or out of range", () => {
    for (const percent of [undefined, null, "", "abc", -1, 101]) {
      assert.deepEqual(
        resolveFeeRate({type: "percent", fixedLkr: 50, percent}),
        {type: "fixed", value: 50},
      );
    }
  });
});

describe("computeRiderFeeLkr", () => {
  it("takes 10% of a Rs. 1,000 hire", () => {
    assert.equal(computeRiderFeeLkr({type: "percent", value: 10}, 1000), 100);
  });
  it("rounds to whole rupees", () => {
    assert.equal(computeRiderFeeLkr({type: "percent", value: 12.5}, 333), 42);
  });
  it("caps a flat fee at the hire and never goes negative", () => {
    assert.equal(computeRiderFeeLkr({type: "fixed", value: 50}, 1000), 50);
    assert.equal(computeRiderFeeLkr({type: "fixed", value: 400}, 350), 350);
    assert.equal(computeRiderFeeLkr({type: "fixed", value: 50}, 0), 0);
    assert.equal(computeRiderFeeLkr({type: "fixed", value: 50}, "junk"), 0);
    assert.equal(computeRiderFeeLkr({type: "fixed", value: -5}, 100), 0);
  });
});

describe("isPlanActive", () => {
  it("needs an active status and an expiry after the moment of accepting", () => {
    assert.equal(isPlanActive({status: "Active", expiresAtMs: 101}, 100), true);
    assert.equal(isPlanActive({status: "active", expiresAtMs: 100}, 100), false);
    assert.equal(isPlanActive({status: "expired", expiresAtMs: 101}, 100), false);
    assert.equal(isPlanActive({status: "active", expiresAtMs: null}, 100), false);
    assert.equal(isPlanActive(null, 100), false);
  });
});

describe("locking", () => {
  const rate = {type: "percent", value: 10} as const;

  it("charges subscribers nothing", () => {
    const fee = buildRiderFee({riderId: "r1", rate, hasActivePlan: true});
    assert.equal(fee.source, "subscription");
    assert.equal(computeRiderFeeLkr(fee, 1000), 0);
  });

  it("asks for a lock once, and again only for a different rider", () => {
    const job = {status: "accepted", riderId: "r1"};
    assert.equal(riderNeedingFeeLock(job), "r1");
    const locked = {
      ...job,
      riderFee: buildRiderFee({riderId: "r1", rate, hasActivePlan: false}),
    };
    assert.equal(riderNeedingFeeLock(locked), null);
    assert.equal(riderNeedingFeeLock({...locked, riderId: "r2"}), "r2");
  });

  it("ignores unassigned, finished and deleted jobs", () => {
    assert.equal(riderNeedingFeeLock({status: "searching", riderId: null}), null);
    assert.equal(riderNeedingFeeLock({status: "completed", riderId: "r1"}), null);
    assert.equal(riderNeedingFeeLock({status: "delivered", riderId: "r1"}), null);
    assert.equal(riderNeedingFeeLock(undefined), null);
  });

  it("does not trust a malformed or foreign lock", () => {
    const ok = {type: "percent", value: 10, source: "per_ride", riderId: "r1"};
    assert.deepEqual(readLockedRiderFee(ok, "r1"), ok);
    assert.equal(readLockedRiderFee(ok, "r2"), null);
    assert.equal(readLockedRiderFee({...ok, value: "10"}, "r1"), null);
    assert.equal(readLockedRiderFee({...ok, value: 500}, "r1"), null);
    assert.equal(readLockedRiderFee(null, "r1"), null);
  });
});
