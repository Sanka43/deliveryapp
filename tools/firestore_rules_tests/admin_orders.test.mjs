// H3: admin money writes. Admin clients may not touch money/payment/soft-delete
// fields, hard-delete orders, mark delivered, or write admin_audit_log.
// Run from repo root:
//   firebase emulators:exec --only firestore "node tools/firestore_rules_tests/admin_orders.test.mjs"
import { readFileSync } from 'node:fs';
import { resolve, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc, addDoc, collection, updateDoc, deleteDoc, serverTimestamp } from 'firebase/firestore';

const here = dirname(fileURLToPath(import.meta.url));
const rulesPath = resolve(here, '../../mnd_customer/firestore.rules');
const ADMIN = 'adminU', VENDOR = 'vendorA', CUSTOMER = 'cust1', RIDER = 'riderX';

let passed = 0, failed = 0;
const failures = [];
async function check(name, p) {
  try { await p; passed++; console.log(`  PASS  ${name}`); }
  catch (e) { failed++; failures.push(name); console.log(`  FAIL  ${name}\n        ${String(e).split('\n')[0]}`); }
}

const env = await initializeTestEnvironment({
  projectId: 'rules-spec-admin-orders',
  firestore: { rules: readFileSync(rulesPath, 'utf8') },
});

const order = {
  customerId: CUSTOMER, vendorId: VENDOR, storeName: 'Shop A',
  subtotal: 1000, discount: 0, deliveryFee: 200, total: 1200,
  items: [{ name: 'Kottu', qty: 1 }], paymentMethod: 'cod',
  status: 'placed', openForRiders: false, fulfillmentMode: 'delivery',
};

async function seed() {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'customers', ADMIN), { uid: ADMIN, role: 'admin' });
    await setDoc(doc(db, 'customers', CUSTOMER), { uid: CUSTOMER, role: 'customer' });
    await setDoc(doc(db, 'vendors', VENDOR), {
      uid: VENDOR, role: 'vendor', vendorStoreId: VENDOR, name: 'Shop A', active: true, approvalStatus: 'approved',
    });
    await setDoc(doc(db, 'orders', 'o1'), { ...order });
    await setDoc(doc(db, 'admin_audit_log', 'a1'), { action: 'x', actorUid: ADMIN });
  });
}
const adminDb = () => env.authenticatedContext(ADMIN).firestore();
const vendorDb = () => env.authenticatedContext(VENDOR).firestore();
const customerDb = () => env.authenticatedContext(CUSTOMER).firestore();
const o1 = (db) => doc(db, 'orders', 'o1');

console.log('\n-- admin_audit_log --');
await seed();
await check('admin CAN read audit log', assertSucceeds(getDoc(doc(adminDb(), 'admin_audit_log', 'a1'))));
await check('customer CANNOT read audit log', assertFails(getDoc(doc(customerDb(), 'admin_audit_log', 'a1'))));
await check('admin client CANNOT create audit entry',
  assertFails(addDoc(collection(adminDb(), 'admin_audit_log'), { action: 'x', actorUid: ADMIN })));
await check('customer client CANNOT create audit entry',
  assertFails(addDoc(collection(customerDb(), 'admin_audit_log'), { action: 'x', actorUid: CUSTOMER })));
await check('admin CANNOT update audit entry', assertFails(updateDoc(doc(adminDb(), 'admin_audit_log', 'a1'), { action: 'y' })));
await check('admin CANNOT delete audit entry', assertFails(deleteDoc(doc(adminDb(), 'admin_audit_log', 'a1'))));

console.log('\n-- orders: admin limits --');
await seed();
await check('admin CANNOT hard-delete an order', assertFails(deleteDoc(o1(adminDb()))));
await check('admin CANNOT change total', assertFails(updateDoc(o1(adminDb()), { total: 1 })));
await check('admin CANNOT change deliveryFee', assertFails(updateDoc(o1(adminDb()), { deliveryFee: 0 })));
await check('admin CANNOT change riderCommissionLkr', assertFails(updateDoc(o1(adminDb()), { riderCommissionLkr: 5 })));
await check('admin CANNOT set paymentStatus', assertFails(updateDoc(o1(adminDb()), { paymentStatus: 'paid' })));
await check('admin CANNOT set deletedAt', assertFails(updateDoc(o1(adminDb()), { deletedAt: serverTimestamp() })));
await check('admin CANNOT set deletedBy', assertFails(updateDoc(o1(adminDb()), { deletedBy: ADMIN })));
await check('admin CANNOT set deleteReason', assertFails(updateDoc(o1(adminDb()), { deleteReason: 'x' })));
await check("admin CANNOT set status to 'delivered'", assertFails(updateDoc(o1(adminDb()), { status: 'delivered' })));
await check('admin CAN assign rider (riderId/assignedRiderId)',
  assertSucceeds(updateDoc(o1(adminDb()), {
    riderId: RIDER, assignedRiderId: RIDER, riderStatusUpdatedAt: serverTimestamp(), updatedAt: serverTimestamp(),
  })));
await check('admin CANNOT change status directly (adminUpdateOrder callable only)', assertFails(updateDoc(o1(adminDb()), { status: 'cancelled', updatedAt: serverTimestamp() })));
await check('admin CAN resubmit unchanged money values (edit form with other fields changed)',
  assertSucceeds(updateDoc(o1(adminDb()), { total: 1200, subtotal: 1000, discount: 0, deliveryFee: 200, adminNote: 'x' })));

console.log('\n-- orders: non-admin cannot soft-delete --');
await seed();
await check('vendor CANNOT set deletedAt', assertFails(updateDoc(o1(vendorDb()), { deletedAt: serverTimestamp(), updatedAt: serverTimestamp() })));
await check('vendor CANNOT set deleteReason alongside valid status move',
  assertFails(updateDoc(o1(vendorDb()), { status: 'confirmed', deleteReason: 'x', updatedAt: serverTimestamp() })));
await check('customer CANNOT set deletedAt', assertFails(updateDoc(o1(customerDb()), { deletedAt: serverTimestamp(), updatedAt: serverTimestamp() })));
await check('customer CANNOT set deletedBy', assertFails(updateDoc(o1(customerDb()), { deletedBy: CUSTOMER, updatedAt: serverTimestamp() })));
await check('vendor CANNOT hard-delete order', assertFails(deleteDoc(o1(vendorDb()))));

await env.cleanup();
console.log(`\n${passed} passed, ${failed} failed`);
if (failed) { failures.forEach((f) => console.log('  - ' + f)); process.exit(1); }
