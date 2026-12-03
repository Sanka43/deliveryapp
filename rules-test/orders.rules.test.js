// Emulator tests for H3 order/audit rules. Run: npm test (needs Java + firebase-tools).
const { test, before, after, beforeEach } = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, deleteDoc, getDoc, serverTimestamp, deleteField } = require('firebase/firestore');

let env;
before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-mnd',
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, '..', 'mnd_customer', 'firestore.rules'), 'utf8'),
      host: '127.0.0.1', port: 8089,
    },
  });
});
after(async () => env && env.cleanup());

const ORDER = {
  customerId: 'cust1', vendorId: 'shop1', storeName: 'Shop', status: 'confirmed',
  paymentMethod: 'cashOnDelivery', items: [{ n: 1 }], subtotal: 1000, discount: 0,
  deliveryFee: 200, total: 1200, orderCommissionLkr: 100, riderCommissionLkr: 150,
};
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'customers/admin1'), { role: 'admin' });
    await setDoc(doc(db, 'customers/cust1'), { role: 'customer' });
    await setDoc(doc(db, 'orders/o1'), ORDER);
  });
});
const admin = () => env.authenticatedContext('admin1').firestore();
const cust = () => env.authenticatedContext('cust1').firestore();

test('admin cannot directly change money fields', async () => {
  for (const patch of [{ total: 1 }, { subtotal: 5 }, { orderCommissionLkr: 0 }, { riderCommissionLkr: 0 }, { deliveryFee: 0 }, { paymentStatus: 'paid' }])
    await assertFails(updateDoc(doc(admin(), 'orders/o1'), patch));
});
test('admin cannot directly change status (incl. delivered)', async () => {
  await assertFails(updateDoc(doc(admin(), 'orders/o1'), { status: 'delivered' }));
  await assertFails(updateDoc(doc(admin(), 'orders/o1'), { status: 'cancelled' }));
});
test('admin cannot directly set soft-delete fields', async () => {
  await assertFails(updateDoc(doc(admin(), 'orders/o1'), { deletedAt: serverTimestamp(), deletedBy: 'admin1' }));
});
test('admin can still assign / clear rider', async () => {
  await assertSucceeds(updateDoc(doc(admin(), 'orders/o1'), { riderId: 'r1', updatedAt: serverTimestamp() }));
  await assertSucceeds(updateDoc(doc(admin(), 'orders/o1'), { riderId: deleteField() }));
});
test('no client can hard-delete an order, admin included', async () => {
  await assertFails(deleteDoc(doc(admin(), 'orders/o1')));
  await assertFails(deleteDoc(doc(cust(), 'orders/o1')));
});
test('customer still cannot touch money; can still cancel early order', async () => {
  await assertFails(updateDoc(doc(cust(), 'orders/o1'), { total: 1 }));
  await assertSucceeds(updateDoc(doc(cust(), 'orders/o1'), { status: 'cancelled', cancelledBy: 'customer', cancellationReason: 'x', cancelledAt: serverTimestamp(), updatedAt: serverTimestamp() }));
});
test('vendor branch: money frozen (accept path not asserted: fixture hits the 1000-expression rules limit, same on pre-change rules)', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'customers/shop1'), { role: 'vendor' });
    await setDoc(doc(ctx.firestore(), 'orders/o2'), { ...ORDER, status: 'placed' });
  });
  const v = env.authenticatedContext('shop1').firestore();
  await assertFails(updateDoc(doc(v, 'orders/o2'), { total: 1 }));
});
test('admin_audit_log: admin read only; no client writes', async () => {
  await env.withSecurityRulesDisabled(async (ctx) => setDoc(doc(ctx.firestore(), 'admin_audit_log/a1'), { actorUid: 'admin1', action: 'order.update' }));
  await assertFails(setDoc(doc(admin(), 'admin_audit_log/a2'), { actorUid: 'admin1', action: 'x' }));
  await assertFails(updateDoc(doc(admin(), 'admin_audit_log/a1'), { action: 'x' }));
  await assertFails(deleteDoc(doc(admin(), 'admin_audit_log/a1')));
  await assertFails(getDoc(doc(cust(), 'admin_audit_log/a1')));
  await assertSucceeds(getDoc(doc(admin(), 'admin_audit_log/a1')));
});
test('admin order create cannot be delivered', async () => {
  const base = { ...ORDER, status: 'placed', deliveryNote: '', specialInstructions: '', deliveryAddress: { line1: 'a', line2: '', city: 'c', phone: '0712345678' } };
  await assertSucceeds(setDoc(doc(admin(), 'orders/n1'), base));
  await assertFails(setDoc(doc(admin(), 'orders/n2'), { ...base, status: 'delivered' }));
});
