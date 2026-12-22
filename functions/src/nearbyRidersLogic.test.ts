import assert from "node:assert/strict";
import {test} from "node:test";
import {haversineKm} from "./deliveryFee";
import {
  FUZZ_BUCKET_MS, FUZZ_MAX_M, FUZZ_MIN_M, NEARBY_RATE_LIMIT, NEARBY_RATE_WINDOW_MS,
  RiderPoint, checkRateLimit, fuzzPoint, latitudeBand, selectNearbyRiders,
} from "./nearbyRidersLogic";

const P = {lat: 6.9271, lng: 79.8612};
const NOW = 1_700_000_000_000;
// metres north/east of pickup
const at = (id: string, north: number, east: number, vehicleType = "bike"): RiderPoint => ({
  riderId: id,
  latitude: P.lat + north / 111_320,
  longitude: P.lng + east / (111_320 * Math.cos((P.lat * Math.PI) / 180)),
  vehicleType,
});

test("fuzz moves 100–200 m (plus rounding) and is rounded to 4 decimals", () => {
  for (let i = 0; i < 300; i++) {
    const f = fuzzPoint(P.lat, P.lng, `r${i}`, NOW + i * FUZZ_BUCKET_MS, "salt");
    const m = haversineKm(P.lat, P.lng, f.lat, f.lng) * 1000;
    assert.ok(m >= FUZZ_MIN_M - 10 && m <= FUZZ_MAX_M + 10, `distance ${m}`);
    assert.equal(f.lat, Math.round(f.lat * 1e4) / 1e4);
    assert.equal(f.lng, Math.round(f.lng * 1e4) / 1e4);
  }
});

test("fuzz is stable within a bucket (no averaging) and changes across buckets/salts", () => {
  const a = fuzzPoint(P.lat, P.lng, "r1", NOW, "s");
  assert.deepEqual(fuzzPoint(P.lat, P.lng, "r1", NOW + 1000, "s"), a);
  assert.notDeepEqual(fuzzPoint(P.lat, P.lng, "r1", NOW + FUZZ_BUCKET_MS, "s"), a);
  assert.notDeepEqual(fuzzPoint(P.lat, P.lng, "r1", NOW, "other"), a);
});

test("3 km radius, vehicle filter, and only vehicleType + fuzzed lat/lng returned", () => {
  const riders = [
    at("in1", 500, 0), at("in2", 0, 2900, "car"), at("edge", 3100, 0), at("far", 0, 8000),
    at("bad", 100, 0, "truck"), at("in1", 500, 0),
  ];
  const all = selectNearbyRiders({riders, pickupLat: P.lat, pickupLng: P.lng, nowMs: NOW, salt: "s"});
  assert.equal(all.length, 2);
  for (const r of all) {
    assert.deepEqual(Object.keys(r).sort(), ["lat", "lng", "vehicleType"]);
    assert.ok(!/in1|in2/.test(JSON.stringify(r)));
  }
  const cars = selectNearbyRiders({riders, pickupLat: P.lat, pickupLng: P.lng, vehicleType: "car", nowMs: NOW, salt: "s"});
  assert.deepEqual(cars.map((r) => r.vehicleType), ["car"]);
  const many = Array.from({length: 50}, (_, i) => at(`m${i}`, i * 10, 0));
  assert.equal(selectNearbyRiders({riders: many, pickupLat: P.lat, pickupLng: P.lng, nowMs: NOW, salt: "s"}).length, 20);
  const b = latitudeBand(P.lat);
  assert.ok(b.min < P.lat - 0.027 && b.max > riders[2].latitude);
});

test("rate limit: N per window, then blocked, then resets", () => {
  let s = checkRateLimit(null, NOW);
  for (let i = 1; i < NEARBY_RATE_LIMIT; i++) {
    assert.ok(s.allowed);
    s = checkRateLimit(s.next, NOW + i);
  }
  assert.ok(s.allowed);
  assert.equal(s.next.count, NEARBY_RATE_LIMIT);
  const blocked = checkRateLimit(s.next, NOW + 5000);
  assert.equal(blocked.allowed, false);
  assert.equal(blocked.retryAfterMs, NEARBY_RATE_WINDOW_MS - 5000);
  const reset = checkRateLimit(s.next, NOW + NEARBY_RATE_WINDOW_MS);
  assert.deepEqual(reset, {allowed: true, next: {windowStartMs: NOW + NEARBY_RATE_WINDOW_MS, count: 1}, retryAfterMs: 0});
  assert.ok(checkRateLimit(s.next, NOW - 1).allowed); // clock skew resets
});
