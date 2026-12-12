import assert from "node:assert/strict";
import {describe, it} from "node:test";
import {
  computeOrderMoney,
  diffFields,
  parseFeeUpdate,
  parseLkr,
  parseOrderPatch,
  requireReason,
} from "./adminOrdersLogic";
import {assertOrderCanBeMarkedDelivered} from "./orderDelivery";

const bad = (fn: () => unknown) =>
  assert.throws(fn, (e: {code?: string}) => e.code === "invalid-argument" || e.code === "failed-precondition");

describe("parseLkr", () => {
  it("accepts numbers and numeric strings", () => {
    assert.equal(parseLkr(100, "x"), 100);
    assert.equal(parseLkr(" 250 ", "x"), 250);
    assert.equal(parseLkr(0, "x"), 0);
  });
  it("rejects blank, null, NaN, negative, fractional, huge", () => {
    for (const v of ["", "  ", null, undefined, NaN, Infinity, -1, 1.5, "abc", 1e9, {}]) {
      bad(() => parseLkr(v, "x"));
    }
  });
});

describe("parseOrderPatch", () => {
  it("whitelists fields", () => {
    bad(() => parseOrderPatch({paymentStatus: "paid"}));
    bad(() => parseOrderPatch({deletedAt: 1}));
    bad(() => parseOrderPatch({}));
    bad(() => parseOrderPatch(null));
  });
  it("rejects blank money and unknown status", () => {
    bad(() => parseOrderPatch({total: ""}));
    bad(() => parseOrderPatch({subtotal: null}));
    bad(() => parseOrderPatch({status: "teleported"}));
  });
  it("parses valid patch; riderId null unassigns", () => {
    const p = parseOrderPatch({status: "Ready", riderId: null, discount: "10"});
    assert.equal(p.status, "ready");
    assert.equal(p.riderId, null);
    assert.equal(p.money.discount, 10);
    bad(() => parseOrderPatch({riderId: "  "}));
    bad(() => parseOrderPatch({riderId: "a/b"}));
  });
});

describe("computeOrderMoney", () => {
  const stored = {subtotal: 1000, discount: 0, deliveryFee: 200, total: 1250};
  it("shifts stored total by the change, keeping hidden fees", () => {
    const r = computeOrderMoney(stored, {discount: 100}, false);
    assert.equal(r.next.total, 1150);
    assert.equal(r.totalOverridden, false);
  });
  it("leaves total alone when base fields untouched", () => {
    const r = computeOrderMoney(stored, {orderCommissionLkr: 50}, false);
    assert.equal(r.next.total, undefined);
  });
  it("rejects discount > subtotal and manual total without override", () => {
    bad(() => computeOrderMoney(stored, {discount: 2000}, false));
    bad(() => computeOrderMoney(stored, {total: 5}, false));
  });
  it("allows audited total override", () => {
    const r = computeOrderMoney(stored, {total: 900}, true);
    assert.equal(r.next.total, 900);
    assert.equal(r.totalOverridden, true);
  });
  it("never goes below zero", () => {
    const r = computeOrderMoney({subtotal: 100, discount: 0, deliveryFee: 0, total: 100}, {subtotal: 0}, false);
    assert.equal(r.next.total, 0);
  });
});

describe("parseFeeUpdate", () => {
  it("rejects blank/invalid/out of range instead of coercing to 0", () => {
    bad(() => parseFeeUpdate({serviceChargePercent: ""}));
    bad(() => parseFeeUpdate({serviceChargePercent: "abc"}));
    bad(() => parseFeeUpdate({serviceChargePercent: 101}));
    bad(() => parseFeeUpdate({ipgFeePercent: -1}));
    bad(() => parseFeeUpdate({minDeliveryFeeLkr: 0}));
    bad(() => parseFeeUpdate({pricePerKmLkr: null}));
    bad(() => parseFeeUpdate({bogus: 1}));
    bad(() => parseFeeUpdate({}));
  });
  it("accepts valid values", () => {
    const f = parseFeeUpdate({serviceChargePercent: "5.5", minDeliveryFeeLkr: 150, emergencyFeeLkr: 0});
    assert.deepEqual(f, {serviceChargePercent: 5.5, minDeliveryFeeLkr: 150, emergencyFeeLkr: 0});
  });
  it("accepts a fixed or percent rider commission and nothing else", () => {
    const fees = {
      rideCommissionType: "percent",
      rideCommissionPercent: "12.5",
      orderRiderCommissionType: "fixed",
      orderRiderCommissionLkr: 20,
      maxRiderBrumOwedLkr: 1000,
      maxRiderShopOwedLkr: 7000,
    };
    assert.deepEqual(parseFeeUpdate(fees), {...fees, rideCommissionPercent: 12.5});
    bad(() => parseFeeUpdate({rideCommissionType: "Percent"}));
    bad(() => parseFeeUpdate({orderRiderCommissionType: ""}));
    bad(() => parseFeeUpdate({rideCommissionPercent: 100.1}));
    bad(() => parseFeeUpdate({rideCommissionLkr: "10%"}));
  });
});

describe("misc", () => {
  it("diffFields reports only changes", () => {
    const d = diffFields({a: 1, b: 2}, {a: 1, b: 3});
    assert.deepEqual(d, {before: {b: 2}, after: {b: 3}});
  });
  it("requireReason enforces min length", () => {
    bad(() => requireReason(" a "));
    assert.equal(requireReason("typo fix"), "typo fix");
  });
  it("delivered guard mirrors markOrderDelivered", () => {
    bad(() => assertOrderCanBeMarkedDelivered({status: "ready"}));
    bad(() => assertOrderCanBeMarkedDelivered({status: "picked_up", deliveryFeeMode: "actual_trip"}));
    bad(() => assertOrderCanBeMarkedDelivered({status: "on_the_way", isGuestCustomer: true}));
    assertOrderCanBeMarkedDelivered({status: "on_the_way"});
    assertOrderCanBeMarkedDelivered({status: "picked_up", isGuestCustomer: true, guestConfirmation: {confirmed: true}});
  });
});
