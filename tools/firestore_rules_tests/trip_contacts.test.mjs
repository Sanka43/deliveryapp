// Ride contacts (phones) and the rider/customer snapshots on trips.
// Run from repo root:
//   firebase emulators:exec --only firestore "node tools/firestore_rules_tests/trip_contacts.test.mjs"
import { readFileSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, updateDoc, deleteDoc, serverTimestamp } from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const env = await initializeTestEnvironment({
  projectId: 'rules-spec-trip-contacts',
  firestore: { rules: readFileSync(resolve(here, '../../mnd_customer/firestore.rules'), 'utf8') },
});
let failed = 0;
async function check(name, p) {
  try { await p; console.log(`  PASS  ${name}`); }
  catch (e) { failed++; console.log(`  FAIL  ${name}\n        ${String(e).split('\n')[0]}`); }
}

const rider = (uid) => ({ uid, role: 'rider', status: 'approved', online: true, vehicleType: 'bike', phone: '+94771111111', unpaidTripIds: [] });
const base = {
  customerId: 'cust1', vehicleType: 'bike', distanceKm: 4, estimatedFareLkr: 300,
  pickup: { lat: 6.9, lng: 79.8, label: 'A' }, dropoff: { lat: 6.9, lng: 79.9, label: 'B' },
  paymentMethod: 'cash', paymentStatus: 'pending', contactPhone: '+94770000000',
};
const active = { ...base, status: 'accepted', openForRiders: false, riderId: 'r1', assignedRiderId: 'r1',
  riderSnapshot: { name: 'Kamal', photoUrl: null, vehicleNumber: 'WP 1', vehicleType: 'bike', rating: null, acceptedAt: null },
  customerSnapshot: { name: 'Nimal' } };
const contacts = { riderName: 'Kamal', riderPhone: '+94771111111', customerName: 'Nimal', customerPhone: '+94770000000' };

await env.clearFirestore();
await env.withSecurityRulesDisabled(async (ctx) => {
  const db = ctx.firestore();
  await setDoc(doc(db, 'customers', 'cust1'), { role: 'customer' });
  for (const r of ['r1', 'r2']) await setDoc(doc(db, 'riders', r), rider(r));
  for (const [id, status] of [['acc', 'accepted'], ['arr', 'arrived'], ['inp', 'in_progress'], ['done', 'completed'], ['canc', 'cancelled']]) {
    await setDoc(doc(db, 'trips', id), { ...active, status });
    await setDoc(doc(db, 'trips', id, 'contacts', 'current'), contacts);
  }
  await setDoc(doc(db, 'trips', 'reopened'), { ...active, status: 'searching', openForRiders: true });
  await setDoc(doc(db, 'trips', 'reopened', 'contacts', 'current'), contacts);
  await setDoc(doc(db, 'trips', 'open'), { ...base, status: 'searching', openForRiders: true });
  await setDoc(doc(db, 'trips', 'open', 'contacts', 'current'), contacts);
});
const as = (uid) => env.authenticatedContext(uid).firestore();
const c = (db, id) => doc(db, 'trips', id, 'contacts', 'current');

for (const id of ['acc', 'arr', 'inp']) {
  await check(`customer CAN read contacts (${id})`, assertSucceeds(getDoc(c(as('cust1'), id))));
  await check(`assigned rider CAN read contacts (${id})`, assertSucceeds(getDoc(c(as('r1'), id))));
}
await check('another rider CANNOT read contacts', assertFails(getDoc(c(as('r2'), 'acc'))));
await check('another customer CANNOT read contacts', assertFails(getDoc(c(as('cust2'), 'acc'))));
await check('signed-out CANNOT read contacts', assertFails(getDoc(c(env.unauthenticatedContext().firestore(), 'acc'))));
await check('offer-viewing rider CANNOT read contacts of an open trip', assertFails(getDoc(c(as('r2'), 'open'))));
for (const id of ['done', 'canc']) {
  await check(`customer CANNOT read contacts after ${id}`, assertFails(getDoc(c(as('cust1'), id))));
  await check(`rider CANNOT read contacts after ${id}`, assertFails(getDoc(c(as('r1'), id))));
}
await check('customer CANNOT read contacts after the trip goes back to searching', assertFails(getDoc(c(as('cust1'), 'reopened'))));
await check('old rider CANNOT read contacts after the trip goes back to searching', assertFails(getDoc(c(as('r1'), 'reopened'))));
for (const uid of ['cust1', 'r1', 'r2']) {
  await check(`${uid} CANNOT create contacts`, assertFails(setDoc(c(as(uid), 'arr'), contacts)));
  await check(`${uid} CANNOT update contacts`, assertFails(updateDoc(c(as(uid), 'acc'), { riderPhone: '+94' })));
  await check(`${uid} CANNOT delete contacts`, assertFails(deleteDoc(c(as(uid), 'acc'))));
}
await check('customer CANNOT write riderSnapshot', assertFails(updateDoc(doc(as('cust1'), 'trips', 'acc'), { 'riderSnapshot.name': 'X' })));
await check('rider CANNOT write riderSnapshot', assertFails(updateDoc(doc(as('r1'), 'trips', 'acc'), { 'riderSnapshot.rating': 5 })));
await check('rider CANNOT write customerSnapshot', assertFails(updateDoc(doc(as('r1'), 'trips', 'acc'), { customerSnapshot: { name: 'X' } })));
await check('rider CANNOT add a snapshot while claiming', assertFails(updateDoc(doc(as('r2'), 'trips', 'open'), {
  assignedRiderId: 'r2', riderId: 'r2', openForRiders: false, status: 'accepted', riderAcceptedAt: serverTimestamp(),
  riderSnapshot: { name: 'X' },
})));
// Backward compatibility: the old claim, rider progress and contactPhone reads still work.
await check('assigned rider CAN still read trip contactPhone', assertSucceeds(getDoc(doc(as('r1'), 'trips', 'acc'))));
await check('rider CAN still mark arrived', assertSucceeds(updateDoc(doc(as('r1'), 'trips', 'acc'), { status: 'arrived', arrivedAt: serverTimestamp(), updatedAt: serverTimestamp() })));
await check('old claim write CAN still claim', assertSucceeds(updateDoc(doc(as('r2'), 'trips', 'open'), {
  assignedRiderId: 'r2', riderId: 'r2', openForRiders: false, status: 'accepted', riderAcceptedAt: serverTimestamp(), updatedAt: serverTimestamp(),
})));

await env.cleanup();
process.exit(failed ? 1 : 0);
