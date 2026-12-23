/* Run via: npm run test:emu  (needs the Firestore emulator). Not part of `npm test`. */
import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {getApps, initializeApp} from "firebase-admin/app";
import {getFirestore, Timestamp} from "firebase-admin/firestore";
import {geohashForLocation, distanceBetween} from "geofire-common";

function loadSalt() {
  if (process.env.NEARBY_FUZZ_SALT) return;
  try {
    const m = readFileSync(require("node:path").join(__dirname, "../../.env"), "utf8").match(/^NEARBY_FUZZ_SALT=(.*)$/m);
    if (m) process.env.NEARBY_FUZZ_SALT = m[1].trim().replace(/^["']|["']$/g, "");
  } catch { /* falls back below */ }
}

async function main() {
  process.env.MAPS_API_MOCK = "true";
  loadSalt();
  assert.ok(process.env.NEARBY_FUZZ_SALT, "NEARBY_FUZZ_SALT missing");
  if (!getApps().length) initializeApp({projectId: "demo-h3"});
  const db = getFirestore();
  const {nearbyDrivers} = await import("../nearbyDrivers");
  const C = {lat: 6.9271, lng: 79.8612}; // Colombo
  const now = Date.now();
  const ts = (agoMs: number) => Timestamp.fromMillis(now - agoMs);
  const put = (id: string, lat: number, lng: number, extra: object) =>
    db.doc(`rider_locations/${id}`).set({
      riderId: id, online: true, vehicleType: "bike", latitude: lat, longitude: lng,
      geohash: geohashForLocation([lat, lng]), name: "Secret Name", phone: "0771234567", ...extra,
    });
  let uidN = 0;
  const call = (data: object, uid = `cust${++uidN}`) =>
    (nearbyDrivers as any).run({data, auth: {uid}, rawRequest: {}});
  const results: [string, boolean][] = [];
  const check = async (name: string, fn: () => Promise<void>) => {
    try { await fn(); results.push([name, true]); console.log("PASS", name); }
    catch (e) { results.push([name, false]); console.log("FAIL", name, (e as Error).message); }
  };

  await put("in3km", C.lat + 0.027, C.lng, {locationUpdatedAt: ts(10e3)});          // ~3 km
  await put("out7km", C.lat + 0.063, C.lng, {locationUpdatedAt: ts(10e3)});         // ~7 km
  await put("stale", C.lat + 0.01, C.lng, {locationUpdatedAt: ts(120e3)});          // fix 2 min, no hb
  await put("hbFresh", C.lat - 0.01, C.lng, {locationUpdatedAt: ts(5 * 60e3), heartbeatAt: ts(20e3)});
  await put("hbOldFix", C.lat - 0.015, C.lng, {locationUpdatedAt: ts(11 * 60e3), heartbeatAt: ts(20e3)});
  await put("car1", C.lat + 0.005, C.lng, {vehicleType: "car", locationUpdatedAt: ts(10e3)});
  await put("offline", C.lat + 0.005, C.lng, {online: false, locationUpdatedAt: ts(10e3)});

  const near = (r: any, lat: number, lng: number) =>
    r.drivers.some((d: any) => distanceBetween([d.lat, d.lng], [lat, lng]) * 1000 <= 210);
  const bike = await call({...C, vehicleType: "bike"});
  console.log("bike response count:", bike.count);

  await check("5km in: rider at 3 km listed", async () => assert.ok(near(bike, C.lat + 0.027, C.lng)));
  await check("5km out: rider at 7 km not listed", async () => assert.ok(!near(bike, C.lat + 0.063, C.lng)));
  await check("old build, fix 10s, no heartbeatAt: listed", async () => assert.ok(near(bike, C.lat + 0.027, C.lng)));
  await check("stale fix 120s, no heartbeat: dropped", async () => assert.ok(!near(bike, C.lat + 0.01, C.lng)));
  await check("heartbeat fresh, fix 5 min: listed", async () => assert.ok(near(bike, C.lat - 0.01, C.lng)));
  await check("heartbeat fresh, fix 11 min: dropped", async () => assert.ok(!near(bike, C.lat - 0.015, C.lng)));
  await check("offline rider not listed", async () => assert.equal(bike.count, 2));
  await check("vehicleType filter: bike excludes car, car returns car only", async () => {
    const car = await call({...C, vehicleType: "car"});
    assert.equal(car.count, 1);
    assert.ok(near(car, C.lat + 0.005, C.lng));
  });
  await check("jitter 100-200 m from true point", async () => {
    for (const d of bike.drivers) {
      const m = Math.min(...[[C.lat + 0.027, C.lng], [C.lat - 0.01, C.lng]]
        .map((p) => distanceBetween([d.lat, d.lng], p as [number, number]) * 1000));
      assert.ok(m >= 99 && m <= 201, `offset ${m.toFixed(0)} m`);
    }
  });
  await check("same rider + same bucket = same offset across callers", async () => {
    const again = await call({...C, vehicleType: "bike"});
    const key = (r: any) => r.drivers.map((d: any) => `${d.lat},${d.lng}`).sort().join("|");
    assert.equal(key(again), key(bike));
  });
  await check("no ids / PII in response", async () => {
    assert.deepEqual(Object.keys(bike).sort(), ["count", "drivers"]);
    for (const d of bike.drivers) assert.deepEqual(Object.keys(d).sort(), ["lat", "lng"]);
    const s = JSON.stringify(bike);
    for (const bad of ["in3km", "hbFresh", "Secret", "0771234567", "riderId"]) assert.ok(!s.includes(bad), bad);
  });
  await check("rate limit: 6 ok, 7th = resource-exhausted", async () => {
    for (let i = 0; i < 6; i++) await call({...C, vehicleType: "bike"}, "spammer");
    await assert.rejects(call({...C, vehicleType: "bike"}, "spammer"),
      (e: any) => e.code === "resource-exhausted" && typeof e.details?.retryAfterMs === "number");
  });
  await check("unauthenticated rejected", async () => {
    await assert.rejects((nearbyDrivers as any).run({data: {...C, vehicleType: "bike"}, rawRequest: {}}),
      (e: any) => e.code === "unauthenticated");
  });
  await check("bad input rejected", async () => {
    await assert.rejects(call({lat: 999, lng: C.lng, vehicleType: "bike"}), (e: any) => e.code === "invalid-argument");
    await assert.rejects(call({...C, vehicleType: "truck"}), (e: any) => e.code === "invalid-argument");
  });
  const failed = results.filter((r) => !r[1]).length;
  console.log(failed ? `\n${failed} FAILED` : `\nnearbyDrivers emu: all ${results.length} passed`);
  process.exit(failed ? 1 : 0);
}
main().catch((e) => { console.error(e); process.exit(1); });
