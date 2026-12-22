import assert from "node:assert/strict";
import {test} from "node:test";
import {distanceBetween} from "geofire-common";
import {
  DriverCandidate, NEARBY_DRIVERS_MAX, NEARBY_DRIVERS_STALE_MS,
  jitter, parseNearbyDriversInput, selectNearbyDrivers,
} from "./nearbyDriversLogic";

const C = {lat: 6.9271, lng: 79.8612};
const NOW = 1_700_000_000_000;
const north = (m: number, ageMs = 0): DriverCandidate =>
  ({lat: C.lat + m / 111_320, lng: C.lng, updatedAtMs: NOW - ageMs});

test("distance cutoff at 5 km", () => {
  const r = selectNearbyDrivers([north(4900), north(5100), north(20_000)], C, NOW);
  assert.equal(r.count, 1);
});

test("stale or missing locationUpdatedAt is dropped", () => {
  const r = selectNearbyDrivers([
    north(100, NEARBY_DRIVERS_STALE_MS), north(100, NEARBY_DRIVERS_STALE_MS + 1),
    {...north(100), updatedAtMs: null},
  ], C, NOW);
  assert.equal(r.count, 1);
});

test("cap at 20, closest kept", () => {
  const many = Array.from({length: 50}, (_, i) => north(i * 50));
  const r = selectNearbyDrivers(many, C, NOW);
  assert.equal(r.count, NEARBY_DRIVERS_MAX);
  assert.equal(r.drivers.length, NEARBY_DRIVERS_MAX);
  for (const d of r.drivers) assert.ok(distanceBetween([d.lat, d.lng], [C.lat, C.lng]) < 1.3);
});

test("no PII: only lat/lng per driver", () => {
  const withPii = {...north(300), uid: "u1", name: "Kamal", phone: "0771234567"} as DriverCandidate;
  const r = selectNearbyDrivers([withPii], C, NOW);
  assert.deepEqual(Object.keys(r), ["count", "drivers"]);
  assert.deepEqual(Object.keys(r.drivers[0]).sort(), ["lat", "lng"]);
  assert.ok(!/u1|Kamal|0771234567/.test(JSON.stringify(r)));
});

test("jitter is 100–200 m and rounded", () => {
  for (let i = 0; i < 500; i++) {
    const j = jitter(C.lat, C.lng);
    const m = distanceBetween([j.lat, j.lng], [C.lat, C.lng]) * 1000;
    assert.ok(m >= 90 && m <= 210, String(m));
    assert.equal(j.lat, Math.round(j.lat * 1e4) / 1e4);
  }
});

test("input validation", () => {
  assert.deepEqual(parseNearbyDriversInput({lat: 6.9, lng: 79.8, vehicleType: " Car "}),
    {lat: 6.9, lng: 79.8, vehicleType: "car"});
  for (const bad of [null, {}, {lat: "6", lng: 79, vehicleType: "car"},
    {lat: 91, lng: 79, vehicleType: "car"}, {lat: 6, lng: 79, vehicleType: "truck"},
    {lat: NaN, lng: 79, vehicleType: "bike"}]) {
    assert.equal(parseNearbyDriversInput(bad), null);
  }
});
