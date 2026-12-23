// Nearby drivers: rider self-write of geohash/location/locationUpdatedAt on
// rider_locations. Run from repo root:
//   firebase emulators:exec --only firestore "node tools/firestore_rules_tests/rider_geohash.test.mjs"
import { readFileSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, setDoc, updateDoc, serverTimestamp, GeoPoint, Timestamp } from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const env = await initializeTestEnvironment({
  projectId: 'rules-spec-rider-geohash',
  firestore: { rules: readFileSync(resolve(here, '../../mnd_customer/firestore.rules'), 'utf8') },
});
let failed = 0;
async function check(name, p) {
  try { await p; console.log(`  PASS  ${name}`); }
  catch (e) { failed++; console.log(`  FAIL  ${name}\n        ${String(e).split('\n')[0]}`); }
}

await env.clearFirestore();
await env.withSecurityRulesDisabled(async (ctx) => {
  const db = ctx.firestore();
  for (const id of ['r1', 'r2']) {
    await setDoc(doc(db, 'riders', id), { uid: id, role: 'rider', status: 'approved', vehicleType: 'bike' });
    await setDoc(doc(db, 'rider_locations', id), {
      riderId: id, latitude: 6.9, longitude: 79.86, location: new GeoPoint(6.9, 79.86), online: true, vehicleType: 'bike',
    });
  }
  await setDoc(doc(db, 'riders', 'pend'), { uid: 'pend', role: 'rider', status: 'pending' });
});
const as = (uid) => env.authenticatedContext(uid).firestore();
const pub = (extra) => ({
  riderId: 'r1', latitude: 6.91, longitude: 79.85, location: new GeoPoint(6.91, 79.85),
  locationUpdatedAt: serverTimestamp(), ...extra,
});
const set = (uid, id, data) => setDoc(doc(as(uid), 'rider_locations', id), data, { merge: true });

await check('rider publishes own geohash + location (merge, 1.0.13)', assertSucceeds(set('r1', 'r1', pub({ geohash: 'tc3xqkz8b' }))));
await check('old rider build without geohash still publishes', assertSucceeds(set('r1', 'r1', pub({}))));
await check('presence online toggle still works', assertSucceeds(updateDoc(doc(as('r1'), 'rider_locations', 'r1'), { online: false, locationUpdatedAt: serverTimestamp() })));
await check('rider cannot write another rider\'s geohash', assertFails(set('r1', 'r2', pub({ riderId: 'r2', geohash: 'tc3xqkz8b' }))));
await check('pending rider cannot publish', assertFails(set('pend', 'pend', pub({ riderId: 'pend', online: false, geohash: 'tc3xqkz8b' }))));
await check('invalid geohash chars rejected', assertFails(set('r1', 'r1', pub({ geohash: 'TC3-ail' }))));
await check('non-string geohash rejected', assertFails(set('r1', 'r1', pub({ geohash: 42 }))));
await check('too-long geohash rejected', assertFails(set('r1', 'r1', pub({ geohash: 'tc3xqkz8btc3x' }))));
await check('client-forged locationUpdatedAt rejected', assertFails(set('r1', 'r1', pub({ geohash: 'tc3xqkz8b', locationUpdatedAt: Timestamp.fromMillis(Date.now() + 3600e3) }))));
await check('1.0.13 heartbeat writes heartbeatAt only', assertSucceeds(updateDoc(doc(as('r1'), 'rider_locations', 'r1'), { heartbeatAt: serverTimestamp() })));
await check('going online with heartbeatAt (no GPS)', assertSucceeds(set('r1', 'r1', { online: true, heartbeatAt: serverTimestamp(), vehicleType: 'bike' })));
await check('client-forged heartbeatAt rejected', assertFails(updateDoc(doc(as('r1'), 'rider_locations', 'r1'), { heartbeatAt: Timestamp.fromMillis(Date.now() + 3600e3) })));
await check('other rider cannot write heartbeatAt', assertFails(updateDoc(doc(as('r1'), 'rider_locations', 'r2'), { heartbeatAt: serverTimestamp() })));
await check('heartbeat cannot smuggle geohash', assertFails(updateDoc(doc(as('r2'), 'rider_locations', 'r2'), { heartbeatAt: serverTimestamp(), geohash: 'tc3xqkz8b', latitude: 'x' })));
await check('customer cannot write rider location', assertFails(set('cust1', 'r1', pub({ geohash: 'tc3xqkz8b' }))));

await env.cleanup();
console.log(failed ? `\n${failed} FAILED` : '\nAll rider geohash rules tests passed');
process.exit(failed ? 1 : 0);
