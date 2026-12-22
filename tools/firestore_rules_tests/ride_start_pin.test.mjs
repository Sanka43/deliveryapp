// Start PIN rides and the unpaid-ride hold: a rider cannot start a PIN ride
// without the server, read the PIN, or take new jobs while a ride is unpaid.
// Run from repo root:
//   firebase emulators:exec --only firestore "node tools/firestore_rules_tests/ride_start_pin.test.mjs"
import { readFileSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, updateDoc, serverTimestamp } from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const env = await initializeTestEnvironment({
  projectId: 'rules-spec-start-pin',
  firestore: { rules: readFileSync(resolve(here, '../../mnd_customer/firestore.rules'), 'utf8') },
});
let failed = 0;
async function check(name, p) {
  try { await p; console.log(`  PASS  ${name}`); }
  catch (e) { failed++; console.log(`  FAIL  ${name}\n        ${String(e).split('\n')[0]}`); }
}

const rider = (uid, extra) => ({
  uid, role: 'rider', status: 'approved', online: true, vehicleType: 'bike', phone: '+94771111111', ...extra,
});
const open = {
  customerId: 'cust1', vehicleType: 'bike', distanceKm: 4, estimatedFareLkr: 300,
  pickup: { lat: 6.9, lng: 79.8, label: 'A' }, dropoff: { lat: 6.9, lng: 79.9, label: 'B' },
  status: 'searching', openForRiders: true, paymentMethod: 'cash', paymentStatus: 'pending',
  startPinRequired: true,
};
const mine = { ...open, status: 'arrived', openForRiders: false, riderId: 'free', assignedRiderId: 'free' };
const order = {
  customerId: 'cust1', vendorId: 'v', storeName: 'S', subtotal: 100, discount: 0, deliveryFee: 50, total: 150,
  items: [{ name: 'x', qty: 1 }], paymentMethod: 'cod', status: 'ready', openForRiders: true, fulfillmentMode: 'delivery',
};

await env.clearFirestore();
await env.withSecurityRulesDisabled(async (ctx) => {
  const db = ctx.firestore();
  await setDoc(doc(db, 'customers', 'cust1'), { role: 'customer' });
  await setDoc(doc(db, 'customers', 'cust2'), { role: 'customer' });
  await setDoc(doc(db, 'riders', 'free'), rider('free', { unpaidTripIds: [] }));
  await setDoc(doc(db, 'riders', 'held'), rider('held', { unpaidTripIds: ['t0'] }));
  for (const id of ['open1', 'open2']) await setDoc(doc(db, 'trips', id), open);
  for (const id of ['order1', 'order2']) await setDoc(doc(db, 'orders', id), order);
  await setDoc(doc(db, 'trips', 'pin'), mine);
  await setDoc(doc(db, 'trips', 'pin', 'start_pin', 'code'), { code: '4821' });
  await setDoc(doc(db, 'trips', 'noPin'), { ...mine, startPinRequired: false });
  const { startPinRequired, ...old } = mine;
  await setDoc(doc(db, 'trips', 'old'), old);
});
const as = (uid) => env.authenticatedContext(uid).firestore();
const free = as('free'), held = as('held');
const start = (id) => updateDoc(doc(free, 'trips', id), {
  status: 'in_progress', startedAt: serverTimestamp(), updatedAt: serverTimestamp(),
});
const claim = (uid, path, status) => updateDoc(doc(as(uid), ...path), {
  assignedRiderId: uid, riderId: uid, openForRiders: false, status,
  riderAcceptedAt: serverTimestamp(),
});

await check('rider CANNOT start a PIN ride directly', assertFails(start('pin')));
await check('rider CANNOT switch the PIN off', assertFails(updateDoc(doc(free, 'trips', 'pin'), { startPinRequired: false })));
await check('rider CANNOT switch the PIN off while starting', assertFails(updateDoc(doc(free, 'trips', 'pin'), {
  startPinRequired: false, status: 'in_progress', startedAt: serverTimestamp(), updatedAt: serverTimestamp(),
})));
await check('rider CANNOT read the Start PIN', assertFails(getDoc(doc(free, 'trips', 'pin', 'start_pin', 'code'))));
await check('another customer CANNOT read the Start PIN', assertFails(getDoc(doc(as('cust2'), 'trips', 'pin', 'start_pin', 'code'))));
await check('customer CAN read their Start PIN', assertSucceeds(getDoc(doc(as('cust1'), 'trips', 'pin', 'start_pin', 'code'))));
await check('customer CANNOT change their Start PIN', assertFails(updateDoc(doc(as('cust1'), 'trips', 'pin', 'start_pin', 'code'), { attempts: 0 })));
await check('older ride without a PIN CAN start', assertSucceeds(start('old')));
await check('ride booked without a PIN CAN start', assertSucceeds(start('noPin')));
await check('rider with an unpaid ride CANNOT claim a ride', assertFails(claim('held', ['trips', 'open1'], 'accepted')));
await check('rider with an unpaid ride CANNOT claim a delivery', assertFails(claim('held', ['orders', 'order1'], 'out_for_delivery')));
await check('free rider CAN claim a ride', assertSucceeds(claim('free', ['trips', 'open2'], 'accepted')));
await check('free rider CAN claim a delivery', assertSucceeds(claim('free', ['orders', 'order2'], 'out_for_delivery')));
await check('rider CANNOT clear their own hold', assertFails(updateDoc(doc(held, 'riders', 'held'), { unpaidTripIds: [] })));

await env.cleanup();
process.exit(failed ? 1 : 0);
