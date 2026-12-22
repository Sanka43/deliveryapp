import {test} from "node:test";
import assert from "node:assert/strict";
import {buildRiderPush, readPushSchema, RIDE_OFFER_TTL_MS} from "./riderPushLogic";

const base = {
  token: "tok",
  type: "ride_request",
  title: "New Ride Request",
  body: "Pickup: Kandy · Rs. 450",
  tripId: "t1",
  expiresAtMs: 1_700_000_030_000,
  pickupLabel: "Kandy",
  fareLkr: 450.4,
};

test("pushSchema 2 ride offer is data-only, high priority, 30s ttl", () => {
  const m = buildRiderPush({...base, pushSchema: 2});
  assert.equal(m.notification, undefined);
  assert.equal(m.apns, undefined);
  assert.deepEqual(m.android, {priority: "high", ttl: RIDE_OFFER_TTL_MS});
  assert.equal(RIDE_OFFER_TTL_MS, 30_000);
  assert.equal(m.data.rideId, "t1");
  assert.equal(m.data.expiresAt, "1700000030000");
  assert.equal(m.data.fareLkr, "450");
  assert.equal(m.data.pickupLabel, "Kandy");
});

test("every data value is a string", () => {
  for (const s of [undefined, 1, 2, 3]) {
    const m = buildRiderPush({...base, pushSchema: s});
    for (const v of Object.values(m.data)) assert.equal(typeof v, "string");
  }
});

test("missing or old pushSchema falls back to notification block", () => {
  for (const s of [undefined, null, 1, 0, "2", 1.5, -3]) {
    const m = buildRiderPush({...base, pushSchema: s});
    assert.deepEqual(m.notification, {title: base.title, body: base.body}, String(s));
    assert.equal(m.android.ttl, undefined);
    assert.ok(m.apns);
  }
});

test("delivery offers are data-only too on schema 2", () => {
  const m = buildRiderPush({
    token: "t", pushSchema: 2, type: "delivery_request", title: "a", body: "b", orderId: "o1",
  });
  assert.equal(m.notification, undefined);
  assert.equal(m.data.orderId, "o1");
  assert.equal(m.android.ttl, undefined);
});

test("non-offer types keep the notification block even on schema 2", () => {
  const m = buildRiderPush({token: "t", pushSchema: 2, type: "ride_update", title: "a", body: "b"});
  assert.ok(m.notification);
  assert.equal(m.android.ttl, undefined);
});

test("readPushSchema", () => {
  assert.equal(readPushSchema(3), 3);
  assert.equal(readPushSchema("2"), 1);
  assert.equal(readPushSchema(undefined), 1);
});
