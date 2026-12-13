// BRUM bank accounts and ride QR payments: clients read only, callables write.
// Run from repo root:
//   firebase emulators:exec --only firestore "node tools/firestore_rules_tests/qr_payments.test.mjs"
import { readFileSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, getDoc, getDocs, setDoc, updateDoc, deleteDoc, collection, query, where } from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const env = await initializeTestEnvironment({
  projectId: 'rules-spec-qr-payments',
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
  await setDoc(doc(db, 'customers', 'adminU'), { role: 'admin' });
  await setDoc(doc(db, 'customers', 'cust1'), { role: 'customer' });
  await setDoc(doc(db, 'payment_accounts', 'on'), { active: true, accountNumber: '1' });
  await setDoc(doc(db, 'payment_accounts', 'off'), { active: false, accountNumber: '2' });
  await setDoc(doc(db, 'qr_payments', 't1'), { riderId: 'riderX', customerId: 'cust1', status: 'submitted' });
  await setDoc(doc(db, 'trips', 't1'), {
    customerId: 'cust1', riderId: 'riderX', assignedRiderId: 'riderX',
    status: 'completed', paymentMethod: 'cash', paymentStatus: 'pending',
  });
});
const as = (uid) => env.authenticatedContext(uid).firestore();
const admin = as('adminU'), cust = as('cust1'), rider = as('riderX');
const guest = env.unauthenticatedContext().firestore();
const active = (db) => getDocs(query(collection(db, 'payment_accounts'), where('active', '==', true)));

await check('customer CAN list active accounts', assertSucceeds(active(cust)));
await check('rider CAN list active accounts', assertSucceeds(active(rider)));
await check('guest CANNOT list accounts', assertFails(active(guest)));
await check('customer CANNOT read a switched-off account', assertFails(getDoc(doc(cust, 'payment_accounts', 'off'))));
await check('admin CAN list every account', assertSucceeds(getDocs(collection(admin, 'payment_accounts'))));
await check('admin client CANNOT write an account', assertFails(updateDoc(doc(admin, 'payment_accounts', 'on'), { accountNumber: '9' })));
await check('rider CANNOT write an account', assertFails(setDoc(doc(rider, 'payment_accounts', 'x'), { active: true })));
await check('rider CANNOT delete an account', assertFails(deleteDoc(doc(rider, 'payment_accounts', 'on'))));
await check('rider CAN read own QR payment', assertSucceeds(getDoc(doc(rider, 'qr_payments', 't1'))));
await check('other rider CANNOT read it', assertFails(getDoc(doc(as('riderY'), 'qr_payments', 't1'))));
await check('rider CANNOT approve own QR payment', assertFails(updateDoc(doc(rider, 'qr_payments', 't1'), { status: 'approved' })));
await check('admin client CANNOT write a QR payment', assertFails(updateDoc(doc(admin, 'qr_payments', 't1'), { status: 'approved' })));
for (const [who, db] of [['rider', rider], ['customer', cust]]) {
  await check(`${who} CANNOT set qrPayment on the trip`, assertFails(updateDoc(doc(db, 'trips', 't1'), { qrPayment: { status: 'approved' } })));
  await check(`${who} CANNOT mark the trip paid`, assertFails(updateDoc(doc(db, 'trips', 't1'), { paymentStatus: 'paid' })));
}

await env.cleanup();
process.exit(failed ? 1 : 0);
