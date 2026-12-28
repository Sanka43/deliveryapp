/**
 * Local emulator only: seeds a test customer + approved rider, then (with
 * --flow) runs one ride end to end through the real callables and rules:
 * quote -> confirmCashRide -> rider claim (client write, rules apply) ->
 * onTripContactsSync -> arrived -> startRideTrip -> completeCashOrRideTrip.
 *
 *   node tools/seed_firestore/emu_ride_e2e.mjs          # seed only
 *   node tools/seed_firestore/emu_ride_e2e.mjs --flow   # seed + run the ride
 *
 * Refuses to run unless it is pointed at localhost emulators.
 */
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, GeoPoint, getFirestore } from 'firebase-admin/firestore';

const PROJECT_ID = 'mnd-masterndelivery';
const HOST = '127.0.0.1';
process.env.FIREBASE_AUTH_EMULATOR_HOST = `${HOST}:9099`;
process.env.FIRESTORE_EMULATOR_HOST = `${HOST}:8080`;

const CUSTOMER = { uid: 'emu-customer-1', phone: '+94770000001', name: 'Test Customer' };
const RIDER = { uid: 'emu-rider-1', phone: '+94770000002', name: 'Test Driver' };
const FN = `http://${HOST}:5001/${PROJECT_ID}/asia-south1`;
const FS = `http://${HOST}:8080/v1/projects/${PROJECT_ID}/databases/(default)/documents`;
// Colombo Fort -> Bambalapitiya
const PICKUP = { lat: 6.9344, lng: 79.8428, label: 'Colombo Fort' };
const DROPOFF = { lat: 6.8935, lng: 79.8553, label: 'Bambalapitiya' };

initializeApp({ projectId: PROJECT_ID });
const auth = getAuth();
const db = getFirestore();

async function ensureUser({ uid, phone, name }) {
  try {
    await auth.updateUser(uid, { phoneNumber: phone, displayName: name });
  } catch (e) {
    if (e?.code !== 'auth/user-not-found') throw e;
    await auth.createUser({ uid, phoneNumber: phone, displayName: name });
  }
}

async function seed() {
  await ensureUser(CUSTOMER);
  await ensureUser(RIDER);
  const now = FieldValue.serverTimestamp();
  await db.doc(`users/${CUSTOMER.uid}`).set(
    { uid: CUSTOMER.uid, role: 'customer', name: CUSTOMER.name, displayName: CUSTOMER.name,
      phone: CUSTOMER.phone, phoneNumber: CUSTOMER.phone, createdAt: now }, { merge: true });
  await db.doc(`customers/${CUSTOMER.uid}`).set(
    { uid: CUSTOMER.uid, displayName: CUSTOMER.name, name: CUSTOMER.name,
      phone: CUSTOMER.phone, jobsBlocked: false, createdAt: now }, { merge: true });
  await db.doc(`riders/${RIDER.uid}`).set(
    { uid: RIDER.uid, fullName: RIDER.name, phone: RIDER.phone, role: 'rider',
      status: 'approved', registrationComplete: true, phoneVerified: true,
      vehicleType: 'bike', vehicleNumber: 'WP BAB-1234', vehicleModel: 'Honda Dio',
      city: 'Colombo', online: false, location: new GeoPoint(PICKUP.lat, PICKUP.lng),
      createdAt: now }, { merge: true });
  await db.doc(`riders/${RIDER.uid}/wallet/summary`).set(
    { balanceLkr: 5000, pendingWithdrawalLkr: 0, lifetimeEarnedLkr: 5000,
      lifetimeWithdrawnLkr: 0, updatedAt: now }, { merge: true });
  console.log('Seeded customer', CUSTOMER.phone, 'and approved bike rider', RIDER.phone);
}

async function idToken(uid) {
  const custom = await auth.createCustomToken(uid, { phoneVerified: true });
  const r = await fetch(`http://${HOST}:9099/identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken?key=fake`,
    { method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ token: custom, returnSecureToken: true }) });
  const b = await r.json();
  if (!b.idToken) throw new Error(`token for ${uid}: ${JSON.stringify(b)}`);
  return b.idToken;
}

async function call(name, token, data) {
  const r = await fetch(`${FN}/${name}`, { method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
    body: JSON.stringify({ data }) });
  const b = await r.json();
  if (!r.ok || b.error) throw new Error(`${name}: ${JSON.stringify(b.error ?? b)}`);
  return b.result;
}

/** Client-side Firestore update through the emulator, so rules apply. */
async function clientUpdate(token, path, fields) {
  const toValue = (v) => (v === '__now__' ? { timestampValue: new Date().toISOString() }
    : typeof v === 'boolean' ? { booleanValue: v } : { stringValue: v });
  const mask = Object.keys(fields).map((k) => `updateMask.fieldPaths=${k}`).join('&');
  const r = await fetch(`${FS}/${path}?${mask}`, { method: 'PATCH',
    headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
    body: JSON.stringify({ fields: Object.fromEntries(Object.entries(fields).map(([k, v]) => [k, toValue(v)])) }) });
  if (!r.ok) throw new Error(`client write ${path} ${JSON.stringify(fields)}: ${r.status} ${await r.text()}`);
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function waitFor(label, fn, ms = 20000) {
  const end = Date.now() + ms;
  while (Date.now() < end) {
    const v = await fn();
    if (v) return v;
    await sleep(500);
  }
  throw new Error(`timed out waiting for ${label}`);
}

async function flow() {
  const cTok = await idToken(CUSTOMER.uid);
  const rTok = await idToken(RIDER.uid);
  // Clear leftovers so confirmCashRide's "one active ride" check passes.
  const old = await db.collection('trips').where('customerId', '==', CUSTOMER.uid)
    .where('status', 'in', ['searching', 'accepted', 'arrived', 'in_progress']).get();
  for (const d of old.docs) await d.ref.update({ status: 'cancelled', openForRiders: false });

  const quote = await call('quoteRideFare', cTok, { vehicleType: 'bike', pickup: PICKUP, dropoff: DROPOFF });
  const quoteId = quote.quoteId ?? quote.id;
  const { tripId } = await call('confirmCashRide', cTok,
    { quoteId, contactPhone: CUSTOMER.phone, paymentMethod: 'cash', supportsStartPin: true });
  console.log('1. booked trip', tripId, 'fare', quote.fareLkr);
  const tripRef = db.doc(`trips/${tripId}`);
  const contactsRef = tripRef.collection('contacts').doc('current');

  await clientUpdate(rTok, `trips/${tripId}`, { assignedRiderId: RIDER.uid, riderId: RIDER.uid,
    openForRiders: false, status: 'accepted', riderAcceptedAt: '__now__', updatedAt: '__now__' });
  console.log('2. rider claimed through rules -> accepted');

  const contacts = await waitFor('contacts/current', async () => (await contactsRef.get()).data());
  const trip = (await tripRef.get()).data();
  console.log('3. onTripContactsSync wrote contacts/current:', JSON.stringify(contacts));
  console.log('   riderSnapshot:', JSON.stringify(trip.riderSnapshot));
  console.log('   customerSnapshot:', JSON.stringify(trip.customerSnapshot));
  if (!trip.riderSnapshot || !trip.customerSnapshot) throw new Error('snapshots missing');

  await clientUpdate(rTok, `trips/${tripId}`, { status: 'arrived', updatedAt: '__now__' });
  const pin = (await tripRef.collection('start_pin').doc('code').get()).data().code;
  await call('startRideTrip', rTok, { tripId, pin });
  console.log('4. arrived -> in_progress');
  const dropoffCode = (await tripRef.collection('dropoff_pin').doc('code').get()).data().code;
  await call('completeCashOrRideTrip', rTok, { tripId, riderLat: DROPOFF.lat, riderLng: DROPOFF.lng, dropoffCode });
  const after = (await tripRef.get()).data();
  console.log('5. status after complete:', after.status);
  await waitFor('contacts deleted', async () => !(await contactsRef.get()).exists);
  console.log('6. contacts/current deleted. Snapshots kept for rating:',
    Boolean(after.riderSnapshot), Boolean(after.customerSnapshot));
  console.log('E2E PASS');
}

await seed();
if (process.argv.includes('--flow')) await flow();
process.exit(0);
