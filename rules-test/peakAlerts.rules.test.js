// Emulator tests for peak-alert rules. Run: npm run test:peak (needs Java + firebase-tools).
const { test, before, after, beforeEach } = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const { initializeTestEnvironment, assertFails, assertSucceeds } = require('@firebase/rules-unit-testing');
const { doc, setDoc, updateDoc, getDoc } = require('firebase/firestore');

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

beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'customers/admin1'), { role: 'admin' });
    await setDoc(doc(db, 'riders/r1'), { uid: 'r1', role: 'rider', status: 'approved', online: false });
    await setDoc(doc(db, 'riders/r2'), { uid: 'r2', role: 'rider', status: 'approved', online: false });
    await setDoc(doc(db, 'zone_stats/c_1_1'), { peak: true });
    await setDoc(doc(db, 'peak_alert_logs/l1'), { riderId: 'r1' });
    await setDoc(doc(db, 'platform_config/peak_alerts'), { threshold: 2 });
  });
});
const rider = (id = 'r1') => env.authenticatedContext(id).firestore();
const admin = () => env.authenticatedContext('admin1').firestore();

test('rider can toggle own peakAlertsEnabled (bool only)', async () => {
  await assertSucceeds(updateDoc(doc(rider(), 'riders/r1'), { peakAlertsEnabled: false }));
  await assertSucceeds(updateDoc(doc(rider(), 'riders/r1'), { peakAlertsEnabled: true, updatedAt: new Date() }));
  await assertFails(updateDoc(doc(rider(), 'riders/r1'), { peakAlertsEnabled: 'no' }));
});
test('rider cannot piggy-back other fields or touch another rider', async () => {
  await assertFails(updateDoc(doc(rider(), 'riders/r1'), { peakAlertsEnabled: false, cashHoldActive: false }));
  await assertFails(updateDoc(doc(rider(), 'riders/r1'), { peakAlertsEnabled: false, status: 'active' }));
  await assertFails(updateDoc(doc(rider('r2'), 'riders/r1'), { peakAlertsEnabled: false }));
});
test('zone_stats / logs: admin read only, nobody writes', async () => {
  await assertFails(getDoc(doc(rider(), 'zone_stats/c_1_1')));
  await assertFails(getDoc(doc(rider(), 'peak_alert_logs/l1')));
  await assertSucceeds(getDoc(doc(admin(), 'zone_stats/c_1_1')));
  await assertSucceeds(getDoc(doc(admin(), 'peak_alert_logs/l1')));
  await assertFails(setDoc(doc(admin(), 'peak_alert_logs/l2'), { riderId: 'x' }));
});
test('peak config: admin writes, rider reads only', async () => {
  await assertSucceeds(updateDoc(doc(admin(), 'platform_config/peak_alerts'), { threshold: 3 }));
  await assertFails(updateDoc(doc(rider(), 'platform_config/peak_alerts'), { threshold: 0.1 }));
  await assertSucceeds(getDoc(doc(rider(), 'platform_config/peak_alerts')));
  assert.ok(true);
});
